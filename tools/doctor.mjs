#!/usr/bin/env node
// Is this computer ready for development?
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { findGodot, git, GODOT_VERSION } from './lib/common.mjs';
import { PLUGIN_FIX, pluginInstalled } from './lib/plugin.mjs';

const run = (cmd, args) => { const r = spawnSync(cmd, args, { encoding: 'utf8' }); return r.status === 0 ? (r.stdout || r.stderr).trim().split('\n')[0] : null; };
const gh = run('gh', ['--version']) ? 'gh' : ['C:/Program Files/GitHub CLI/gh.exe'].find((p) => existsSync(p));
const godot = findGodot();
const version = godot && run(godot, ['--version']);
const checks = [
  ['Node 22+', Number(process.versions.node.split('.')[0]) >= 22, 'winget install OpenJS.NodeJS.LTS'],
  [`Godot ${GODOT_VERSION}`, version?.startsWith(GODOT_VERSION), `winget install GodotEngine.GodotEngine --version ${GODOT_VERSION}`],
  ['Git LFS', !!run('git', ['lfs', 'version']), 'winget install GitHub.GitLFS'],
  ['GitHub CLI', !!gh, 'winget install GitHub.cli'],
  ['GitHub login', !!gh && spawnSync(gh, ['auth', 'status']).status === 0, 'gh auth login'],
  ['origin remote', !!git(['remote', 'get-url', 'origin'], { allowFail: true }), 'docs/automation/setup.md'],
  ['Godot skills (plugin)', pluginInstalled(), PLUGIN_FIX],
];
for (const [name, ok, fix] of checks) console.log(`${ok ? 'OK  ' : 'MISS'} ${name}${ok ? '' : `  ->  ${fix}`}`);
process.exit(checks.every((c) => c[1]) ? 0 : 1);
