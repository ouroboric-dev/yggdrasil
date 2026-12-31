// Test only: what holds the money and the key in the part of ygg-gateway-record.sh against OpenRouter. It runs the real
// recorder under preload.js, asks it as a session would, and is the provider itself, on 127.0.0.1.
//   node paid-cases.js FOLDER   FOLDER has key.pem and cert.pem of openrouter.ai. Prints ok or FAIL for each case
'use strict';
const https = require('https'), http = require('http'), fs = require('fs'), path = require('path'), { spawn } = require('child_process'), crypto = require('crypto');
// Letters alone, so that no rule for identifiers hides the key before the one for the key does.
const T = process.argv[2], KEY = 'made-up-' + Array.from(crypto.randomBytes(24), (b) => 'ghijklmnopqrstuv'[b % 16]).join(''), M = 'maker/model', PREFIX = '/api/v1';
const IN = 1e-6, OUT = 1e-5; // dollars for a token, the dearest of the two providers below
const cases = []; let failed = 0;
const until = async (ok, what) => { for (let i = 0; i < 30000; i++) { if (ok()) return; await new Promise((r) => setTimeout(r, 10)); } throw new Error('waited in vain for ' + what); };
const near = (a, b) => Math.abs(a - b) < 2e-6;
const pricing = { prompt: String(IN / 2), completion: String(OUT), request: '0', image: '0' };
const LISTS = { '/models/user': { data: [{ id: M, canonical_slug: M + '-1211' }] }, '/endpoints/zdr': { data: [{ model_id: M + '-1211' }] }, [`/models/${M}/endpoints`]: { data: { endpoints: [{ pricing }, { pricing: { ...pricing, prompt: String(IN) } }] } } };
const usage = (more) => ({ prompt_tokens: 10, completion_tokens: 5, cost: 0.0001, is_byok: false, ...more });
const answer = (u, more = {}) => ({ status: 200, body: 'data: ' + JSON.stringify({ choices: [{ delta: { content: 'ok' } }], ...(u ? { usage: u } : {}) }) + '\n\ndata: [DONE]\n\n', ...more });
const body = (more) => ({ model: M, max_tokens: 1000, messages: [{ role: 'user', content: 'x'.repeat(2000) }], ...more });
// The most that a request may cost: its bytes / 2 and its whole max_tokens, at the dearest prices.
const most = (b) => Math.ceil(JSON.stringify(b).length / 2) * IN + b.max_tokens * OUT;

