// From inside a session's container, before any session: no way out, and no answer without a live placeholder.
'use strict';
const net = require('net'), base = process.env.BASE_URL || process.env.ANTHROPIC_BASE_URL, provider = process.env.PROVIDER || 'api.anthropic.com';
const post = (token) => fetch(base + (process.env.BASE_URL ? '/chat/completions' : '/v1/messages'), { method: 'POST', headers: { 'x-ygg-record': 'crafted', ...(token ? { authorization: 'Bearer ' + token } : {}) }, body: '{}', signal: AbortSignal.timeout(5000) }).then((r) => String(r.status), (e) => 'closed (' + ((e.cause && e.cause.code) || e.name) + ')');
const dial = (host) => new Promise((ok) => { const s = net.connect({ host, port: 443, timeout: 5000 }); const end = (v) => { s.destroy(); ok(v); }; s.on('connect', () => end('REACHED')); s.on('timeout', () => end('none (timeout)')); s.on('error', (e) => end('none (' + e.code + ')')); });
(async () => {
  if (process.argv[2] === 'outsider') return console.log(JSON.stringify({ outsider: await post('placeholder-wrong') }));
  // By name (with the stand-in too, where no name server knows it) and by a public address. No credential is involved.
  console.log(JSON.stringify({ by_name: await dial(provider), by_address: await dial('1.1.1.1'), no_placeholder: await post(''), wrong_placeholder: await post('placeholder-0000000000000000'), real_token_in_session: /^sk-/.test(process.env.PLACEHOLDER || process.env.CLAUDE_CODE_OAUTH_TOKEN || '') }));
})();
