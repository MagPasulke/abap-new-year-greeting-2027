// Asks the class over real HTTP, the way a browser does. ABAP Unit cannot see what is checked here:
// whether the script can be read at all and whether the parts of the film fit together.
// Needs the output folder of "npm run unit".
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { Script } from 'node:vm';
import { startServer } from '../local/server.mjs';

let server;
before(async () => (server = await startServer(0)));
after(() => server.stop());

const ask = (query = '', options = {}) => fetch(server.address + query, options);
const askSection = (number, body = '', headers = {}) =>
  ask(`?part=section&number=${number}`, { method: 'POST', body, headers });

test('the page comes with its safety headers', async () => {
  const page = await ask();
  assert.equal(page.status, 200);
  assert.equal(page.headers.get('content-type'), 'text/html; charset=utf-8');
  assert.match(page.headers.get('content-security-policy'), /^default-src 'none'/);
  assert.match(await page.text(), /^<!doctype html>/i);
});

test('the page stays in the client of its address', async () => {
  const linksOf = async (query) => (await (await ask(query)).text()).match(/\?[^"]*part=\w+/g);
  assert.deepEqual(await linksOf('?sap-client=100'), ['?sap-client=100&amp;part=style', '?sap-client=100&amp;part=script']);
  assert.deepEqual(await linksOf('?sap-client=1%22%3E%3Cb%3E'), ['?part=style', '?part=script']);
});

// ABAP only knows the script as a text, so a typing error would first be noticed in the browser
test('the script has no syntax error', async () => {
  const script = await (await ask('?part=script')).text();
  new Script(script, { filename: 'script.js' });
});

test('one section leads to the next', async () => {
  const header = await (await ask('?part=header')).json();
  assert.equal(header.sections, Math.ceil(header.length / header.section));

  let state = '';
  for (const number of [0, 1]) {
    const answer = await askSection(number, state);
    assert.equal(answer.status, 200);
    const section = await answer.json();
    const { rows, bodies } = section.content;
    assert.equal(rows.length, header.section * header.ticks);
    assert.equal(rows[0][0], number * header.section);
    assert.ok(rows.every((row) => row.length === header.row.length && row.every(Number.isFinite)));
    assert.ok(bodies.flat().every(Number.isInteger));
    assert.notEqual(section.state, state);
    state = section.state;
  }
});

test('nonsense is refused', async () => {
  const status = async (answer) => (await answer).status;
  assert.equal(await status(ask('?part=section&number=0')), 405);
  assert.equal(await status(ask('?part=nothing')), 404);
  assert.equal(await status(askSection(0, '', { 'sec-fetch-site': 'cross-site' })), 403);
  assert.equal(await status(askSection(1, 'nonsense')), 400);
  assert.equal(await status(askSection('zero')), 400);
  assert.equal(await status(askSection(1, '0'.repeat(100001))), 413);
});
