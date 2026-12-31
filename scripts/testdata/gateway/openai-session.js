// One session of ygg-gateway-record.sh with OpenCode or pi, inside its container: it makes a small workspace, starts the
// command that Gleipnir's adapter gave for the session (plan/main.go), and prints ONE reduced line about how it went. What
// the program prints (texts, usage) stays in this process and is never written.
'use strict';
const fs = require('fs'), zlib = require('zlib'), { spawn, execFileSync } = require('child_process');
const { NAME, PROGRAM, MODEL, MINUTES } = process.env, command = JSON.parse(process.env.COMMAND); // {argv, env, stdin}
const WORD = 'planted-text-9c1e'; // every output is searched for it: a text must never get out
const W = '/tmp/w';
fs.mkdirSync(W + '/out', { recursive: true }); process.chdir(W);
function png(r, g, b, size = 64) { // a plain square
  const row = Buffer.alloc(1 + size * 3); for (let i = 0; i < size; i++) row.set([r, g, b], 1 + i * 3);
  const chunk = (t, d) => { const h = Buffer.alloc(4); h.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(zlib.crc32(td) >>> 0); return Buffer.concat([h, td, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(size, 0); ihdr.writeUInt32BE(size, 4); ihdr.set([8, 2, 0, 0, 0], 8);
  return Buffer.concat([Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(Buffer.concat(Array(size).fill(row)))), chunk('IEND', Buffer.alloc(0))]);
}
const put = (f, t) => fs.writeFileSync(f, t);
put('add.js', `// ${WORD}\nmodule.exports = (a, b) => a - b;\n`);
put('test.js', "if (require('./add.js')(2, 3) !== 5) { console.error('wrong'); process.exit(1); }\nconsole.log('ok');\n");
put('red.png', png(200, 30, 30)); put('blue.png', png(30, 30, 200)); put('last.txt', 'pear\n'); put('made-up.pdf', '%PDF-1.4\n%%EOF\n');
put('part.txt', Array.from({ length: 200 }, (_, l) => `Line ${l + 1}: a plain filler sentence for the recording of a long session, ${WORD}.`).join('\n') + '\n');
const git = (...a) => execFileSync('git', ['-c', 'user.name=recorder', '-c', 'user.email=recorder@example.invalid', ...a], { stdio: 'ignore' });
git('init', '-q'); git('add', '-A'); git('commit', '-q', '-m', 'start');

const name = (s) => (/^[A-Za-z0-9_.:-]{1,64}$/.test(String(s)) ? String(s) : '{odd}');
const env = { PATH: process.env.PATH, HOME: process.env.HOME || '/tmp' };
const r = { session: NAME, program: PROGRAM, model: MODEL, finished: false, turns: 0, tool_calls: {}, tools_failed: {}, errors: 0, compactions: 0, submit_accepted: false };
r.version = name(execFileSync(PROGRAM, ['--version'], { env: { ...env, PI_OFFLINE: '1' }, stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim());
const t0 = Date.now(), p = spawn(command.argv[0], command.argv.slice(1), { env: { ...env, ...command.env }, stdio: ['pipe', 'pipe', 'pipe'], detached: true });
let rest = '', timedOut = false, last = '';
const timer = setTimeout(() => { timedOut = true; try { process.kill(-p.pid, 'SIGKILL'); } catch {} }, Number(MINUTES) * 60000);
p.on('error', () => {}); p.stdin.on('error', () => {}); p.stdin.end(command.stdin); p.stderr.resume();
p.stdout.on('data', (c) => { rest += c; const ls = rest.split('\n'); rest = ls.pop(); ls.forEach(line); });
function tool(what, failed, output) {
  const add = (to) => { to[name(what)] = (to[name(what)] || 0) + 1; };
  add(r.tool_calls); if (failed) add(r.tools_failed);
  if (/submit$/.test(what) && !failed && /accepted: the document is a valid/.test(output)) r.submit_accepted = true;
}
function line(l) {
  let e; try { e = JSON.parse(l); } catch { return; }
  const part = e.part || {}, state = part.state || {}, m = e.message || {};
  if (e.type === 'step_finish') { r.turns++; last = 'ok'; } // OpenCode, from here
  if (e.type === 'tool_use') tool(part.tool, state.status === 'error', String(state.output));
  if (e.type === 'error') { r.errors++; last = 'error'; }
  if (e.type === 'text' && part.synthetic && (part.metadata || {}).compaction_continue) r.compactions++;
  if (e.type === 'message_end' && m.role === 'assistant') { if (m.stopReason === 'error') { r.errors++; last = 'error'; } else { r.turns++; last = 'ok'; } } // pi, from here
  if (e.type === 'tool_execution_end') tool(e.toolName, e.isError, JSON.stringify(e.result || ''));
}
p.on('close', (code) => {
  clearTimeout(timer); r.exit = code; r.finished = !timedOut; r.result = last === 'ok' && code === 0 ? 'success' : 'error';
  r.seconds = Math.round((Date.now() - t0) / 1000); if (timedOut) r.timed_out = true; console.log(JSON.stringify(r));
});
