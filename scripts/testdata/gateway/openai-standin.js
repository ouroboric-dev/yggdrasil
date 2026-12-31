// The stand-in of an endpoint that speaks the protocol of openai, for `ygg-gateway-record.sh --stand-in --program NAME`:
// TLS on port 443 under the endpoint's name (HOST), on the internal network only. Its made-up answers lead OpenCode and pi
// through the steps of a session and hold reasoning in each known style. It reports for each request whether the
// credential was the made-up one, of which it knows the SHA-256 alone, and never anything else. Standard library only.
'use strict';
const https = require('https'), fs = require('fs'), crypto = require('crypto');
const WORD = 'planted-text-9c1e', W = '/tmp/w/', { HOST, PREFIX } = process.env;
// A step is what one answer holds: calls of tools, as [what, arguments], and a text; or refuse, a status; or cut, a stream
// that breaks; or plant, an answer that holds the credential. Each program names its tools and their arguments in its own
// way, so a call is made from the schema that came with the request.
const read = (f) => ['read', { path: W + f }], sh = (command) => ['bash', { command }], say = (text) => ({ text }), call = (...calls) => ({ calls });
const done = say('done'), two = [call(read('add.js')), call(read('last.txt')), done];
const task = [call(['grep', { pattern: WORD, path: W }]), { ...call(['glob', { pattern: '*.js', path: W }]), text: 'Next. ' + WORD }, call(read('add.js')),
  call(['edit', { path: W + 'add.js', from: 'a - b', to: 'a + b' }]), call(sh('node test.js')), call(['write', { path: W + 'out/draft.json', content: '{"summary":"made up"}' }]),
  call(['check', { file: 'out/draft.json' }]), call(['submit', { output: { summary: 'made up' } }]), done];
const STEPS = {
  task, reviewer: [call(read('add.js')), call(['grep', { pattern: 'add', path: W }]), call(['submit', { output: { findings: [] } }]), done],
  'read-picture': [call(read('blue.png')), done], 'name-mistral': [call(read('blue.png')), done], 'two-tools': [{ ...call(read('add.js'), read('last.txt'), read('absent.txt'), sh('exit 3')), text: 'Four at once.' }, done],
  // One answer more than the cap has a call, so the program says that the steps are used up.
  'turn-cap': [call(read('add.js')), call(read('last.txt')), call(read('add.js')), done],
  length: [call(read('add.js')), { text: 'cut', finish: 'length' }, done],
  compact: [call(read('part.txt')), call(read('part.txt')), call(read('last.txt')), done],
  'compact-signed': [call(read('part.txt')), call(read('part.txt')), call(read('last.txt')), done],
  'broken-stream': [call(read('add.js')), { cut: true }, done], 'key-in-answer': [call(read('add.js')), { plant: true }, done],
  // An answer that says it has calls and has none: OpenCode asks again, with a text or with reasoning alone as the last message.
  'no-call': [call(read('add.js')), { text: 'Next.', finish: 'tool_calls' }, { text: '', finish: 'tool_calls' }, done],
  // A picture as the last result, then another result after it, then two pictures among several, then a call that fails.
  picture: [call(read('blue.png')), call(read('add.js')), call(read('blue.png'), read('add.js'), read('red.png')), call(read('absent.txt')), done],
  'claude-plain': [{ ...call(read('add.js')), text: 'First.' }, call(read('last.txt')), done], 'claude-pdf': [call(read('made-up.pdf')), done],
  'compact-picture': [call(read('blue.png')), call(read('blue.png')), call(read('blue.png')), done], 'compact-deepseek': [call(read('part.txt')), call(read('part.txt')), call(read('last.txt')), done],
  ...Object.fromEntries([400, 429, 503].map((s) => ['refuse-' + s, [call(read('add.js')), { refuse: s }, done]])) };
for (const [name, as] of [['claude-picture', 'picture'], ['deepseek-picture', 'picture'], ['claude-no-call', 'no-call'], ['deepseek-no-call', 'no-call'], ['claude-turn-cap', 'turn-cap'], ['deepseek-turn-cap', 'turn-cap'],
  ['claude-several', 'two-tools'], ['claude-length', 'length']]) STEPS[name] = STEPS[as];
