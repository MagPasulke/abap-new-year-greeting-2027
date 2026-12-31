// One work process: it knows the translated class and answers one request after the other.
import { parentPort } from 'node:worker_threads';
import { initializeABAP } from '../output/init.mjs';
import { Request, Response } from './messages.mjs';

await initializeABAP();

parentPort.on('message', async (message) => {
  const response = new Response();
  try {
    const service = await new abap.Classes['ZCL_NEW_YEAR_GREETING']().constructor_();
    await service.if_http_service_extension$handle_request({ request: new Request(message), response });
    const { status, reason, headers, body, compressed } = response;
    parentPort.postMessage({ status, reason, headers, body, compressed });
  } catch (error) {
    // on an SAP system this would be a short dump
    console.error(error);
    parentPort.postMessage({ status: 500, reason: 'Internal Server Error', headers: {}, body: '' });
  }
});
parentPort.postMessage('ready');
