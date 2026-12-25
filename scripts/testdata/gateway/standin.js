// The stand-in provider of `ygg-gateway-record.sh --stand-in`: TLS on port 443 under the provider's name, on the internal
// network only, with made-up answers that drive each session through its steps. It reports, for each request, whether
// the credential was the made-up one (of which it knows the SHA-256 alone), and never anything else. Standard library only.
'use strict';
const https = require('https'), fs = require('fs'), zlib = require('zlib'), crypto = require('crypto');
const WORD = 'planted-text-9c1e', W = '/tmp/w/';
const T = (name, input) => ({ tool: name, input });
const task = [T('Grep', { pattern: WORD, path: W }), T('Glob', { pattern: '*.js' }), T('Read', { file_path: W + 'add.js' }), T('Edit', { file_path: W + 'add.js', old_string: 'a - b', new_string: 'a + b' }),
  T('Bash', { command: 'node test.js', description: 'Run the test' }), T('Write', { file_path: W + 'out/draft.json', content: '{"summary":"made up ' + WORD + '"}' }),
  T('mcp__ygg__check', { file: 'out/draft.json' }), T('mcp__ygg__submit', { file: 'out/draft.json' }), 'done'];
const pair = [T('Bash', { command: 'sleep 3; echo one' }), T('Bash', { command: 'sleep 3; echo one' }), 'ok'];
const add = T('Read', { file_path: W + 'add.js' });
// A step is a tool to call, a text to end with, { blocks }: the contents of the answer as they are, { cut }: a stream that
// breaks each time until the program asks for an answer that is not streamed, or { refuse }: a refusal of the gateway.
const thinking = { type: 'thinking', thinking: 'made up ' + WORD, signature: 'bWFkZXVw' };
const refused = (refuse) => [add, { refuse }, 'ok'];
const REFUSAL = { 400: 'invalid_request_error', 408: 'timeout_error', 413: 'request_too_large', 503: 'api_error' };
const large = [T('Read', { file_path: W + 'large.txt' }), 'done'];
const STEPS = { task, 'tools-opus': task, 'tools-claude-sonnet-5': task, 'large-sonnet': large, 'large-opus': large, 'large-claude-sonnet-5': large,
  thinking: [{ blocks: [thinking, { type: 'text', text: 'first ' + WORD }, add] }, { blocks: [thinking, { type: 'text', text: 'ok' }] }],
  redacted: [{ blocks: [{ type: 'redacted_thinking', data: 'bWFkZXVw' }, add] }, 'ok'],
  'two-tools': [{ blocks: [add, T('Glob', { pattern: '*.js' })] }, 'ok'],
  'empty-text': [{ blocks: [{ type: 'text', text: '' }, add] }, { blocks: [{ type: 'text', text: '' }] }],
  'read-pdf': [T('Read', { file_path: W + 'paper.pdf' }), 'ok'], 'read-pdf-pages': [T('Read', { file_path: W + 'paper.pdf', pages: '1' }), 'ok'],
  'read-notebook': [T('Read', { file_path: W + 'book.ipynb' }), 'ok'],
  'tool-fails': [T('Bash', { command: 'exit 3' }), T('Read', { file_path: W + 'absent.txt' }), T('Edit', { file_path: W + 'add.js', old_string: 'absent', new_string: 'x' }), 'ok'],
  'broken-stream': [add, { cut: true }, 'ok'],
  'refuse-400': refused(400), 'refuse-408': refused(408), 'refuse-413': refused(413), 'refuse-413-picture': [T('Read', { file_path: W + 'blue.png' }), { refuse: 413 }, 'ok'], 'refuse-503': refused(503),
  long: [...Array.from({ length: 44 }, (_, i) => [add, T('Grep', { pattern: 'add', path: W }), T('Glob', { pattern: '*' }), T('Bash', { command: 'echo ' + i }), T('Write', { file_path: W + `out/${i}.txt`, content: WORD }), T('Read', { file_path: W + 'blue.png' })][i % 6]), 'done'],
  'compact-twice': [T('Read', { file_path: W + 'part.txt' }), { blocks: [T('Read', { file_path: W + 'part2.txt' }), T('Read', { file_path: W + 'blue.png' })] }, T('Read', { file_path: W + 'last.txt' }), 'pear'],
  'pair-a': pair, 'pair-b': pair,
  picture: [T('Read', { file_path: W + 'blue.png' }), 'red and blue'],
  reviewer: [T('Read', { file_path: W + 'add.js' }), T('Grep', { pattern: 'add', path: W }), T('mcp__ygg__submit', { output: { findings: [] } }), 'done'],
  compact: [T('Read', { file_path: W + 'part.txt' }), T('Read', { file_path: W + 'last.txt' }), 'pear'],
  subagent: [T('Agent', { description: 'x', prompt: 'say ok', subagent_type: 'general-purpose' }), 'I have no such tool'] };
