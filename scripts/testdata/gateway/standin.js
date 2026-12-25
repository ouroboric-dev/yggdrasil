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
const STEPS = { task, 'pair-a': pair, 'pair-b': pair,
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
    console.log(JSON.stringify({ event: 'standin', n: ++n, session: name, made_up_credential: good, placeholder_seen: /placeholder-[0-9a-f]{16}/.test(JSON.stringify(req.headers) + raw), oauth_value: beta.includes('oauth-'), host_right: req.headers.host === 'api.anthropic.com', path: req.url.split('?')[0].replace(/[0-9a-f-]{36}/, '{id}'), body_kb: Math.round(raw.length / 1024) }));
    const head = { 'request-id': 'req_0123456789abcdef0123', 'anthropic-organization-id': '11111111-2222-4333-8444-555555555555', 'anthropic-ratelimit-unified-5h-utilization': '0.7654321' };
    const fail = (s, type) => { res.writeHead(s, { ...head, 'content-type': 'application/json' }); res.end(JSON.stringify({ type: 'error', error: { type, message: WORD } })); };
    if (!good || !beta.includes('oauth-')) return fail(401, 'authentication_error');
    let j; try { j = JSON.parse(raw); } catch { return fail(400, 'invalid_request_error'); }
    if (req.url.includes('/count_tokens')) { res.writeHead(200, { ...head, 'content-type': 'application/json' }); return res.end(JSON.stringify({ input_tokens: Math.round(raw.length / 4) })); }
    const last = JSON.stringify((j.messages || []).slice(-2));
    const summary = /provide your summary/i.test(last); // the request to compact ends with these words, then a system message
    let step;
    if (summary) step = `<summary>1. A made-up summary ${WORD} [recording ${name};]. The next step is last.txt.</summary>`;
    else { const s = STEPS[name] || ['ok'], i = at[name] = (at[name] ?? -1) + 1; step = s[Math.min(i, s.length - 1)]; }
    const tool = typeof step === 'object';
    const usage = { input_tokens: Math.round(raw.replace(/"data":"[^"]*"/g, '').length / 4), output_tokens: 87654321 % 97, cache_creation_input_tokens: 0, cache_read_input_tokens: 3 };
    const ev = [['message_start', { message: { id: 'msg_' + n, type: 'message', role: 'assistant', model: j.model, content: [], stop_reason: null, stop_sequence: null, usage } }]];
    let ix = 0;
    if (j.thinking && tool) ev.push(['content_block_start', { index: ix, content_block: { type: 'thinking', thinking: '', signature: '' } }], ['content_block_delta', { index: ix, delta: { type: 'thinking_delta', thinking: 'made up ' + WORD } }], ['content_block_delta', { index: ix, delta: { type: 'signature_delta', signature: 'bWFkZXVw' } }], ['content_block_stop', { index: ix++ }]);
    ev.push(['content_block_start', { index: ix, content_block: tool ? { type: 'tool_use', id: 'toolu_' + n, name: step.tool, input: {} } : { type: 'text', text: '' } }],
      ['content_block_delta', { index: ix, delta: tool ? { type: 'input_json_delta', partial_json: JSON.stringify(step.input) } : { type: 'text_delta', text: step } }], ['content_block_stop', { index: ix }],
      ['message_delta', { delta: { stop_reason: tool ? 'tool_use' : 'end_turn', stop_sequence: null }, usage: { output_tokens: 13 } }], ['message_stop', {}]);
    setTimeout(() => {
      if (!j.stream) { res.writeHead(200, { ...head, 'content-type': 'application/json' }); return res.end(JSON.stringify({ id: 'msg_' + n, type: 'message', role: 'assistant', model: j.model, content: [{ type: 'text', text: 'ok ' + WORD }], stop_reason: 'end_turn', stop_sequence: null, usage })); }
      const text = ev.map(([t, d]) => `event: ${t}\ndata: ${JSON.stringify({ type: t, ...d })}\n\n`).join('');
      const gz = /gzip/.test(req.headers['accept-encoding'] || ''); // compressed, as the provider may answer
      res.writeHead(200, { ...head, 'content-type': 'text/event-stream', ...(gz ? { 'content-encoding': 'gzip' } : {}) }); res.end(gz ? zlib.gzipSync(text) : text);
    }, 700);
  });
}).listen(443, () => console.log(JSON.stringify({ event: 'standin-ready' })));