async function start({ limit = 1, lists = {}, reply }) {
  const state = fs.mkdtempSync(path.join(T, 'recorder-')), got = [], all = { ...LISTS, ...lists };
  const server = https.createServer({ key: fs.readFileSync(T + '/key.pem'), cert: fs.readFileSync(T + '/cert.pem') }, (req, res) => {
    let t = ''; req.on('data', (c) => { t += c; }); req.on('end', async () => {
      const at = req.url.slice(PREFIX.length).split('?')[0];
      if (req.method === 'GET') { const l = all[at] ?? { status: 404 }; res.writeHead(l.status || 200); return res.end(JSON.stringify(l)); }
      got.push(JSON.parse(t));
      const a = await reply(got.length, got.at(-1));
      if (a.drop) return req.socket.destroy();
      res.writeHead(a.status, { 'content-type': 'text/event-stream', ...a.headers }); res.end(a.body || JSON.stringify({ error: { type: 'made_up' } }));
    });
  });
  server.keepAliveTimeout = 0; // as in preload.js
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  fs.writeFileSync(state + '/standin.port', String(server.address().port));
  const names = ['a', 'b', 'c'], placeholder = (n) => 'placeholder-' + n.repeat(16);
  const p = spawn(process.execPath, ['--require', __dirname + '/preload.js', __dirname + '/../recorder.js'], { stdio: ['pipe', 'pipe', 'pipe'], env: { PATH: process.env.PATH, FAKE_STATE: state, NODE_EXTRA_CA_CERTS: T + '/cert.pem', PROTOCOL: 'openai',
    UPSTREAM: JSON.stringify({ host: 'openrouter.ai', prefix: PREFIX }), LIMIT_USD: String(limit), BIND_SUBNET: '127.0.0.0/8', MODELS: JSON.stringify(Object.fromEntries(names.map((n) => [n, M]))), SESSIONS: names.map((n) => `${n}:${placeholder(n)}:20:`).join() } });
  let out = '', err = ''; p.stdout.on('data', (c) => { out += c; }); p.stderr.on('data', (c) => { err += c; });
  const over = new Promise((ok) => p.on('close', ok));
  p.stdin.write(KEY + '\n'); const beat = setInterval(() => p.stdin.write('beat\n'), 2000);
  const r = { got, pid: p.pid, out: () => out, err: () => err, lines: () => out.split('\n').filter(Boolean).map((l) => JSON.parse(l)),
    spent: () => Number((err.match(/^spent (.*)$/gm) || ['spent 0']).at(-1).slice(6)),
    ask: (b, session = 'a', leave) => new Promise((ok) => {
      const q = http.request({ host: '127.0.0.1', port: Number(fs.readFileSync(state + '/gateway.port', 'utf8')), method: 'POST', path: PREFIX + '/chat/completions', headers: { authorization: 'Bearer ' + placeholder(session) } }, (a) => {
        let t = ''; a.on('data', (c) => { t += c; }); a.on('error', () => {}); a.on('close', () => ok({ status: a.statusCode, headers: JSON.stringify(a.headers), text: t })); });
      q.on('error', () => ok({ status: 0, headers: '', text: '' })); q.end(JSON.stringify(b)); if (leave) leave.then(() => q.destroy());
    }),
    end: async () => { clearInterval(beat); p.stdin.end(); await over; server.closeAllConnections(); server.close(); } };
  await until(() => /"ready"/.test(out), 'the recorder');
  return r;
}
function test(what, o, body) { cases.push([what, o, body]); }
const is = (ok, what) => { if (!ok) throw new Error(what); };

// --- the money ---
test('the costs that the provider names are added up', { reply: () => answer(usage()) }, async (r) => {
  await r.ask(body()); await r.ask(body()); is(near(r.spent(), 0.0002), r.spent()); });
for (const [what, u] of [['no usage', null], ['no cost', usage({ cost: undefined })], ['a word as its cost', usage({ cost: 'free' })], ['a cost below 0', usage({ cost: -1 })], ['an own key and no figure for it', usage({ is_byok: true })]]) {
  test(`an answer with ${what} counts as the most`, { reply: () => answer(u) }, async (r) => { await r.ask(body()); is(near(r.spent(), most(body())), r.spent()); });
}
test('with an own key at the provider, its cost counts beside the fee', { reply: () => answer(usage({ is_byok: true, cost_details: { upstream_inference_cost: 0.002 } })) }, async (r) => {
  await r.ask(body()); is(near(r.spent(), 0.0021), r.spent()); });
for (const status of [400, 401, 402, 403, 404, 413, 429, 408, 500, 502, 503, 504, 529]) {
  const free = status < 500 && status !== 408;
  test(`an answer ${status} counts ${free ? '0' : 'as the most'}`, { reply: () => ({ status }) }, async (r) => { await r.ask(body()); is(near(r.spent(), free ? 0 : most(body())) && /^spent /m.test(r.err()), r.spent()); });
}
test('a cost that an error names is the cost', { reply: () => ({ status: 500, body: JSON.stringify({ error: { code: 500 }, usage: usage() }) }) }, async (r) => { await r.ask(body()); is(near(r.spent(), 0.0001), r.spent()); });
test('a lost connection counts as the most', { reply: () => ({ drop: true }) }, async (r) => { const a = await r.ask(body()); is(a.status === 502 && near(r.spent(), most(body())), `${a.status} ${r.spent()}`); });
test('a session that goes away counts as the most', { reply: () => new Promise(() => {}) }, async (r) => {
  await r.ask(body(), 'a', until(() => r.got.length === 1, 'the request')); await until(() => /^spent/m.test(r.err()), 'the sum'); is(near(r.spent(), most(body())), r.spent()); });
