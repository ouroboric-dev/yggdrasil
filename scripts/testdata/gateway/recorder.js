// The gateway of ygg-gateway-record.sh (change credential-gateway-claude-code, R17). It passes every path for a request that
// carries the placeholder of one of this recording's sessions, and records what passed. Standard library only.
// The first line of standard input is the credential; later lines are beats. It ends when standard input closes or is
// silent for SILENCE seconds.
//
// It writes: methods, paths, names of query keys and of request headers, a query value that is true or false, whether the answer is to be streamed, the values of anthropic-beta, statuses, the TYPE of a
// provider's error, and from each JSON body the names of fields, the values of `type`, roles, and model names. It never
// writes a body, a text, another value, a usage figure or the credential; every record is scrubbed of the credential,
// and a name or a path segment that looks like an identifier is written as {id}. A request that the script crafted, to test
// the recorder or a protection, says so in the header x-ygg-record, and its record has "crafted": true.
//
// FREE DATA, which it does not look into, is decided by PLACE, never by a name alone:
//   - `input` of a block whose type ends in tool_use;   - `input_schema` and `input_examples` of an entry of tools[];
//   - `schema` inside an output format (output_config.format.schema, output_format.schema).
// Everything else is walked at every depth. A string is never written, save the value of `type`, a known role, and a
// model name (a key that contains "model", or any string outside text that starts as a model's name does).
//
// PROTOCOL=openai (change model-endpoints, R16): OpenCode and pi at UPSTREAM, one JSON object with host and prefix. A place
// is written in the same way, and the free data are `parameters` of a function and `arguments` of a call. Also written:
// every object with no type, a null, a list of strings, the words of an effort, whether a picture came as data: or as an
// address, whether the three strict settings are there, and whether signed reasoning of an earlier answer came back.
// No answer reaches a session with the credential in it: it is cut there, and the record says so.
// With LIMIT_USD it is the provider's own money. A request goes on only when what was spent, what the open requests may
// cost at most and what this one may cost at most stay within the limit together: its bytes / 2 as input tokens (a text has
// 3 to 4 bytes for a token) and 3000 for each picture, at the dearest price among the model's providers, and its whole
// max_tokens as output. An answer with no cost counts as the most that it may cost, and so does an error after which the
// provider may have worked. Prices and costs go to standard error,
// so that no record holds one.
'use strict';
const http = require('http'), https = require('https'), readline = require('readline'), net = require('net'), os = require('os'), zlib = require('zlib');
const OPENAI = process.env.PROTOCOL === 'openai';
const { host: UPSTREAM, prefix: PREFIX } = OPENAI ? JSON.parse(process.env.UPSTREAM) : { host: 'api.anthropic.com' };
const LIMIT = Number(process.env.LIMIT_USD || 0), MODELS = JSON.parse(process.env.MODELS || '{}'); // by session: its model
const SILENCE = Number(process.env.SILENCE || 10) * 1000;
const FIRST = Number(process.env.FIRST || 120) * 1000; // the command that gives the credential may ask a person
const MAX_BODY = 32 << 20;
const sessions = new Map(); // placeholder -> {name, max, dropOauth, sent, open}
for (const s of (process.env.SESSIONS || '').split(',').filter(Boolean)) {
  const [name, placeholder, max, drop] = s.split(':');
  if (!/^placeholder-[0-9a-f]{16,}$/.test(placeholder || '') || !(Number(max) > 0)) die('SESSIONS has an entry with no random placeholder or no limit');
  sessions.set(placeholder, { name, max: Number(max), dropOauth: drop === 'drop-oauth', sent: 0, open: 0 });
}
if (!sessions.size) die('SESSIONS is required');
let refusedLine = false, secret = null, timer = null, n = 0, halted = false;
const scrub = (s) => (secret ? s.split(secret).join('[credential]') : s);
const out = (o) => process.stdout.write(scrub(JSON.stringify(o)) + '\n');
function die(m) { process.stderr.write('recorder: ' + m + '\n'); process.exit(2); }
const arm = (ms) => { clearTimeout(timer); timer = setTimeout(() => end('silence'), ms); };
// What is still open when it ends may be charged, so it counts as the most.
function end(why) { if (LIMIT > 0) tell(`spent ${(spent + reserved).toFixed(6)}`); out({ event: 'end', why, requests: n }); process.exit(0); }
// A Ctrl-C reaches it too. The script closes its input then, and that ends it, with the sum.
if (LIMIT > 0) for (const s of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.on(s, () => {});
const rl = readline.createInterface({ input: process.stdin });
rl.on('line', (l) => {
  if (refusedLine) return;
  if (secret === null) {
    // Refused before anything is sent: too short, a space or a control character in it, or an API key (bills per token).
    const why = l.length < 20 ? 'too short' : /[^\x21-\x7e]/.test(l) ? 'holds a space or a control character' : OPENAI ? (/^sk-ant-/.test(l) ? 'a credential of another provider' : '') : /^sk-ant-(api|admin)/.test(l) ? 'an API key, which bills per token' : '';
    if (why) { refusedLine = true; process.stdout.write(JSON.stringify({ event: 'no credential', why }) + '\n', () => process.exit(3)); return; }
    secret = l;
    if (LIMIT > 0) readModels().then(() => out({ event: 'ready' })); else out({ event: 'ready' });
  }
  arm(SILENCE);
});
rl.on('close', () => { if (!refusedLine) end('pipe closed'); });
arm(FIRST);

const looksLikeId = (s) => /[0-9a-f]{8}-[0-9a-f]{4}|[0-9a-f]{16,}|^(org|acct|account|user|file|sess|session|msg|req|cntr|container)[_-](?=.*\d)/i.test(s);
const fieldName = (k) => (/^[A-Za-z_$][A-Za-z0-9_.$-]{0,63}$/.test(k) && !looksLikeId(k) && !/\d{6,}/.test(k) ? k : '{id}');
const typeValue = (v) => (typeof v !== 'string' ? '{not a string}' : /^[A-Za-z][A-Za-z0-9_.-]{0,63}$/.test(v) && !looksLikeId(v) ? v : '{odd value}');
const modelValue = (v) => (typeof v === 'string' && /^[A-Za-z0-9][A-Za-z0-9._:@/[\]-]{0,99}$/.test(v) && !looksLikeId(v) ? v : '{odd value}');
const betaValue = (v) => (/^[A-Za-z0-9._-]{1,80}$/.test(v) && !looksLikeId(v) ? v : '{odd value}');
const pathOf = (u) => u.split('?')[0].split('/').map((s) => (s === '' || (/^[A-Za-z0-9._-]{1,60}$/.test(s) && !looksLikeId(s) && !/\d{6,}/.test(s)) ? s : '{id}')).join('/');
const TEXT = new Set(['text', 'content', 'thinking', 'signature', 'data', 'description', 'title', 'context']);
const isFree = (place, type, k) => (k === 'input' && type.endsWith('tool_use')) || (/(^|\.)tools\[\](<[^>]*>)?$/.test(place) && (k === 'input_schema' || k === 'input_examples')) ||
  (k === 'schema' && /(^|\.)(output_config\.format|output_format)(<[^>]*>)?$/.test(place)) ||
  (OPENAI && ((k === 'parameters' && place === 'tools[]<function>.function') || (k === 'arguments' && place === 'messages[].tool_calls[]<function>.function')));
const ROLES = ['user', 'assistant', 'system', ...(OPENAI ? ['tool', 'developer'] : [])];
if (OPENAI) for (const k of ['reasoning', 'reasoning_content', 'summary', 'url']) TEXT.add(k);
// describe returns what a JSON body looks like: sets of places, with no value but types, roles and model names.
function describe(body) {
  const s = { fields: new Set(), free: new Set(), types: new Set(), roles: new Set(), models: new Set(), ...(OPENAI ? { efforts: new Set(), links: new Set() } : {}) };
  const TYPED = /(^|\.)(tools|system|content)\[\]$|(^|\.)source$/; // these places are listed also when they have no type
  const walk = (v, place) => {
    if (Array.isArray(v)) { for (const e of v) (typeof e === 'string' ? (leaf(e, place + '[]', ''), OPENAI && s.types.add(place + '[] = (a string)')) : walk(e, place + '[]')); return; }
    if (OPENAI && v === null) s.types.add(place + ' = (null)');
    if (v === null || typeof v !== 'object') return;
    const type = 'type' in v ? typeValue(v.type) : '';
    if (place && (OPENAI || 'type' in v || TYPED.test(place))) s.types.add(place + ' = ' + (type || '(no type)'));
    const at = type ? `${place}<${type}>` : place;
    if (/(^|\.)messages\[\]$/.test(place) && 'role' in v) s.roles.add(ROLES.includes(v.role) ? v.role : '{other}');
    for (const [k, w] of Object.entries(v)) {
      const p = (at ? at + '.' : '') + fieldName(k);
      s.fields.add(p);
      if (isFree(at, type, k)) { s.free.add(p); continue; }
      if (OPENAI) noted(s, p, k, w);
      if (typeof w === 'string') { leaf(w, p, k); if (k === 'content' || k === 'system' || (OPENAI && k === 'tool_choice')) s.types.add(p + ' = (a string)'); } else walk(w, p);
      if (/model/i.test(k) && Array.isArray(w)) for (const e of w) if (typeof e === 'string') s.models.add(p + '[] = ' + modelValue(e));
    }
  };
  const leaf = (w, p, k) => { if (/model/i.test(k) || (!TEXT.has(k) && /^(claude|opus|sonnet|haiku|fable)([-.[][A-Za-z0-9._[\]-]*)?$/i.test(w))) s.models.add(p + ' = ' + modelValue(w)); };
  walk(body, '');
  return Object.fromEntries(Object.entries(s).map(([k, v]) => [k, [...v].sort()]));
}
function decode(buf, enc) {
  try {
    if (enc === 'gzip') return zlib.gunzipSync(buf).toString();
    if (enc === 'br') return zlib.brotliDecompressSync(buf).toString();
    if (enc === 'zstd') return zlib.zstdDecompressSync(buf).toString();
    if (enc === 'deflate') return zlib.inflateSync(buf).toString();
    return buf.toString();
  } catch { return null; }
}
// No single request ends the gateway. The record names the kind of the fault, and never its words.
function fault(e) { out({ event: 'fault', code: /^[A-Z_0-9]{1,40}$/.test((e && e.code) || '') ? e.code : 'error' }); }
const refuse = (res, status, type, why) => {
  const message = 'recorder: ' + why;
  res.writeHead(status, { 'content-type': 'application/json' });
  res.end(JSON.stringify(OPENAI ? { error: { message, type, param: null, code: null } } : { type: 'error', error: { type, message } }));
};

// --- the protocol of openai alone ---
const WORDS = ['off', 'none', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max'];
// noted adds what a record of openai also says of one field: a fixed word, never a value of the session.
function noted(s, p, k, w) {
  if (/^(effort|reasoning_?effort)$/i.test(k)) s.efforts.add(p + ' = ' + (WORDS.includes(w) ? w : '{odd value}'));
  if (/(url|uri)$/i.test(k) && typeof w === 'string') s.links.add(p + (w.startsWith('data:') ? ' = data' : ' = an address'));
}
const isStrict = (p) => !!p && p.data_collection === 'deny' && p.zdr === true && p.allow_fallbacks === false;
// What the answers of a session held of signed or encrypted reasoning, as a hash, by the id of their first call.
const signed = new Map();
const sealed = (details) => {
  const all = (Array.isArray(details) ? details : []).map((d) => (d && (d.signature || d.data)) || '').join('');
  return all && require('crypto').createHash('sha256').update(all).digest('hex');
};
const signedBack = (name, j) => (Array.isArray(j.messages) ? j.messages : []).flatMap((m) => {
  const id = m && Array.isArray(m.tool_calls) && m.tool_calls[0] && m.tool_calls[0].id, was = signed.get(name + ' ' + id), now = was && sealed(m.reasoning_details);
  return was ? [!now ? 'absent' : now === was ? 'same' : 'changed'] : [];
});
// The money. Prices are in dollars for one token, picture or request.
const prices = {}; let spent = 0, reserved = 0;
const tell = (l) => process.stderr.write(scrub(l) + '\n');
const call = (method, path, headers, then) => https.request({ host: UPSTREAM, port: 443, method, path, headers: { ...headers, host: UPSTREAM, authorization: 'Bearer ' + secret } }, then);
// list asks for one of the provider's lists, which costs nothing.
const list = (path) => new Promise((ok) => {
  const r = call('GET', PREFIX + path, { accept: 'application/json' }, (a) => {
    const all = []; a.on('data', (c) => all.push(c)); a.on('error', () => ok({ status: 0 })); a.on('end', () => {
      let o; try { o = JSON.parse(Buffer.concat(all)); } catch { /* it says nothing then */ }
      ok({ status: a.statusCode, data: a.statusCode === 200 && o ? o.data : undefined, more: !!(o && o.links && o.links.next) });
    });
  });
  r.setTimeout(20000, () => r.destroy()); r.on('error', () => ok({ status: 0 })); r.end();
});
// readModels says of each model whether this key may use it (/models/user follows the privacy settings of its account),
// whether a provider that keeps no data serves it, and its dearest price. A list that could not be read says nothing of a
// model: the first answer of a session does then.
async function readModels() {
  const mine = await list('/models/user?limit=1000');
  if (mine.status === 401) return halt('halted', 'the provider answered 401 to the list of the models of this key');
  const none = await list('/endpoints/zdr'), whole = Array.isArray(mine.data) && !mine.more;
  if (!whole) tell(`note the list of the models that this key may use could not be read (${mine.status}): the first answer of a session shows it`);
  if (!Array.isArray(none.data)) tell(`note the list of the providers that keep no data could not be read (${none.status}): the first answer of a session shows it`);
  for (const model of new Set(Object.values(MODELS))) {
    const own = (Array.isArray(mine.data) ? mine.data : []).find((m) => m && (m.id === model || m.canonical_slug === model));
    // The second list has the long name of a model, which only the first one says.
    const kept = Array.isArray(none.data) && none.data.some((e) => e && (e.model_id === model || (own && e.model_id === own.canonical_slug)));
    const ends = (await list(`/models/${model}/endpoints`)).data;
    try {
      const top = (...ks) => Math.max(0, ...ends.endpoints.flatMap((x) => [x.pricing, ...(x.pricing.overrides || [])].flatMap((q) => ks.map((k) => Number(q[k] || 0)))));
      const q = { in: top('prompt', 'input_cache_write', 'input_cache_write_1h'), out: top('completion', 'internal_reasoning'), request: top('request'), image: top('image') };
      if (q.in > 0 && q.out > 0 && Object.values(q).every(Number.isFinite)) { prices[model] = q; tell(`price ${model} ${+(q.in * 1e6).toFixed(4)} ${+(q.out * 1e6).toFixed(4)}`); }
    } catch { /* a model with no price is not used */ }
    out({ event: 'model', model, reachable: !own && whole ? 'no' : !prices[model] ? 'no price' : own ? 'yes' : 'not read', no_retention: kept ? 'yes' : own && Array.isArray(none.data) ? 'no' : 'not read' });
  }
}
// reserve gives why a request may not go on, or the most that it may cost.
function reserve(name, j, size) {
  const p = prices[MODELS[name]], most = j.max_tokens ?? j.max_completion_tokens;
  if (!p) return { why: 'a model with no price' };
  if (j.model !== MODELS[name]) return { why: "another model than the session's" };
  if (!(Number.isInteger(most) && most > 0) || ('n' in j && j.n !== 1)) return { why: 'no max_tokens, or more than one answer, so its cost has no bound' };
  let pictures = 0, bytes = 0;
  JSON.stringify(j, (k, v) => { if (k === 'url' && typeof v === 'string' && v.startsWith('data:')) { pictures++; bytes += v.length; } return v; });
  const tokens = Math.ceil((size - bytes) / 2) + 3000 * pictures, worst = tokens * p.in + most * p.out + p.request + pictures * p.image;
  if (!(spent + reserved + worst <= LIMIT)) { halt('limit', 'the limit in dollars'); return { why: 'the limit in dollars' }; }
  reserved += worst;
  return { worst, tokens, most };
}
function halt(event, why) { if (!halted) { halted = true; out({ event, why }); } }
// These say that the provider did not start on the request. After any other status it may have worked, so it may charge.
const NOT_STARTED = [400, 401, 402, 403, 404, 413, 429];
// These to the first request of a session say that nothing serves its model to this key, whatever the lists said.
const UNSERVED = [403, 404, 503];
// settle counts what an answer cost. With a key of the operator's own at the provider, cost is the fee alone.
function settle(held, status, usage) {
  const u = usage || {}, more = u.is_byok ? (u.cost_details || {}).upstream_inference_cost : 0;
  const known = typeof u.cost === 'number' && u.cost >= 0 && typeof more === 'number' && more >= 0;
  reserved -= held.worst; spent += known ? u.cost + more : NOT_STARTED.includes(status) ? 0 : held.worst;
  tell(`spent ${spent.toFixed(6)}`);
  if (u.prompt_tokens > held.tokens || u.completion_tokens > held.most) halt('limit', 'an answer used more tokens than its request allowed');
}
// relay sends one request on and its answer back, and reads the answer as it passes.
function relay(req, res, ses, rec, body, j, finish) {
  const held = LIMIT > 0 ? reserve(ses.name, j, body.length) : null;
  if (held && held.why) { Object.assign(rec, { event: 'refused', why: held.why }); finish({ status: 402, sent_upstream: false }); return refuse(res, 402, 'insufficient_quota', held.why); }
  const headers = { ...req.headers, 'content-length': String(body.length) };
  for (const h of ['x-api-key', 'proxy-authorization', 'cookie', 'transfer-encoding', 'connection', 'accept-encoding']) delete headers[h]; // no compressed answer
  let settled = !held, usage = null, status = 0;
  const money = () => { if (!settled) { settled = true; settle(held, status, usage); } };
  const up = call(req.method, req.url, headers, (ur) => {
    status = ur.statusCode;
    const unserved = LIMIT > 0 && !ses.answered && UNSERVED.includes(status);
    ses.answered = true; if (unserved) ses.unserved = true;
    let reasoned = false; const details = []; let tail = Buffer.alloc(0), rest = '', id = '', error = '';
    let planted = Object.values(ur.headers).flat().some((v) => String(v).includes(secret));
    const take = (l) => {
      let o; try { o = JSON.parse(l); } catch { return; }
      if (o.usage) usage = o.usage;
      if (o.error) error = o.error.type || o.error.code || 'unknown';
      for (const c of o.choices || []) {
        const d = c.delta || c.message || {};
        if (Array.isArray(d.reasoning_details)) details.push(...d.reasoning_details);
        if (d.reasoning || d.reasoning_content || details.length) reasoned = true;
        for (const t of d.tool_calls || []) if (t.id && !id) id = t.id;
      }
    };
    const kept = Object.fromEntries(['content-type', 'retry-after'].filter((h) => ur.headers[h] && !String(ur.headers[h]).includes(secret)).map((h) => [h, ur.headers[h]]));
    res.writeHead(status, kept);
    let over = false;
    const end = (cut) => {
      if (over) return; over = true;
      if (rest.trim()) take(rest.trim().replace(/^data: /, ''));
      money();
      if (id && sealed(details)) signed.set(ses.name + ' ' + id, sealed(details));
      const more = { status };
      if (cut) more.cut = true;
      if (planted) more.credential_in_answer = true;
      if (status >= 400 || error) more.error_type = typeValue(String(error || 'unknown'));
      if (sealed(details)) more.signed = true;
      if (reasoned) more.reasoning = true;
      if (unserved) more.unserved = true;
      if (status === 401) halt('halted', 'the provider answered 401 to session ' + ses.name);
      if (status === 402) halt('limit', 'the provider answered 402');
      finish(more); if (cut) res.destroy(); else res.end(tail);
    };
    ur.on('data', (c) => {
      const all = Buffer.concat([tail, c]);
      if (all.includes(secret)) { planted = true; end(true); return void ur.destroy(); } // no byte of it went on: see below
      rest += c.toString('latin1'); // only names and ASCII values are read from it
      const ls = rest.split('\n'); rest = ls.pop(); for (const l of ls) if (l.startsWith('data: {')) take(l.slice(6));
      const go = Math.max(0, all.length - secret.length + 1); // the rest may be the start of the credential
      res.write(all.subarray(0, go)); tail = all.subarray(go);
    });
    ur.on('end', () => end(false)); ur.on('error', () => end(true)); ur.on('close', () => end(true));
  });
  up.on('error', () => { money(); if (res.headersSent) return; finish({ status: 502, upstream_error: 'error' }); refuse(res, 502, 'api_error', 'upstream failed'); });
  res.on('close', () => { up.destroy(); money(); finish({ status, cut: true, why: 'the session closed the request' }); });
  up.end(body);
}

http.createServer((req, res) => {
  const chunks = []; let size = 0, tooBig = false;
  req.on('data', (c) => { size += c.length; if (size > MAX_BODY) tooBig = true; else chunks.push(c); });
  req.on('error', () => {});
  req.on('end', () => {
    try { answer(); } catch (e) { fault(e); if (!res.headersSent) refuse(res, 500, 'api_error', 'a fault of the recorder'); else res.end(); }
  });
  function answer() {
    const body = Buffer.concat(chunks);
    const token = (req.headers['authorization'] || '').replace(/^Bearer /, '') || req.headers['x-api-key'] || '';
    const ses = sessions.get(token);
    const query = new URLSearchParams(req.url.split('?').slice(1).join('?'));
    const rec = { event: 'request', n: ++n, session: ses ? ses.name : null, method: req.method, path: pathOf(req.url),
      query: [...new Set(query.keys())].map(fieldName),
      query_values: Object.fromEntries([...new Set(query.keys())].filter((k) => /^(true|false)$/.test(query.getAll(k).join())).map((k) => [fieldName(k), query.get(k)])),
      auth: req.headers['authorization'] ? 'authorization' : req.headers['x-api-key'] ? 'x-api-key' : 'none',
      headers: Object.keys(req.headers).map((h) => (looksLikeId(h) ? '{id}' : h)).sort() };
    if (req.headers['x-ygg-record'] === 'crafted') rec.crafted = true;
    const stop = (status, type, why) => { Object.assign(rec, { event: 'refused', status, why, sent_upstream: false }); out(rec); refuse(res, status, type, why); };
    // Only a request with the placeholder of a session of this run gets the credential. Anything else goes nowhere.
    if (!ses) return stop(401, 'authentication_error', token ? 'unknown placeholder' : 'no placeholder');
    if (tooBig) return stop(413, 'request_too_large', 'body over the limit');
    if (secret === null) return stop(503, 'api_error', 'no credential yet');
    if (halted && OPENAI) return stop(402, 'insufficient_quota', 'the recording was halted before; nothing more is sent');
    if (halted) return stop(401, 'authentication_error', 'the provider refused the credential before; nothing more is sent');
    if (ses.unserved) return stop(403, 'permission_error', 'its model is not served to this key; nothing more is sent');
    if (ses.sent >= ses.max) return stop(ses.dropOauth ? 401 : 403, ses.dropOauth ? 'authentication_error' : 'permission_error', 'request limit of this session');
    ses.sent++; // before the body is read as JSON: a large one costs much memory
    const beta = String(req.headers['anthropic-beta'] || '').split(',').map((s) => s.trim()).filter(Boolean);
    rec.beta = beta.map(betaValue).sort();
    let j = null;
    if (body.length) {
      try {
        j = JSON.parse(body.toString('utf8'));
        rec.body = describe(j);
        const names = Array.isArray(j.tools) ? j.tools.map((t) => t && t.name) : [];
        rec.stream = 'stream' in j ? String(j.stream === true) : 'absent';
        rec.tools = names.length; rec.subagent_tool = names.some((t) => t === 'Agent' || t === 'Task');
        if (OPENAI) Object.assign(rec, { strict: isStrict(j.provider), signed_back: signedBack(ses.name, j) });
      } catch { rec.body = 'not JSON'; }
    }
    rec.open_beside = [...sessions.values()].filter((o) => o !== ses && o.open > 0).map((o) => o.name).sort();
    let done = false;
    const finish = (more) => { if (done) return; done = true; ses.open--; out(Object.assign(rec, { sent_upstream: true }, more)); };
    if (OPENAI) { ses.open++; return relay(req, res, ses, rec, body, j || {}, finish); }
    const headers = { ...req.headers, host: UPSTREAM };
    for (const h of ['x-api-key', 'proxy-authorization', 'cookie', 'content-length', 'transfer-encoding', 'connection']) delete headers[h];
    if (ses.dropOauth) { const kept = beta.filter((b) => !b.startsWith('oauth-')); rec.oauth_value_removed = kept.length < beta.length; if (kept.length) headers['anthropic-beta'] = kept.join(','); else delete headers['anthropic-beta']; }
    headers['authorization'] = 'Bearer ' + secret;
    if (body.length) headers['content-length'] = String(body.length);
    const up = https.request({ host: UPSTREAM, port: 443, method: req.method, path: req.url, headers }, (ur) => {
      const status = ur.statusCode, kept = []; let keptSize = 0;
      res.writeHead(status, ur.headers);
      ur.on('data', (c) => { res.write(c); if (keptSize < (8 << 20)) { kept.push(c); keptSize += c.length; } });
      const end = (cut) => {
        const text = decode(Buffer.concat(kept), ur.headers['content-encoding']);
        const more = { status };
        if (cut) more.cut = true;
        if (status >= 400) more.error_type = typeValue(((text || '').match(/"type"\s*:\s*"([a-z_]+_error|request_too_large)"/) || [])[1] || 'unknown');
        else if (text !== null && !cut) more.cache_was_read = /"cache_read_input_tokens"\s*:\s*[1-9]/.test(text); // yes or no, never the figure
        // A refused credential would be refused for every request: the first one ends the recording.
        if (status === 401 && !ses.dropOauth && !halted) { halted = true; out({ event: 'halted', why: 'the provider answered 401 to session ' + ses.name }); }
        finish(more); if (cut) res.destroy(); else res.end(); // a broken answer stays broken for the session
      };
      ur.on('end', () => end(false)); ur.on('error', () => end(true));
    });
    up.on('error', (e) => { const code = /^[A-Z_0-9]{1,40}$/.test(e.code || '') ? e.code : 'error'; if (done) return;
      if (res.headersSent) { finish({ status: res.statusCode, cut: true, upstream_error: code }); return res.destroy(); } // as above: the session has this status and a part of the answer
      finish({ status: 502, upstream_error: code }); refuse(res, 502, 'api_error', 'upstream failed'); });
    res.on('close', () => { if (!done) { up.destroy(); finish({ status: rec.status || 0, cut: true, why: 'the session closed the request' }); } });
    ses.open++; // only once the request is made: a fault before it must not count as open
    up.end(body);
  }
}).listen(8080, bindAddress(), () => { process.on('uncaughtException', fault); out({ event: 'listening', upstream: UPSTREAM }); });
// Listen only on this container's address in the internal network (BIND_SUBNET), never on the one with a way out.
function bindAddress() {
  const [base, bits] = (process.env.BIND_SUBNET || '').split('/');
  if (!base || !bits) die('BIND_SUBNET is required');
  const list = new net.BlockList(); list.addSubnet(base, Number(bits), 'ipv4');
  for (const a of Object.values(os.networkInterfaces()).flat()) if (a.family === 'IPv4' && list.check(a.address, 'ipv4')) return a.address;
  return die('no address in the internal network');
}
