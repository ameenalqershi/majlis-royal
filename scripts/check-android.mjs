// Exercise the installed APK, its Flutter interface, and the host running inside it.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { setTimeout as delay } from 'node:timers/promises';

const apk = process.argv[2] ?? 'build/android/majlis.apk';
const adb = (...args) => execFileSync('adb', args, { encoding: 'utf8', timeout: 30_000 });
const port = adb('forward', 'tcp:0', 'tcp:8787').trim();
const origin = 'http://127.0.0.1:' + port;
const diagnostics = 'build/android/diagnostics';

async function request(action, input = {}) {
  const response = await fetch(origin + '/api/' + action, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(input),
    signal: AbortSignal.timeout(8000),
  });
  const value = await response.json();
  assert.ok(response.ok && !value.error, action + ': ' + JSON.stringify(value));
  return value;
}

async function waitForLounge() {
  const deadline = Date.now() + 120_000;
  let lastError;
  while (Date.now() < deadline) {
    try {
      // Wait for the Dart host and Flutter semantics tree.
      await request('network');
      const dump = adb('shell', 'uiautomator', 'dump', '/sdcard/majlis-ui.xml');
      if (dump.includes('dumped')) {
        const ui = adb('shell', 'cat', '/sdcard/majlis-ui.xml');
        assert.ok(!ui.includes('android.webkit.WebView'));
        if (ui.includes('العب أونو') && ui.includes('العب جاكارو')) return;
      }
    } catch (error) {
      // The accessibility service can restart during launch.
      lastError = error;
    }
    await delay(1000);
  }
  throw new Error('The Android lounge did not display both games', { cause: lastError });
}

async function exerciseTable(kind, capacity) {
  const host = await request('create', { name: 'مضيف', kind, capacity });
  try {
    const guests = [];
    for (let i = 1; i < capacity; i++) {
      guests.push(await request('join', { code: host.code, name: 'ضيف ' + i }));
    }
    const state = await request('start', host);
    assert.equal(state.kind, kind);
    assert.equal(state.players.length, capacity);
    const guestState = await request('state', guests[0]);
    assert.equal(guestState.seat, 1);
    assert.equal(guestState.rev, state.rev);
    if (kind === 'mercy') {
      assert.equal(guestState.game.hand.length, 7);
      const card = state.game.playable[0];
      const move = card === undefined ? { move: 'draw' } : { move: 'card', card, target: 1, color: 'b' };
      const next = await request('play', { ...host, ...move, rev: state.rev });
      assert.equal(next.rev, state.rev + 1);
      assert.equal((await request('state', guests.at(-1))).rev, next.rev);
    } else {
      assert.equal(state.game.board.length, capacity * 4);
      const card = state.game.moves.findIndex(moves => moves.length);
      assert.ok(card >= 0);
      const next = await request('play', { ...host, card, move: 0, rev: state.rev });
      assert.equal(next.game.turn, 1);
      assert.equal((await request('state', guests[0])).rev, next.rev);
    }
  } finally {
    await request('leave', host);
  }
}

try {
  adb('install', '-r', apk);
  adb('shell', 'am', 'start', '-W', '-n', 'games.majlis.royal/games.majlis.MainActivity');
  await waitForLounge();
  for (const asset of ['table.webp', 'marble.webp']) {
    const response = await fetch(origin + '/' + asset);
    assert.equal(response.headers.get('content-type'), 'image/webp');
    const data = Buffer.from(await response.arrayBuffer());
    assert.equal(data.toString('ascii', 8, 12), 'WEBP');
  }
  for (const seats of [4, 6]) await exerciseTable('jackaroo', seats);
  for (const seats of [2, 3, 4, 5, 6]) await exerciseTable('mercy', seats);
  console.log('Verified the installed APK, Arabic lounge, native LAN host and both engines.');
} catch (error) {
  mkdirSync(diagnostics, { recursive: true });
  try {
    writeFileSync(diagnostics + '/logcat.txt', adb('logcat', '-d', '-t', '1000'));
    adb('pull', '/sdcard/majlis-ui.xml', diagnostics + '/ui.xml');
  } catch (diagnosticError) {
    console.error('Could not collect all Android diagnostics:', diagnosticError.message);
  }
  throw error;
} finally {
  adb('forward', '--remove', 'tcp:' + port);
}