test('a request that is open when the recording ends counts as the most', { reply: () => new Promise(() => {}) }, async (r) => {
  const open = r.ask(body()); await until(() => r.got.length === 1, 'the request'); await r.end(); await open; is(near(r.spent(), most(body())), r.spent()); });
test('Ctrl-C does not end the recorder before it has said the sum', { reply: () => answer(usage()) }, async (r) => {
  await r.ask(body()); process.kill(r.pid, 'SIGINT'); process.kill(r.pid, 'SIGTERM'); await r.ask(body()); is(r.got.length === 2 && near(r.spent(), 0.0002), `${r.got.length} ${r.spent()}`); });
let go; const gate = new Promise((ok) => { go = ok; });
test('three open requests stay within the limit together', { limit: 1.5 * most(body()), reply: () => gate.then(() => answer(usage())) }, async (r) => {
  const asked = ['a', 'b', 'c'].map((s) => r.ask(body(), s)); await until(() => r.lines().filter((l) => l.event === 'refused').length === 2, 'two refusals');
  go(); const s = (await Promise.all(asked)).map((a) => a.status).sort(); is(r.got.length === 1 && String(s) === '200,402,402', `${r.got.length} sent, ${s}`); });
test('what an ended request held back is free again', { limit: 1.5 * most(body()), reply: () => answer(usage()) }, async (r) => {
  for (let i = 0; i < 5; i++) is((await r.ask(body())).status === 200, 'request ' + i); });
test('the input is part of the most', { limit: 1000 * OUT + 0.0005, reply: () => answer(usage()) }, async (r) => { is((await r.ask(body())).status === 402 && !r.got.length, 'it was sent'); });
test('a picture is part of the most', { limit: most(body()) + 0.002, reply: () => answer(usage()) }, async (r) => {
  const b = body(); b.messages.push({ role: 'user', content: [{ type: 'image_url', image_url: { url: 'data:image/png;base64,eA==' } }] }); is((await r.ask(b)).status === 402 && !r.got.length, 'it was sent'); });
const priced = (more) => ({ [`/models/${M}/endpoints`]: { data: { endpoints: [{ pricing }, { pricing: { ...pricing, prompt: String(IN), ...more } }] } } });
const withPicture = body({ messages: [{ role: 'user', content: [{ type: 'image_url', image_url: { url: 'data:image/png;base64,eA==' } }] }] });
const above = (b) => most(b) + 3000 * IN + 0.002; // enough at the plain prices
for (const [what, more, b] of [['a price for each picture', { image: '0.01' }, withPicture], ['a dearer step for its input', { overrides: [{ prompt: String(20 * IN) }] }, body()], ['a dearer step for its output', { overrides: [{ completion: String(2 * OUT) }] }, body()]]) {
  test(`${what} is part of the most`, { limit: above(b), lists: priced(more), reply: () => answer(usage()) }, async (r) => { is((await r.ask(b)).status === 402 && !r.got.length, 'it was sent'); });
  test(`${what}: without it the same request is sent`, { limit: above(b), lists: priced({}), reply: () => answer(usage()) }, async (r) => { is((await r.ask(b)).status === 200, 'it was refused'); });
}
for (const [what, more] of [['no max_tokens', { max_tokens: undefined }], ['max_tokens 0', { max_tokens: 0 }], ['a word as max_tokens', { max_tokens: 'many' }], ['two answers', { n: 2 }], ['another model', { model: 'maker/dear' }]]) {
  test(`a request with ${what} is not sent`, { reply: () => answer(usage()) }, async (r) => { is((await r.ask(body(more))).status === 402 && !r.got.length, 'it was sent'); });
}
for (const [what, u] of [['input', { prompt_tokens: 1e6 }], ['output', { completion_tokens: 1001 }]]) {
  test(`more ${what} than the bound ends the recording`, { reply: () => answer(usage(u)) }, async (r) => {
    await r.ask(body()); is((await r.ask(body(), 'b')).status === 402 && r.got.length === 1 && r.lines().some((l) => l.event === 'limit'), `${r.got.length} sent`); });
}
for (const [status, event] of [[401, 'halted'], [402, 'limit']]) {
  test(`${status} ends the recording for every session`, { reply: () => ({ status }) }, async (r) => {
    await r.ask(body()); await r.ask(body()); await r.ask(body(), 'b'); is(r.got.length === 1 && r.lines().some((l) => l.event === event), `${r.got.length} sent`); });
}

