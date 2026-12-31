// Test only: stands in for session.js and the program in it. It sends what a session of that name must have sent, with
// a planted text and an identifier, tries its own placeholder as a name in the query, and prints the reduced line.
'use strict';
const { NAME, MODEL, ANTHROPIC_BASE_URL: base, CLAUDE_CODE_OAUTH_TOKEN: placeholder } = process.env;
const UUID = '99999999-8888-4777-8666-555555555555';
const full = { sonnet: 'claude-sonnet-5-5', opus: 'claude-opus-5-5' }[MODEL] || MODEL;
const text = (t) => ({ type: 'text', text: `planted-text-9c1e ${UUID} ${t}` });
const image = { type: 'image', source: { type: 'base64', media_type: 'image/png', data: 'cGxhbnRlZA==' } };
const use = { type: 'tool_use', id: 'toolu_0123456789abcdef', name: 'Read', input: { planted_input_name: 1, model: 'planted' } };
const send = (path, body) => fetch(`${base}${path}?beta=true`, { method: 'POST', headers: { authorization: 'Bearer ' + placeholder, 'content-type': 'application/json', 'anthropic-beta': 'oauth-2025-04-20' }, body: JSON.stringify(body) }).then(async (r) => { await r.arrayBuffer(); return r.status; });
(async () => {
  if (process.env.FAKE_SLOW) await new Promise((ok) => setTimeout(ok, 1200000));
  const content = [text(`[recording ${NAME};]`)];
  if (NAME === 'picture') content.push(image, use, { type: 'tool_result', tool_use_id: use.id, content: [image] });
  await fetch(`${base}/api/hello?${placeholder}=1`, { method: 'HEAD' });
  const turns = NAME.startsWith('pair-') || NAME === 'two-tools' ? 2 : NAME === 'long' ? 44 : 1;
  const ask = (stream = true) => send('/v1/messages', { model: full, stream, max_tokens: 10, messages: [{ role: 'user', content }] });
  for (let i = 0; i < turns; i++) await ask();
  // The stand-in breaks or refuses what comes after a first good answer.
  // As the program does, it asks for an answer that is not streamed only when the read of a streamed one has failed.
  let cuts = 0; if (NAME === 'broken-stream') { while (cuts < 4 && await ask().then(() => false, () => true)) cuts++; if (cuts) await ask(false); }
  if (NAME.startsWith('refuse-')) await ask();
  if (NAME === 'compact' || NAME.startsWith('large-')) await send('/v1/messages/count_tokens', { model: full, messages: [{ role: 'user', content: 'planted' }] });
  console.log(JSON.stringify({ session: NAME, model: MODEL, finished: true, tool_calls: NAME === 'two-tools' ? { Read: 2 } : {}, compactions: { compact: 1, 'compact-twice': 2 }[NAME] || 0, submit_accepted: true, version: '2.1.284', result: 'success', is_error: false, turns, exit: 0, seconds: 1 }));
})();
