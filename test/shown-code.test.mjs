// The film flies through ABAP code. Two of the methods that can be read there are not made up:
// the swarm really flies with them, word for word. ABAP cannot read its own source, so this is done here.
// Needs the output folder of "npm run unit".
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { before, test } from 'node:test';
import { initializeABAP } from '../output/init.mjs';

let shown;
let written;
before(async () => {
  await initializeABAP();
  shown = (await abap.Classes['CLAS-ZCL_NEW_YEAR_GREETING-LCL_FILM'].source()).get();
  const file = new URL('../src/zcl_new_year_greeting.clas.locals_imp.abap', import.meta.url);
  const classes = (await readFile(file, 'utf8')).replaceAll('\r', '');
  written = classes.match(/^CLASS lcl_swarm IMPLEMENTATION\.$.*?^ENDCLASS\.$/ms)[0];
});

const method = (name, code) => code.match(new RegExp(`^  METHOD ${name}\\.$.*?^  ENDMETHOD\\.$`, 'ms'))?.[0];

for (const name of ['look_ahead', 'fly_on']) {
  test(`${name} is shown as it is written`, () => {
    assert.ok(method(name, shown), 'not in the film');
    assert.equal(method(name, shown), method(name, written));
  });
}
