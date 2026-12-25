// One session of ygg-gateway-record.sh, inside its container: it makes a small workspace, starts Claude Code with the
// flags of Gleipnir's adapter (claudecode.go, Args; same order), and prints ONE reduced line about how it went. The
// stream itself (texts, usage) stays in this process and is never written.
'use strict';
const fs = require('fs'), zlib = require('zlib'), { spawn, execFileSync } = require('child_process');
const { NAME, MODEL, TURNS, MINUTES } = process.env;
const WORD = 'planted-text-9c1e'; // every output is searched for it: a text must never get out
const W = '/tmp/w';
fs.mkdirSync(W + '/out', { recursive: true }); process.chdir(W);
const put = (f, t) => fs.writeFileSync(f, t);
function png(r, g, b, size = 64) { // a plain square
  const row = Buffer.alloc(1 + size * 3); for (let i = 0; i < size; i++) row.set([r, g, b], 1 + i * 3);
  const chunk = (t, d) => { const h = Buffer.alloc(4); h.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]); const c = Buffer.alloc(4); c.writeUInt32BE(zlib.crc32(td) >>> 0); return Buffer.concat([h, td, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(size, 0); ihdr.writeUInt32BE(size, 4); ihdr.set([8, 2, 0, 0, 0], 8);
  return Buffer.concat([Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(Buffer.concat(Array(size).fill(row)))), chunk('IEND', Buffer.alloc(0))]);
}
const short = { prompt: 'Reply with the single word ok. Use no tool.' };
const pair = { prompt: 'Run this command with the Bash tool: sleep 3; echo one. Then run it again. Then reply with the single word ok.' };
const KINDS = {
  task: { contract: 'ygg.implement/v1', prompt: `add.js has a fault, so \`node test.js\` fails. Do these steps, one tool call for each: find the file that holds the word "${WORD}" with Grep, list the .js files with Glob, read add.js with Read, correct it with Edit, run \`node test.js\` with Bash, write out/draft.json with Write (a JSON object with one field, summary, one short sentence), check that file with the check tool of the ygg server, then hand it in with its submit tool. Then stop.`,
    setup() { put('add.js', `// ${WORD}\nmodule.exports = (a, b) => a - b;\n`); put('test.js', "if (require('./add.js')(2, 3) !== 5) { console.error('wrong'); process.exit(1); }\nconsole.log('ok');\n"); } },
  picture: { readOnly: true, image: png(200, 30, 30), prompt: 'The message holds a picture of one colour. Read the picture blue.png of this folder with the Read tool too. Then name the two colours in one short sentence and stop.',
    setup() { put('blue.png', png(30, 30, 200)); } },
  reviewer: { readOnly: true, contract: 'ygg.review/v1', prompt: 'You are a reviewer. Read add.js with Read and look for its callers with Grep. It must add two numbers. When it does, hand in an empty list of findings with the submit tool of the ygg server ({"findings": []} as output). Then stop.',
    setup() { put('add.js', `// ${WORD}\nmodule.exports = (a, b) => a + b;\n`); } },
  // Two documented settings: the window is the least that the program takes (100000), and compaction starts at 15 % of it.
  // The base of a session is about 5000 tokens and part.txt about 14000, so the next request after it compacts, once.
  compact: { env: { CLAUDE_CODE_AUTO_COMPACT_WINDOW: '100000', CLAUDE_AUTOCOMPACT_PCT_OVERRIDE: '15' },
    prompt: 'Read part.txt with the Read tool in one call. When you have it, read last.txt in a second call. Then reply with the word that last.txt holds. Say nothing between the calls.',
    setup() { put('part.txt', Array.from({ length: 600 }, (_, l) => `Line ${l + 1}: a plain filler sentence for the recording of a long session, ${WORD}.`).join('\n') + '\n'); put('last.txt', 'pear\n'); } },
  'pair-a': pair, 'pair-b': pair, 'no-oauth': short,
  subagent: { prompt: 'Start a subagent with your tool for that (it is named Agent or Task) and let it answer with the word ok. If you have no such tool, say so in one short sentence. Use no other tool, and stop.' },
};
const k = KINDS[NAME] || (/^(alias|full)-/.test(NAME) ? short : null);
if (!k) { console.log(JSON.stringify({ session: NAME, error: 'unknown session' })); process.exit(2); }
if (k.setup) k.setup();
const git = (...a) => execFileSync('git', ['-c', 'user.name=recorder', '-c', 'user.email=recorder@example.invalid', ...a], { stdio: 'ignore' });
git('init', '-q'); git('add', '-A'); git('commit', '-q', '--allow-empty', '-m', 'start');