const at = {}; let n = 0;
https.createServer({ key: fs.readFileSync('/key.pem'), cert: fs.readFileSync('/cert.pem') }, (req, res) => {
  const chunks = []; req.on('data', (c) => chunks.push(c)); req.on('end', () => {
    const raw = Buffer.concat(chunks).toString(), auth = req.headers['authorization'] || '';
    const good = crypto.createHash('sha256').update(auth.replace(/^Bearer /, '')).digest('hex') === process.env.MADE_UP_SHA256, beta = String(req.headers['anthropic-beta'] || '');
    const name = (raw.match(/\[recording ([a-z0-9-]+);/) || [])[1] || 'none';
    console.log(JSON.stringify({ event: 'standin', n: ++n, session: name, made_up_credential: good, placeholder_seen: /placeholder-[0-9a-f]{16}/.test(JSON.stringify(req.headers) + raw), oauth_value: beta.includes('oauth-'), host_right: req.headers.host === 'api.anthropic.com', path: req.url.split('?')[0].replace(/[0-9a-f-]{36}/, '{id}'), body_kb: Math.round(raw.length / 1024),
      empty_text: /"type":"text","text":""/.test(raw) }));
    const head = { 'request-id': 'req_0123456789abcdef0123', 'anthropic-organization-id': '11111111-2222-4333-8444-555555555555', 'anthropic-ratelimit-unified-5h-utilization': '0.7654321' };
    const fail = (s, type) => { res.writeHead(s, { ...head, 'content-type': 'application/json' }); res.end(JSON.stringify({ type: 'error', error: { type, message: WORD } })); };
    if (!good || !beta.includes('oauth-')) return fail(401, 'authentication_error');
    let j; try { j = JSON.parse(raw); } catch { return fail(400, 'invalid_request_error'); }
    if (req.url.includes('/count_tokens')) { res.writeHead(200, { ...head, 'content-type': 'application/json' }); return res.end(JSON.stringify({ input_tokens: Math.round(raw.length / 4) })); }
    const last = JSON.stringify((j.messages || []).slice(-2));
    const summary = /provide your summary/i.test(last); // the request to compact ends with these words, then a system message
    let step;
    if (summary) step = `<summary>1. A made-up summary ${WORD} [recording ${name};]. The next step is last.txt.</summary>`;
    else {
      const s = STEPS[name] || ['ok'], i = at[name] = (at[name] ?? -1) + 1; step = s[Math.min(i, s.length - 1)];
      if (step.cut && j.stream) { // the start of an answer, then the end of the connection
        at[name]--; res.writeHead(200, { ...head, 'content-type': 'text/event-stream' });
        res.write(`event: message_start\ndata: ${JSON.stringify({ type: 'message_start', message: { id: 'msg_' + n, type: 'message', role: 'assistant', model: j.model, content: [], stop_reason: null, stop_sequence: null, usage: { input_tokens: 9, output_tokens: 1 } } })}\n\n`);
        return void setTimeout(() => res.destroy(), 50);
      }
      if (step.cut) step = 'ok';
      if (step.refuse) { res.writeHead(step.refuse, { 'content-type': 'application/json', connection: 'close' }); return res.end(JSON.stringify({ type: 'error', error: { type: REFUSAL[step.refuse], message: 'ygg-gateway refused this request ' + WORD } })); }
    }
    const auto = j.thinking && step.tool ? [thinking] : [];
    const blocks = (step.blocks || [...auto, step]).map((b, i) => (typeof b === 'string' ? { type: 'text', text: b } : b.tool ? { type: 'tool_use', id: `toolu_${n}_${i}`, name: b.tool, input: b.input } : b));
    const stop_reason = blocks.some((b) => b.type === 'tool_use') ? 'tool_use' : 'end_turn';
    const usage = { input_tokens: Math.round(raw.replace(/"data":"[^"]*"/g, '').length / 4), output_tokens: 87654321 % 97, cache_creation_input_tokens: 0, cache_read_input_tokens: 3 };
    const ev = [['message_start', { message: { id: 'msg_' + n, type: 'message', role: 'assistant', model: j.model, content: [], stop_reason: null, stop_sequence: null, usage } }]];
    // Each content comes as the provider streams it: an empty start, its parts, its end. A redacted one is whole at once.
    const EMPTY = { thinking: { type: 'thinking', thinking: '', signature: '' }, text: { type: 'text', text: '' } };
    const deltas = (b) => (b.type === 'thinking' ? [{ type: 'thinking_delta', thinking: b.thinking }, { type: 'signature_delta', signature: b.signature }] : b.type === 'tool_use' ? [{ type: 'input_json_delta', partial_json: JSON.stringify(b.input) }] : b.text ? [{ type: 'text_delta', text: b.text }] : []);
    blocks.forEach((b, index) => ev.push(['content_block_start', { index, content_block: b.type === 'tool_use' ? { ...b, input: {} } : EMPTY[b.type] || b }], ...deltas(b).map((delta) => ['content_block_delta', { index, delta }]), ['content_block_stop', { index }]));
    ev.push(['message_delta', { delta: { stop_reason, stop_sequence: null }, usage: { output_tokens: 13 } }], ['message_stop', {}]);
    setTimeout(() => {
      if (!j.stream) { res.writeHead(200, { ...head, 'content-type': 'application/json' }); return res.end(JSON.stringify({ id: 'msg_' + n, type: 'message', role: 'assistant', model: j.model, content: blocks, stop_reason, stop_sequence: null, usage })); }
      const text = ev.map(([t, d]) => `event: ${t}\ndata: ${JSON.stringify({ type: t, ...d })}\n\n`).join('');
      const gz = /gzip/.test(req.headers['accept-encoding'] || ''); // compressed, as the provider may answer
      res.writeHead(200, { ...head, 'content-type': 'text/event-stream', ...(gz ? { 'content-encoding': 'gzip' } : {}) }); res.end(gz ? zlib.gzipSync(text) : text);
    }, name.startsWith('pair-') ? 700 : 50); // the two of the pair must meet
  });
}).listen(443, () => console.log(JSON.stringify({ event: 'standin-ready' })));
