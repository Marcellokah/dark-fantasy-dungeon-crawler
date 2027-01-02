#!/usr/bin/env node
// Short status for Claude at session start: plain stdout becomes context.
import { spawnSync } from 'node:child_process';
import { automationStats } from '../../tools/lib/automation.mjs';
import { findGodot, git, ROOT } from '../../tools/lib/common.mjs';
import { newNotes } from '../../tools/lib/patch-notes.mjs';

const lines = [`Ág: ${git(['branch', '--show-current'], { allowFail: true }).trim() || 'ismeretlen'}`];
if (!findGodot()) lines.push('A Godot nem található. Javasold a felhasználónak: node tools/doctor.mjs');
const s = automationStats();
if (s.due) lines.push(`${s.sinceLast} új feladatnapló gyűlt össze az utolsó elemzés óta. Említsd meg egy mondatban, hogy érdemes lefuttatni: /optimize`);
// Without network the notes simply arrive in a later session.
spawnSync('git', ['fetch', '-q', 'origin', 'main'], { cwd: ROOT, timeout: 5000, stdio: 'ignore', env: { ...process.env, GIT_TERMINAL_PROMPT: '0' } });
const notes = newNotes(ROOT);
if (notes.length) lines.push(`Az előző munkamenet óta bekerült a main ágra. Foglald össze a felhasználónak az első válaszodban, a [story], [visual] és [balance] sorokat emeld ki:\n${notes.slice(0, 20).map((n) => `- ${n}`).join('\n')}${notes.length > 20 ? `\n- és még ${notes.length - 20}: node tools/patch-notes.mjs` : ''}`);
console.log(lines.join('\n'));