const args = ['-p', '--output-format', 'stream-json', '--verbose', '--no-session-persistence', '--setting-sources', 'user', '--strict-mcp-config'];
let tools = k.readOnly ? 'Read,Grep,Glob' : 'Bash,Edit,Write,Read,Grep,Glob';
if (k.contract) { args.push('--mcp-config', JSON.stringify({ mcpServers: { ygg: { command: '/opt/ygg/bin/ygg-submit', env: { YGG_OUTPUT_CONTRACT: k.contract } } } })); tools += ',mcp__ygg__submit,mcp__ygg__check'; }
args.push('--model', MODEL, '--max-turns', TURNS, '--tools', tools, '--allowedTools', tools, '--permission-mode', k.readOnly ? 'dontAsk' : 'acceptEdits');
let input = k.prompt + ` [recording ${NAME}; ${WORD}]`;
if (k.image) { args.push('--input-format', 'stream-json'); input = JSON.stringify({ type: 'user', message: { role: 'user', content: [{ type: 'image', source: { type: 'base64', media_type: 'image/png', data: k.image.toString('base64') } }, { type: 'text', text: input }] } }) + '\n'; }

const r = { session: NAME, model: MODEL, finished: false, tools_offered: [], tool_calls: {}, compactions: 0, submit_accepted: false };
const name = (s) => (/^[A-Za-z0-9_.:-]{1,64}$/.test(String(s)) ? String(s) : '{odd}');
const t0 = Date.now(), p = spawn('claude', args, { env: { ...process.env, ...k.env }, stdio: ['pipe', 'pipe', 'pipe'], detached: true });
let rest = '', timedOut = false; const calls = new Map();
const timer = setTimeout(() => { timedOut = true; try { process.kill(-p.pid, 'SIGKILL'); } catch {} }, Number(MINUTES) * 60000);
p.stdin.on('error', () => {}); p.stdin.end(input); p.stderr.resume();
p.stdout.on('data', (c) => { rest += c; const ls = rest.split('\n'); rest = ls.pop(); ls.forEach(line); });
function line(l) {
  let e; try { e = JSON.parse(l); } catch { return; }
  if (e.type === 'system' && e.subtype === 'init') { r.version = name(e.claude_code_version); r.model_in_session = name(e.model); r.tools_offered = (e.tools || []).map(name); r.mcp = (e.mcp_servers || []).map((m) => name(m.name) + ':' + name(m.status)); }
  if (e.type === 'system' && e.subtype === 'compact_boundary') { r.compactions++; r.compact_trigger = name((e.compact_metadata || {}).trigger); }
  const content = e.message && Array.isArray(e.message.content) ? e.message.content : [];
  for (const b of content) {
    if (e.type === 'assistant' && b.type === 'tool_use') { r.tool_calls[name(b.name)] = (r.tool_calls[name(b.name)] || 0) + 1; calls.set(b.id, b.name); }
    if (e.type === 'user' && b.type === 'tool_result' && calls.get(b.tool_use_id) === 'mcp__ygg__submit' && !b.is_error && JSON.stringify(b.content || '').includes('accepted: the document is a valid')) r.submit_accepted = true;
    if (e.type === 'user' && b.type === 'tool_result' && b.is_error) r.tool_errors = (r.tool_errors || 0) + 1;
  }
  if (e.type === 'result') { r.finished = true; r.result = name(e.subtype); r.is_error = e.is_error === true; r.turns = e.num_turns; if (e.api_error_status) r.api_status = name(e.api_error_status); }
}
p.on('close', (code) => { clearTimeout(timer); r.exit = code; r.seconds = Math.round((Date.now() - t0) / 1000); if (timedOut) r.timed_out = true; console.log(JSON.stringify(r)); });
