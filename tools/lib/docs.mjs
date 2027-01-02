import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { TRIAL_BREAKS, validateLog } from './automation.mjs';
import { parseNotes } from './patch-notes.mjs';

const SCENE = /\bCH\d{2}-S\d{2}\b/g;

function markdown(dir) {
  if (!existsSync(dir)) return [];
  return readdirSync(dir).flatMap((f) => {
    const p = join(dir, f);
    return statSync(p).isDirectory() ? markdown(p) : p.endsWith('.md') ? [p] : [];
  });
}

/** Consistency problems in docs/. Files starting with _ are templates. */
export function docProblems(root) {
  const problems = [];
  const files = markdown(join(root, 'docs')).map((p) => ({ p, rel: relative(root, p).replaceAll('\\', '/'), text: readFileSync(p, 'utf8') }));
  const scenes = new Map();
  for (const { rel, text } of files) {
    if (!rel.startsWith('docs/story/script/') || /\/_/.test(rel)) continue;
    for (const [, id] of text.matchAll(/^##\s+(CH\d{2}-S\d{2})\b/gm)) {
      if (scenes.has(id)) problems.push(`${rel}: ${id} already defined in ${scenes.get(id)}`);
      scenes.set(id, rel);
    }
  }
  for (const { p, rel, text } of files) {
    if (/\/_/.test(rel)) continue;
    const prose = text.replace(/```[\s\S]*?```|`[^`\n]*`/g, '');
    if (rel.startsWith('docs/devlog/')) {
      // A label followed by nothing but the next label (or the end) was left unfilled.
      for (const [, label] of text.matchAll(/^\*\*([^*\n]+):\*\*[ \t]*\r?\n(?=\s*(?:\*\*|## |$(?![\s\S])))/gm)) problems.push(`${rel}: empty section "${label}"`);
      for (const b of parseNotes(text).problems) problems.push(`${rel}: ${b}`);
      if (/YYYY/.test(text)) problems.push(`${rel}: date is not filled in`);
    }
    if (/^docs\/(specs|devlog|story)\//.test(rel)) {
      for (const [id] of prose.matchAll(SCENE)) if (!scenes.has(id)) problems.push(`${rel}: unknown scene ${id}`);
    }
    for (const [, target] of prose.matchAll(/\]\(([^)\s#]+)(?:#[^)]*)?\)/g)) {
      if (!/^[a-z]+:/i.test(target) && !existsSync(join(dirname(p), decodeURIComponent(target)))) problems.push(`${rel}: broken link ${target}`);
    }
  }
  const logs = join(root, 'docs/automation/log');
  for (const f of existsSync(logs) ? readdirSync(logs).filter((x) => x.endsWith('.json')) : []) {
    try {
      const log = JSON.parse(readFileSync(join(logs, f), 'utf8'));
      for (const b of validateLog(log)) problems.push(`docs/automation/log/${f}: ${b}`);
      if (log.issue !== parseInt(f, 10)) problems.push(`docs/automation/log/${f}: issue is ${log.issue}, but the file name says otherwise`);
    }
    catch (e) { problems.push(`docs/automation/log/${f}: ${e.message}`); }
  }
  return problems;
}

/** New logs of a PR that changes game code, without the result of the developer's own trial breaks. */
export function missingTrialBreaks(files, readLog) {
  if (!files.some((f) => [f.path, f.previous].some((p) => p?.startsWith('game/src/')))) return [];
  return files.filter((f) => f.status === 'added' && /^docs\/automation\/log\/.+\.json$/.test(f.path) && !('trial_breaks' in readLog(f.path)))
    .map((f) => `${f.path}: missing ${TRIAL_BREAKS}`);
}

/** What a PR must document, judged by what it changes. Every new entry carries a real issue number. */
export function missingDocs(files) {
  const paths = (statuses, re) => files.filter((f) => statuses.includes(f.status) && re.test(f.path)).map((f) => f.path);
  const devlog = /^docs\/devlog\/(?!_)[^/]+\.md$/;
  const log = /^docs\/automation\/log\/.+\.json$/;
  const out = [];
  if (!paths(['added'], devlog).length) out.push('new docs/devlog/YYYY-MM-DD-<issue>-<name>.md is missing');
  if (!paths(['added'], log).length && files.some((f) => /^game\/(src|scenes|assets)\//.test(f.path))) out.push('new docs/automation/log/<issue>-<name>.json is missing');
  const named = ['added', 'renamed'];
  const unnumbered = [...paths(named, devlog).filter((p) => !/\/\d{4}-\d{2}-\d{2}-[1-9]\d*-/.test(p)), ...paths(named, log).filter((p) => !/\/[1-9]\d*-[^/]+$/.test(p))];
  out.push(...unnumbered.map((p) => `${p}: the name needs a real issue number`));
  return out;
}