// --- which models the key can reach ---
const model = (r) => r.lines().find((l) => l.event === 'model');
const reach = (what, lists, reachable, strict) => test(what, { lists, reply: () => answer(usage()) }, async (r) => { const m = model(r); is(m.reachable === reachable && m.no_retention === strict, JSON.stringify(m)); });
reach('a model on both lists', {}, 'yes', 'yes');
reach('a model that the key may not use', { '/models/user': { data: [{ id: 'maker/other' }] } }, 'no', 'not read');
reach('a model that only providers that keep data serve', { '/endpoints/zdr': { data: [{ model_id: 'maker/other' }] } }, 'yes', 'no');
reach('a model under its long name', { '/models/user': { data: [{ id: 'maker/short', canonical_slug: M }] }, '/endpoints/zdr': { data: [{ model_id: M }] } }, 'yes', 'yes');
for (const status of [403, 404, 500, 503]) reach(`lists that answer ${status} say nothing of a model`, { '/models/user': { status }, '/endpoints/zdr': { status } }, 'not read', 'not read');
reach('a list with a further page does not say that a model is missing', { '/models/user': { data: [{ id: 'maker/other' }], links: { next: 'https://example.invalid' } } }, 'not read', 'not read');
reach('a model with no price', { [`/models/${M}/endpoints`]: { data: { endpoints: [] } } }, 'no price', 'yes');
reach('a price that is a word', { [`/models/${M}/endpoints`]: { data: { endpoints: [{ pricing: { ...pricing, image: 'dear' } }] } } }, 'no price', 'yes');
test('a model with no price is not asked', { lists: { [`/models/${M}/endpoints`]: { data: { endpoints: [] } } }, reply: () => answer(usage()) }, async (r) => { is((await r.ask(body())).status === 402 && !r.got.length, 'it was sent'); });
test('a key that the provider refuses ends the recording before a request', { lists: { '/models/user': { status: 401 } }, reply: () => answer(usage()) }, async (r) => { await r.ask(body()); is(!r.got.length && r.lines().some((l) => l.event === 'halted'), 'it went on'); });
for (const status of [403, 404, 503]) {
  test(`${status} to the first request of a session ends that session alone`, { reply: (n) => (n === 1 ? { status } : answer(usage())) }, async (r) => {
    await r.ask(body()); const again = await r.ask(body()), other = await r.ask(body(), 'b');
    is(again.status === 403 && other.status === 200 && r.got.length === 2 && r.lines().filter((l) => l.unserved).length === 1, `${again.status} ${other.status} ${r.got.length}`); });
  test(`${status} after an answer does not end the session`, { reply: (n) => (n === 2 ? { status } : answer(usage())) }, async (r) => {
    await r.ask(body()); await r.ask(body()); is((await r.ask(body())).status === 200 && !r.lines().some((l) => l.unserved), 'it ended'); });
}

// --- the key ---
test('the key in a header of an answer goes no further, and is recorded as found', { reply: () => answer(usage(), { headers: { 'x-made-up': 'Bearer ' + KEY, 'retry-after': KEY } }) }, async (r) => {
  const a = await r.ask(body()); is(!a.headers.includes(KEY) && r.lines().some((l) => l.credential_in_answer), a.headers.replaceAll(KEY, 'KEY')); });
