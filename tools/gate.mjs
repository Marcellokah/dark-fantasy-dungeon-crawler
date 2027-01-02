#!/usr/bin/env node
// CI only: evaluates a PR through the GitHub API and posts the "human-gate" status.
import { appendFileSync } from 'node:fs';
import { issueProblem } from './lib/issue.mjs';
import { gateDecision } from './lib/review.mjs';

const { GH_TOKEN, GITHUB_REPOSITORY: repo, PR, GITHUB_SERVER_URL, GITHUB_RUN_ID, GITHUB_STEP_SUMMARY } = process.env;
async function api(path, { missingOk = false, ...init } = {}) {
  const r = await fetch(`https://api.github.com/repos/${repo}/${path}`, {
    ...init, headers: { authorization: `Bearer ${GH_TOKEN}`, accept: 'application/vnd.github+json' },
  });
  if (missingOk && [404, 410].includes(r.status)) return null;
  if (!r.ok) throw new Error(`${path}: ${r.status} ${await r.text()}`);
  return r.json();
}
async function all(path) {
  const out = [];
  for (let page = 1; ; page++) {
    const batch = await api(`${path}?per_page=100&page=${page}`);
    out.push(...batch);
    if (batch.length < 100) return out;
  }
}

const [pr, reviews] = await Promise.all([api(`pulls/${PR}`), all(`pulls/${PR}/reviews`)]);
const noIssue = await issueProblem(pr.title, (number) => api(`issues/${number}`, { missingOk: true }));
const { state, description } = gateDecision({ reviews, labels: pr.labels.map((l) => l.name), noIssue, author: pr.user.login, headSha: pr.head.sha });
await api(`statuses/${pr.head.sha}`, {
  method: 'POST',
  body: JSON.stringify({ state, context: 'human-gate', description: description.slice(0, 140), target_url: `${GITHUB_SERVER_URL}/${repo}/actions/runs/${GITHUB_RUN_ID}` }),
});
const text = `## human-gate: ${state}\n${description}\n`;
console.log(text);
if (GITHUB_STEP_SUMMARY) appendFileSync(GITHUB_STEP_SUMMARY, text);
