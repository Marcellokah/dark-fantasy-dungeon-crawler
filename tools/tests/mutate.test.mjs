import assert from 'node:assert/strict';
import { test } from 'node:test';
import { userDataEnv } from '../lib/common.mjs';
import { breakText, judge, listProblems } from '../lib/mutate.mjs';

const edit = { file: 'game/src/a.gd', find: '1', replace: '2' };
const entry = (over = {}) => ({ name: 'a', edits: [edit], ...over });
const summary = (errors, failures, total = 3) => `tests: ${total} in 1 files, errors: ${errors}, failures: ${failures}, flaky: 0, skipped: 0, orphans: 0\n`;

test('a usable list has no problems', () => {
  assert.deepEqual(listProblems([entry(), entry({ name: 'b', suite: 'res://tests/combat' })]), []);
});

test('a list that would test nothing or leave the game folder is refused', () => {
  for (const list of [[], {}, [entry({ name: '' })], [entry(), entry()], [entry({ edits: [] })], [entry({ suite: 'res://src' })],
    [entry({ edits: [{ ...edit, file: 'tools/test.mjs' }] })], [entry({ edits: [{ ...edit, file: 'game/../CLAUDE.md' }] })],
    [entry({ edits: [{ ...edit, find: '' }] })], [entry({ edits: [{ ...edit, replace: '1' }] })]]) {
    assert.equal(listProblems(list).length > 0, true, JSON.stringify(list));
  }
});

test('a break must hit exactly one place and is inserted literally', () => {
  assert.equal(breakText('a 1 b', { ...edit, replace: '$&$1' }), 'a $&$1 b');
  assert.throws(() => breakText('1 1', edit), /2 times/);
  assert.throws(() => breakText('none', edit), /0 times/);
});

test('a failed test catches the break and is named', () => {
  assert.deepEqual(judge({ code: 1, out: `${summary(0, 1)}  res://tests/a_test.gd > test_roll FAILED 5ms\nRESULT: FAIL - 1 test(s) failed` }), { verdict: 'CAUGHT', detail: 'test_roll' });
  assert.equal(judge({ code: 1, out: `${summary(0, 0)}RESULT: FAIL - 1 orphan node(s): something is not freed` }).verdict, 'CAUGHT');
});

test('a green run means the break survived', () => {
  assert.equal(judge({ code: 0, out: `${summary(0, 0)}RESULT: PASS` }).verdict, 'SURVIVED');
});

test('code that does not load or a run without tests is never counted as caught', () => {
  assert.equal(judge({ code: 1, out: `${summary(1, 0)}SCRIPT ERROR: Parse Error: Expected expression` }).verdict, 'INVALID');
  assert.equal(judge({ code: 1, out: `${summary(0, 0)}RESULT: FAIL - res://tests/a_test.gd did not finish (exit -1, timeout)` }).verdict, 'INVALID');
  assert.equal(judge({ code: 1, out: summary(0, 0, 0) }).verdict, 'INVALID');
  assert.equal(judge({ code: 1, out: '' }).verdict, 'INVALID');
});

test('user:// moves on both systems', () => {
  assert.deepEqual(userDataEnv('x'), { APPDATA: 'x', XDG_DATA_HOME: 'x' });
});
