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
'use strict';
const http = require('http'), https = require('https'), readline = require('readline'), net = require('net'), os = require('os'), zlib = require('zlib');
const UPSTREAM = 'api.anthropic.com';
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
const arm = (ms) => { clearTimeout(timer); timer = setTimeout(() => { out({ event: 'end', why: 'silence', requests: n }); process.exit(0); }, ms); };
const rl = readline.createInterface({ input: process.stdin });
rl.on('line', (l) => {
  if (refusedLine) return;
  if (secret === null) {
    // Refused before anything is sent: too short, a space or a control character in it, or an API key (bills per token).
    const why = l.length < 20 ? 'too short' : /[^\x21-\x7e]/.test(l) ? 'holds a space or a control character' : /^sk-ant-(api|admin)/.test(l) ? 'an API key, which bills per token' : '';
    if (why) { refusedLine = true; process.stdout.write(JSON.stringify({ event: 'no credential', why }) + '\n', () => process.exit(3)); return; }
    secret = l; out({ event: 'ready' });
  }
  arm(SILENCE);
});
rl.on('close', () => { if (refusedLine) return; out({ event: 'end', why: 'pipe closed', requests: n }); process.exit(0); });
arm(FIRST);

const looksLikeId = (s) => /[0-9a-f]{8}-[0-9a-f]{4}|[0-9a-f]{16,}|^(org|acct|account|user|file|sess|session|msg|req|cntr|container)[_-](?=.*\d)/i.test(s);
const fieldName = (k) => (/^[A-Za-z_$][A-Za-z0-9_.$-]{0,63}$/.test(k) && !looksLikeId(k) && !/\d{6,}/.test(k) ? k : '{id}');
const typeValue = (v) => (typeof v !== 'string' ? '{not a string}' : /^[A-Za-z][A-Za-z0-9_.-]{0,63}$/.test(v) && !looksLikeId(v) ? v : '{odd value}');
const modelValue = (v) => (typeof v === 'string' && /^[A-Za-z0-9][A-Za-z0-9._:@/[\]-]{0,99}$/.test(v) && !looksLikeId(v) ? v : '{odd value}');
const betaValue = (v) => (/^[A-Za-z0-9._-]{1,80}$/.test(v) && !looksLikeId(v) ? v : '{odd value}');
const pathOf = (u) => u.split('?')[0].split('/').map((s) => (s === '' || (/^[A-Za-z0-9._-]{1,60}$/.test(s) && !looksLikeId(s) && !/\d{6,}/.test(s)) ? s : '{id}')).join('/');
const TEXT = new Set(['text', 'content', 'thinking', 'signature', 'data', 'description', 'title', 'context']);
const isFree = (place, type, k) => (k === 'input' && type.endsWith('tool_use')) || (/(^|\.)tools\[\](<[^>]*>)?$/.test(place) && (k === 'input_schema' || k === 'input_examples')) ||
  (k === 'schema' && /(^|\.)(output_config\.format|output_format)(<[^>]*>)?$/.test(place));
// describe returns what a JSON body looks like: sets of places, with no value but types, roles and model names.
function describe(body) {
  const s = { fields: new Set(), free: new Set(), types: new Set(), roles: new Set(), models: new Set() };
  const TYPED = /(^|\.)(tools|system|content)\[\]$|(^|\.)source$/; // these places are listed also when they have no type
  const walk = (v, place) => {
    if (Array.isArray(v)) { for (const e of v) (typeof e === 'string' ? leaf(e, place + '[]', '') : walk(e, place + '[]')); return; }
    if (v === null || typeof v !== 'object') return;
    const type = 'type' in v ? typeValue(v.type) : '';
    if (place && ('type' in v || TYPED.test(place))) s.types.add(place + ' = ' + (type || '(no type)'));
    const at = type ? `${place}<${type}>` : place;
    if (/(^|\.)messages\[\]$/.test(place) && 'role' in v) s.roles.add(['user', 'assistant', 'system'].includes(v.role) ? v.role : '{other}');
    for (const [k, w] of Object.entries(v)) {
      const p = (at ? at + '.' : '') + fieldName(k);
      s.fields.add(p);
      if (isFree(at, type, k)) { s.free.add(p); continue; }
      if (typeof w === 'string') { leaf(w, p, k); if (k === 'content' || k === 'system') s.types.add(p + ' = (a string)'); } else walk(w, p);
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
const refuse = (res, status, type, why) => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify({ type: 'error', error: { type, message: 'recorder: ' + why } })); };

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
    if (halted) return stop(401, 'authentication_error', 'the provider refused the credential before; nothing more is sent');
    if (ses.sent >= ses.max) return stop(ses.dropOauth ? 401 : 403, ses.dropOauth ? 'authentication_error' : 'permission_error', 'request limit of this session');
    ses.sent++; // before the body is read as JSON: a large one costs much memory
    const beta = String(req.headers['anthropic-beta'] || '').split(',').map((s) => s.trim()).filter(Boolean);
    rec.beta = beta.map(betaValue).sort();
    if (body.length) {
      try {
        const j = JSON.parse(body.toString('utf8'));
        rec.body = describe(j);
        const names = Array.isArray(j.tools) ? j.tools.map((t) => t && t.name) : [];
        rec.stream = 'stream' in j ? String(j.stream === true) : 'absent';
        rec.tools = names.length; rec.subagent_tool = names.some((t) => t === 'Agent' || t === 'Task');
      } catch { rec.body = 'not JSON'; }
    }
    rec.open_beside = [...sessions.values()].filter((o) => o !== ses && o.open > 0).map((o) => o.name).sort();
    const headers = { ...req.headers, host: UPSTREAM };
    for (const h of ['x-api-key', 'proxy-authorization', 'cookie', 'content-length', 'transfer-encoding', 'connection']) delete headers[h];
    if (ses.dropOauth) { const kept = beta.filter((b) => !b.startsWith('oauth-')); rec.oauth_value_removed = kept.length < beta.length; if (kept.length) headers['anthropic-beta'] = kept.join(','); else delete headers['anthropic-beta']; }
    headers['authorization'] = 'Bearer ' + secret;
    if (body.length) headers['content-length'] = String(body.length);
    let done = false;
    const finish = (more) => { if (done) return; done = true; ses.open--; out(Object.assign(rec, { sent_upstream: true }, more)); };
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
