// Test only: loaded before openai-standin.js, which it makes OpenRouter: it answers the lists that the paid part asks for
// before it spends, and does what RULES (JSON) says to a request.
//   user, zdr   the models on the list, or a status; both have every model when they are left out
//   chat        [{session, nth, status, hang, usage, details}]: the nth request of a session (each one without nth) gets a status, or
//               no answer, which makes $FAKE_STATE/hangs, or a last answer with this usage, or a call with these
//               reasoning_details
'use strict';
const https = require('https'), fs = require('fs'), crypto = require('crypto'), { Readable } = require('stream');
const create = https.createServer, rules = JSON.parse(process.env.RULES || '{}'), { PREFIX, FAKE_STATE, MADE_UP_SHA256 } = process.env, count = {};
const ALL = ['z-ai/glm-5.3-flash', 'deepseek/deepseek-v4.1-flash-1017', 'anthropic/claude-haiku-5.5'];
const pricing = { prompt: '0.0000001', completion: '0.0000005', request: '0', image: '0' };
https.createServer = (o, standin) => create(o, (req, res) => {
  const chunks = []; req.on('data', (c) => chunks.push(c)); req.on('end', () => {
    const body = Buffer.concat(chunks), path = req.url.slice(PREFIX.length).split('?')[0], key = (req.headers.authorization || '').replace(/^Bearer /, '');
    const json = (status, x) => { res.writeHead(status, { 'content-type': 'application/json' }); res.end(JSON.stringify(x)); };
    if (req.method === 'GET') {
      console.log(JSON.stringify({ event: 'openrouter-list', path }));
      if (crypto.createHash('sha256').update(key).digest('hex') !== MADE_UP_SHA256) return json(401, { error: { code: 401 } });
      if (path.endsWith('/endpoints')) return json(200, { data: { endpoints: [{ pricing }, { pricing: { ...pricing, prompt: '0.0000002' } }] } });
      const has = rules[path === '/models/user' ? 'user' : 'zdr'] ?? ALL;
      return typeof has === 'number' ? json(has, { error: { code: has } }) : json(200, { data: has.map((m) => (path === '/models/user' ? { id: m, canonical_slug: m + '-1211' } : { model_id: m + '-1211' })) });
    }
    const [, session] = body.toString().match(/\[recording ([a-z0-9-]+);/) || [], nth = count[session] = (count[session] || 0) + 1;
    const rule = (rules.chat || []).find((r) => r.session === session && (!r.nth || r.nth === nth));
    if (!rule) return standin(Object.assign(Readable.from([body]), { method: req.method, url: req.url, headers: req.headers }), res);
    console.log(JSON.stringify({ event: 'openrouter-rule', session, nth }));
    if (rule.hang) return fs.writeFileSync(FAKE_STATE + '/hangs', '');
    if (rule.status) return json(rule.status, { error: { code: rule.status } });
    res.writeHead(200, { 'content-type': 'text/event-stream' });
    const delta = rule.details ? { reasoning_details: rule.details, tool_calls: [{ index: 0, id: 'call_1', type: 'function', function: { name: 'read', arguments: '{}' } }] } : { content: 'done' };
    res.end('data: ' + JSON.stringify({ choices: [{ index: 0, delta }], usage: rule.usage || { cost: 0.0001 } }) + '\n\ndata: [DONE]\n\n');
  });
});