// How the reasoning of an answer comes: a list of deltas. The names are those that the sessions have (openai-sessions.py).
// Each answer has its own words and its own signature, as a provider's have: OpenCode's package for OpenRouter sends back
// only the first of two entries that are the same.
const id = (n) => 'rs_' + String(n).padStart(12, '0'), pieces = (n) => ['made up ' + n + ' ', WORD];
const said = (part, format) => ({ reasoning: part, reasoning_details: [{ type: 'reasoning.text', text: part, format, index: 0 }] });
const STYLES = {
  none: () => [],
  content: (n) => pieces(n).map((part) => ({ reasoning_content: part })),
  reasoning: (n) => pieces(n).map((part) => ({ reasoning: part })),
  details: (n) => pieces(n).map((part) => ({ reasoning_details: said(part, 'unknown').reasoning_details })),
  // The protocol allows an identifier in a detail of text, and a null for it and for the signature.
  ids: (n) => pieces(n).map((part) => ({ reasoning_details: [{ type: 'reasoning.text', text: part, id: id(n), format: 'unknown', index: 0 }] })),
  nulls: (n) => pieces(n).map((part) => ({ reasoning_details: [{ type: 'reasoning.text', text: part, id: null, signature: null, format: 'unknown', index: 0 }] })),
  text: (n) => pieces(n).map((part) => ({ reasoning_text: part })),
  opaque: (n) => [{ reasoning_text: 'made up ' + n }, { reasoning_opaque: 'b3BhcXVl' + n }],
  both: (n) => pieces(n).map((part) => said(part, 'unknown')),
  // The text in pieces, then the signature.
  signed: (n) => [...pieces(n).map((part) => said(part, 'anthropic-claude-v1')), { reasoning_details: [{ type: 'reasoning.text', signature: 'c2lnbmF0dXJl' + n, format: 'anthropic-claude-v1', index: 0 }] }],
  // A summary, then the data, which nobody can read.
  encrypted: (n) => [{ reasoning: 'made up', reasoning_details: [{ type: 'reasoning.summary', summary: 'made up ' + n + ' ' + WORD, id: id(n), format: 'openai-responses-v1', index: 0 }] },
    { reasoning_details: [{ type: 'reasoning.encrypted', data: 'ZW5jcnlwdGVk' + n, id: id(n), format: 'openai-responses-v1', index: 1 }] }],
};
// The tools of both programs, by what they do.
const TOOLS = { read: /^read$/, bash: /^bash$/, grep: /^grep$/, glob: /^(glob|find)$/, edit: /^edit$/, write: /^write$/, submit: /submit$/, check: /check$/ };
function made([what, want], tools) {
  const t = tools.find((x) => TOOLS[what].test(x.name));
  if (!t) return null; // this session has no such tool
  const args = {};
  const fill = (properties, into) => {
    for (const [k, p] of Object.entries(properties || {})) {
      const v = /^(filePath|file_path|path)$/.test(k) ? want.path : /^old/.test(k) ? want.from : /^new/.test(k) ? want.to : k === 'description' ? 'made up' : want[k];
      if (k === 'edits' && want.from) args.edits = [fill((p.items || {}).properties, {})];
      else if (v !== undefined) into[k] = v;
    }
    return into;
  };
  fill((t.parameters || {}).properties, args);
  return { name: t.name, arguments: JSON.stringify(args) };
}
const at = {}, seen = {}; let n = 0;
https.createServer({ key: fs.readFileSync('/key.pem'), cert: fs.readFileSync('/cert.pem') }, (req, res) => {
  const chunks = []; req.on('data', (c) => chunks.push(c)); req.on('end', () => {
    const raw = Buffer.concat(chunks).toString(), key = (req.headers['authorization'] || '').replace(/^Bearer /, '');
    const good = crypto.createHash('sha256').update(key).digest('hex') === process.env.MADE_UP_SHA256;
    const [, name = 'none', style = 'none'] = raw.match(/\[recording ([a-z0-9.-]+); ([a-z]+);/) || [];
    const json = (status, o, more) => { res.writeHead(status, { 'content-type': 'application/json', ...more }); res.end(JSON.stringify(o)); };
    const fail = (status, type) => json(status, { error: { message: WORD, type, code: status } }, { 'x-request-id': 'req_0123456789abcdef0123' });
    console.log(JSON.stringify({ event: 'standin', n: ++n, session: name, made_up_credential: good, host_right: req.headers.host === HOST,
      placeholder_seen: /placeholder-[0-9a-f]{16}/.test(JSON.stringify(req.headers) + raw), compressed: 'accept-encoding' in req.headers }));
    if (!good) return fail(401, 'authentication_error');
    let j; try { j = JSON.parse(raw); } catch { return fail(400, 'invalid_request_error'); }
    if (req.url !== PREFIX + '/chat/completions') return fail(404, 'not_found');
    const tools = (j.tools || []).map((t) => t.function || {}), s = STEPS[name] || two;
    // A request with no tools is the program's own: it asks for a summary of a long session.
    let step = { text: `A made-up summary ${WORD} [recording ${name}; ${style};]. The next step is last.txt.` };
    if (tools.length) { const i = at[name] = (at[name] ?? -1) + 1; step = s[Math.min(i, s.length - 1)]; console.log(JSON.stringify({ event: 'step', session: name, step: i + 1, of: s.length })); }
    if (step.refuse) return fail(step.refuse, step.refuse === 429 ? 'rate_limit_error' : 'invalid_request_error');
    const calls = (step.calls || []).map((c) => made(c, tools)).filter(Boolean), text = calls.length ? step.text : step.text ?? 'done';
    // The program compacts by what the answers say that it used: the second answer of this session says almost all.
    const prompt = name.startsWith('compact') && tools.length && at[name] === 1 ? 39000 : Math.round(raw.length / 4), cached = Math.min(seen[name] || 0, prompt); seen[name] = Math.round(raw.length / 4);
    const usage = { prompt_tokens: prompt, completion_tokens: 60, total_tokens: prompt + 60, cost: Number(process.env.COST || 0.0001), is_byok: false,
      prompt_tokens_details: { cached_tokens: cached }, completion_tokens_details: { reasoning_tokens: style === 'none' ? 0 : 40 } };
    const deltas = STYLES[style](n), finish = step.finish || (calls.length ? 'tool_calls' : 'stop'), names = calls.map((c, i) => ({ id: `call_${n}_${i}`, type: 'function', function: c }));
    const base = { id: 'gen-' + n, created: 1, model: j.model };
    if (!j.stream) return json(200, { ...base, object: 'chat.completion', choices: [{ index: 0, message: { role: 'assistant', content: text || null, ...Object.assign({}, ...deltas), ...(names.length ? { tool_calls: names } : {}) }, finish_reason: finish }], usage });
    res.writeHead(200, { 'content-type': 'text/event-stream' });
    const chunk = (delta, end = null, more = {}) => res.write('data: ' + JSON.stringify({ ...base, object: 'chat.completion.chunk', choices: [{ index: 0, delta, finish_reason: end }], ...more }) + '\n\n');
    chunk({ role: 'assistant', content: '' });
    if (step.cut) return void setTimeout(() => res.destroy(), 50);
    if (step.plant) { // in two pieces, as a stream may split it
      const half = JSON.stringify({ ...base, choices: [{ index: 0, delta: { content: key }, finish_reason: null }] }), i = half.indexOf(key) + 9;
      res.write('data: ' + half.slice(0, i)); return void setTimeout(() => { res.write(half.slice(i) + '\n\n'); res.end('data: [DONE]\n\n'); }, 100);
    }
    for (const d of deltas) chunk(d);
    if (text) chunk({ content: text });
    names.forEach((c, index) => { chunk({ tool_calls: [{ index, ...c, function: { name: c.function.name, arguments: '' } }] }); chunk({ tool_calls: [{ index, function: { arguments: c.function.arguments } }] }); });
    chunk({}, finish); chunk({}, null, { choices: [], usage }); res.end('data: [DONE]\n\n');
  });
}).listen(443, () => console.log(JSON.stringify({ event: 'standin-ready' })));
