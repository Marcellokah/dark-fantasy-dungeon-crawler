#!/usr/bin/env node
// Short status for Claude at session start: plain stdout becomes context.
import { spawn, spawnSync } from 'node:child_process';
import { automationStats } from '../../tools/lib/automation.mjs';
import { findGodot, git, ROOT } from '../../tools/lib/common.mjs';
import { pluginFix, pluginInstalled } from '../../tools/lib/plugin.mjs';
import { newNotes } from '../../tools/lib/patch-notes.mjs';

const lines = [`Ág: ${git(['branch', '--show-current'], { allowFail: true }).trim() || 'ismeretlen'}`];
if (!findGodot()) lines.push('A Godot nem található. Javasold a felhasználónak: node tools/doctor.mjs');
if (!pluginInstalled()) lines.push(`A godot-prompter plugin ehhez a mappához nincs telepítve. Ha a skilljeid között nincs godot-prompter:*, szólj a felhasználónak még az első Godot-munka előtt, és add meg neki a parancsot (PowerShell): ${pluginFix()}`);
const s = automationStats();
if (s.due) lines.push(`${s.sinceLast} új feladatnapló gyűlt össze az utolsó elemzés óta. Említsd meg egy mondatban, hogy érdemes lefuttatni: /optimize`);
console.log(lines.join('\n'));

const LIMIT = 40;
/** Without network the notes simply arrive in a later session. */
function fetchMain() {
  return new Promise((done) => {
    const p = spawn('git', ['fetch', '-q', 'origin', 'main'], { cwd: ROOT, stdio: 'ignore', env: { ...process.env, GIT_TERMINAL_PROMPT: '0' } });
    // git starts helpers on Windows that outlive it and keep the folder locked.
    const stop = () => (process.platform === 'win32' ? spawnSync('taskkill', ['/pid', String(p.pid), '/T', '/F'], { stdio: 'ignore' }) : p.kill());
    const timer = setTimeout(stop, 5000);
    const end = () => { clearTimeout(timer); done(); };
    p.on('error', end);
    p.on('close', end);
  });
}
try {
  await fetchMain();
  const { lines: notes, save } = newNotes(ROOT);
  if (notes.length) {
    console.log('Az előző munkamenet óta bekerült a main ágra. Foglald össze a felhasználónak az első válaszodban, a [story], [visual] és [balance] sorokat emeld ki:');
    for (const note of notes.slice(0, LIMIT)) console.log(`- ${note}`);
    if (notes.length > LIMIT) console.log(`- és még ${notes.length - LIMIT}; a teljes lista friss main ágon: node tools/patch-notes.mjs`);
  }
  save();
} catch (e) {
  console.log(`A patch notes most nem olvasható: ${e.message}`);
}
