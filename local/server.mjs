// Plays the part of the SAP system around the class: takes a request from the browser, calls
// if_http_service_extension~handle_request in ABAP and sends back what it answers. It adds nothing of its own.
import { createServer } from 'node:http';
import { once } from 'node:events';
import { promisify } from 'node:util';
import { gzip } from 'node:zlib';
import { Worker } from 'node:worker_threads';

const PROCESSES = 2; // so that the page can be loaded again while a section is still being computed
const LONGEST_BODY = 1000000; // bytes

async function startProcesses() {
  const idle = [];
  const queue = [];
  const next = () => {
    while (idle.length && queue.length) queue.shift()(idle.pop());
  };
  const all = Array.from({ length: PROCESSES }, () => new Worker(new URL('./process.mjs', import.meta.url)));
  await Promise.all(all.map((process) => once(process, 'message')));
  idle.push(...all);
  const handle = async (message) => {
    const process = await new Promise((take) => {
      queue.push(take);
      next();
    });
    process.postMessage(message);
    const [answer] = await once(process, 'message');
    idle.push(process);
    next();
    return answer;
  };
  return { handle, stop: () => Promise.all(all.map((process) => process.terminate())) };
}

async function readBody(request) {
  const chunks = [];
  let length = 0;
  for await (const chunk of request) {
    length += chunk.length;
    if (length <= LONGEST_BODY) chunks.push(chunk);
  }
  return length > LONGEST_BODY ? null : Buffer.concat(chunks).toString('utf8');
}

async function answer(processes, request, response) {
  const { pathname, searchParams } = new URL(request.url, 'http://localhost');
  if (pathname !== '/') {
    response.writeHead(404).end();
    return;
  }
  const body = await readBody(request);
  if (body === null) {
    response.writeHead(413).end();
    return;
  }
  const query = Object.fromEntries([...searchParams].map(([name, value]) => [name.toLowerCase(), value]));
  const { method, headers } = request;
  const result = await processes.handle({ method, query, headers, body });
  const zipped = result.compressed && /\bgzip\b/.test(headers['accept-encoding'] ?? '');
  const content = zipped ? await promisify(gzip)(result.body) : Buffer.from(result.body, 'utf8');
  if (zipped) result.headers['content-encoding'] = 'gzip';
  response.writeHead(result.status, result.reason, { ...result.headers, 'content-length': content.length });
  response.end(content);
}

// Only this machine can reach the server.
export async function startServer(port) {
  const processes = await startProcesses();
  const server = createServer((request, response) => {
    answer(processes, request, response).catch((error) => {
      console.error(error);
      response.destroy();
    });
  });
  server.listen(port, '127.0.0.1');
  await once(server, 'listening');
  const stop = async () => {
    server.close();
    server.closeAllConnections();
    await processes.stop();
  };
  return { address: `http://localhost:${server.address().port}/`, stop };
}
