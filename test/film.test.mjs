// Flies the whole film once, section after section, and hands the state on as a browser does.
// Needs the output folder of "npm run unit".
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { initializeABAP } from '../output/init.mjs';

// Per section: how many states, the sum of all their centimetres, how many frames, the sum of all their numbers.
// From the first version of the film, which was calculated in the browser.
const expected = [
  [43, -465899, 160, 19136.012], [40, -182206, 160, 11750.043], [40, -228178, 160, -4198.156],
  [40, -320913, 160, -23287.882], [40, -264332, 160, -36654.139], [40, -213861, 160, -27393.614],
  [40, -207683, 160, -56914.917], [40, -176232, 160, -78763.679], [40, -206374, 160, -81258.637],
  [40, -346055, 160, -66719.877], [40, -471766, 160, -82699.019], [40, -533245, 160, -96331.76],
  [40, -539145, 160, -95143.756], [26, -347805, 104, -59430.923],
];
const sum = (rows) => rows.flat().reduce((a, b) => a + b, 0);
const close = (actual, wanted, reach, what) => assert.ok(Math.abs(actual - wanted) <= reach, `${what}: ${actual} instead of ${wanted}`);

test('all sections are the film we know', async () => {
  await initializeABAP();
  const film = abap.Classes['CLAS-ZCL_NEW_YEAR_GREETING-LCL_FILM'];
  const header = JSON.parse((await film.header()).get());
  assert.equal(header.sections, expected.length);

  let state = '';
  for (const [n, [states, centimetres, frames, numbers]] of expected.entries()) {
    const section = (await film.section({
      number: new abap.types.Integer().set(n),
      state: new abap.types.String().set(state),
    })).get();
    const { bodies, rows, names } = JSON.parse(section.content.get());
    state = section.state.get();
    assert.equal(bodies.length, states, `states in section ${n}`);
    assert.equal(rows.length, frames, `frames in section ${n}`);
    assert.ok(rows.every((row) => row.length === header.row.length), `every frame in section ${n} is complete`);
    close(sum(bodies), centimetres, 20, `swarm in section ${n}`);
    close(sum(rows), numbers, 0.05, `camera in section ${n}`);
    assert.equal(names.length, n === 12 ? 1 : 0, `greetings in section ${n}`);
  }
  assert.equal(state, '', 'nothing follows the end');
});
