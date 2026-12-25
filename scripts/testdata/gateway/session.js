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
const small = () => put('add.js', `// ${WORD}\nmodule.exports = (a, b) => a + b;\n`);
const oneRead = { prompt: 'Read add.js with the Read tool. Then reply with the single word ok.', setup: small };
function pdf() { // one page with one line of text
  const text = `BT /F1 12 Tf 20 100 Td (${WORD}) Tj ET`;
  const objects = ['<</Type/Catalog/Pages 2 0 R>>', '<</Type/Pages/Kids[3 0 R]/Count 1>>', '<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 200]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>>', `<</Length ${text.length}>>\nstream\n${text}\nendstream`, '<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>'];
  let out = '%PDF-1.4\n'; const at = objects.map((o, i) => { const p = out.length; out += `${i + 1} 0 obj\n${o}\nendobj\n`; return p; }), x = out.length;
  return out + `xref\n0 6\n0000000000 65535 f \n${at.map((p) => String(p).padStart(10, '0') + ' 00000 n \n').join('')}trailer\n<</Size 6/Root 1 0 R>>\nstartxref\n${x}\n%%EOF\n`;
}
const notebook = () => JSON.stringify({ nbformat: 4, nbformat_minor: 5, metadata: { language_info: { name: 'python' } }, cells: [
  { cell_type: 'markdown', id: 'a', metadata: {}, source: ['# ' + WORD] },
  { cell_type: 'code', id: 'b', metadata: {}, execution_count: 1, source: ['1 + 1'], outputs: [{ output_type: 'stream', name: 'stdout', text: ['2\n'] },
    { output_type: 'display_data', metadata: {}, data: { 'image/png': png(30, 30, 200).toString('base64'), 'text/plain': ['a picture'] } }, { output_type: 'error', ename: 'E', evalue: 'made up', traceback: ['made up'] }] }] });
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
  thinking: oneRead, redacted: oneRead, 'two-tools': oneRead, 'empty-text': oneRead,
  // The cap on retries is not the adapter's. It brings the request that is not streamed within seconds and not minutes.
  'broken-stream': { ...oneRead, env: { CLAUDE_CODE_MAX_RETRIES: '2' } },
  'refuse-400': oneRead, 'refuse-408': oneRead, 'refuse-413': oneRead, 'refuse-413-picture': { prompt: 'Read blue.png with the Read tool. Then stop.', setup() { put('blue.png', png(30, 30, 200)); } }, 'refuse-503': oneRead,
  'read-pdf': { prompt: 'Read paper.pdf with the Read tool. Then stop.', setup() { put('paper.pdf', pdf()); } },
  'read-pdf-pages': { prompt: 'Read page 1 of paper.pdf with the Read tool and its field pages. Then stop.', setup() { put('paper.pdf', pdf()); } },
  'read-notebook': { prompt: 'Read book.ipynb with the Read tool. Then stop.', setup() { put('book.ipynb', notebook()); } },
  'tool-fails': { prompt: 'Run `exit 3` with Bash, read absent.txt with Read, and replace a text that is not in add.js with Edit. Then stop.', setup: small },
  long: { prompt: 'Use Read, Grep, Glob, Bash and Write in turn, 44 times in all, one call at a time. Then stop.', setup() { small(); put('blue.png', png(30, 30, 200)); } },
  subagent: { prompt: 'Start a subagent with your tool for that (it is named Agent or Task) and let it answer with the word ok. If you have no such tool, say so in one short sentence. Use no other tool, and stop.' },
};
KINDS['compact-twice'] = { ...KINDS.compact, prompt: 'Read part.txt, then part2.txt and blue.png together, then last.txt with the Read tool. Then reply with the word that last.txt holds.',
  setup() { KINDS.compact.setup(); put('blue.png', png(30, 30, 200)); put('part2.txt', fs.readFileSync('part.txt', 'utf8').replaceAll('Line', 'Row')); } };
const large = { prompt: 'Read large.txt with the Read tool in one call. Then stop.', // more than the tool takes in tokens, less than it takes in bytes
  setup() { put('large.txt', Array.from({ length: 1900 }, (_, l) => `Line ${l + 1}: a plain filler sentence for the recording of a large file, ${WORD}.`).join('\n') + '\n'); } };
const k = KINDS[NAME] || (/^(alias|full)-/.test(NAME) ? short : /^tools-/.test(NAME) ? KINDS.task : /^large-/.test(NAME) ? large : null);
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
  if (e.type === 'system' && e.subtype === 'api_retry') r.retries = (r.retries || 0) + 1;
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