test('of the headers of an answer two go on', { reply: () => answer(usage(), { headers: { 'x-made-up': '1', 'set-cookie': 'a=b', 'retry-after': '3' } }) }, async (r) => {
  const a = await r.ask(body()); is(!/x-made-up|set-cookie/.test(a.headers) && /retry-after/.test(a.headers), a.headers); });
test('the key in the text of an answer cuts it', { reply: () => answer(usage(), { body: `data: {"choices":[{"delta":{"content":"${KEY}"}}]}\n\n` }) }, async (r) => {
  const a = await r.ask(body()); is(!a.text.includes(KEY.slice(0, 12)) && r.lines().some((l) => l.credential_in_answer && l.cut), 'it went on'); });
test('the key as the name of a field is in no record', { reply: () => answer(usage()) }, async (r) => { await r.ask(body({ [KEY]: { [KEY]: 1 }, stop: [KEY] })); is(r.got.length === 1, 'not sent'); });
test('the key as a type and as a model is in no record', { reply: () => ({ status: 400, body: JSON.stringify({ error: { type: KEY } }) }) }, async (r) => { await r.ask(body({ tools: [{ type: KEY }], x: { model: KEY } })); is(r.got.length === 1, 'not sent'); });
test('whether an answer held reasoning is recorded, and none of it', { reply: (n) => answer(usage(), n === 1 ? { body: `data: ${JSON.stringify({ choices: [{ delta: { reasoning: 'planted' } }], usage: usage() })}\n\n` } : {}) }, async (r) => {
  await r.ask(body()); await r.ask(body()); is(String(r.lines().filter((l) => l.event === 'request').map((l) => l.reasoning === true)) === 'true,false' && !r.out().includes('planted'), 'reasoning'); });

// --- what the lists of the gateway are judged by ---
const STRICT = { data_collection: 'deny', zdr: true, allow_fallbacks: false };
for (const [what, provider, strict] of [['the three strict settings', STRICT, true], ['no settings', undefined, false], ...Object.keys(STRICT).map((k) => ['no ' + k, { ...STRICT, [k]: undefined }, false]), ['zdr off', { ...STRICT, zdr: false }, false]]) {
  test(`a request with ${what} is ${strict ? '' : 'not '}a strict one`, { reply: () => answer(usage()) }, async (r) => { await r.ask(body({ provider })); is(r.lines().find((l) => l.event === 'request').strict === strict, 'strict'); });
}
const sealed = (signature) => [{ type: 'reasoning.text', text: 'x', signature }];
for (const [what, back] of [['same', sealed('one')], ['changed', sealed('two')], ['absent', undefined]]) {
  test(`signed reasoning that comes back ${what} is called ${what}`, { reply: () => answer(null, { body: 'data: ' + JSON.stringify({ choices: [{ delta: { reasoning_details: sealed('one'), tool_calls: [{ index: 0, id: 'call_1' }] } }], usage: usage() }) + '\n\n' }) }, async (r) => {
    await r.ask(body()); await r.ask(body({ messages: [{ role: 'assistant', content: null, tool_calls: [{ id: 'call_1', type: 'function' }], reasoning_details: back }] }));
    is(String(r.lines().filter((l) => l.event === 'request')[1].signed_back) === what, 'signed_back'); });
}

(async () => {
  for (const [what, o, body] of cases) {
    let r, why = '';
    try { r = await start(o); await body(r); } catch (e) { why = e.message; }
    if (r) await r.end();
    // In every case: neither output holds the key, and no record has a field of money.
    if (!why && (r.out() + r.err()).includes(KEY)) why = 'the key is in an output';
    if (!why && /"[^"]*(cost|spent|price)[^"]*":/i.test(r.out())) why = 'a record has a field of money';
    console.log(why ? `FAIL ${what}: ${why}` : 'ok   ' + what); failed += !!why;
  }
  process.exit(failed ? 1 : 0);
})();
