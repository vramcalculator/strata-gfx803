/**
 * strata-gfx803: the speed mode for RX 400 / RX 500 cards, kept as one word in <package folder>/speed-mode.
 * The Qwen 4 launchers read it at every model start: performance = the Polaris kernels, normal = Strata's own.
 */
import { readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';

const MODES = ['performance', 'normal'];
const file = () => process.env.STRATA_GFX803_RUNTIME ? join(dirname(process.env.STRATA_GFX803_RUNTIME), 'speed-mode') : null;

export function readMode() {
  const forced = process.env.STRATA_GFX803_MODE;
  if (MODES.includes(forced)) return { mode: forced, locked: true };
  try { return { mode: readFileSync(file(), 'utf8').trim() === 'normal' ? 'normal' : 'performance', locked: false }; }
  catch { return { mode: 'performance', locked: false }; }
}

export function writeMode(mode) {
  if (!MODES.includes(mode)) throw new Error('Choose performance or normal.');
  const target = file();
  if (!target) throw new Error('Start Strata with start-strata-ui.sh to change the speed mode.');
  const temporary = `${target}.${process.pid}.tmp`;
  writeFileSync(temporary, `${mode}\n`);
  renameSync(temporary, target);
  return readMode();
}
