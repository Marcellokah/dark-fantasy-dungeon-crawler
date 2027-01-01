#!/usr/bin/env node
// Short status for Claude at session start: plain stdout becomes context.
import { automationStats } from '../../tools/lib/automation.mjs';
import { findGodot, git } from '../../tools/lib/common.mjs';

const lines = [`Ág: ${git(['branch', '--show-current'], { allowFail: true }).trim() || 'ismeretlen'}`];
if (!findGodot()) lines.push('A Godot nem található. Javasold a felhasználónak: node tools/doctor.mjs');
const s = automationStats();
if (s.due) lines.push(`${s.sinceLast} új feladatnapló gyűlt össze az utolsó elemzés óta. Említsd meg egy mondatban, hogy érdemes lefuttatni: /optimize`);
console.log(lines.join('\n'));
