// Test only: stands in for session.js and the program in it. It sends what a session of that name must have sent, with
// a planted text and an identifier, tries its own placeholder as a name in the query, and prints the reduced line.
'use strict';
const { NAME, MODEL, ANTHROPIC_BASE_URL: base, CLAUDE_CODE_OAUTH_TOKEN: placeholder } = process.env;
const UUID = '99999999-8888-4777-8666-555555555555';
const full = { sonnet: 'claude-sonnet-5-5', opus: 'claude-opus-5-5' }[MODEL] || MODEL;
const text = (t) => ({ type: 'text', text: `planted-text-9c1e ${UUID} ${t}` });
const image = { type: 'image', source: { type: 'base64', media_type: 'image/png', data: 'cGxhbnRlZA==' } };
const use = { type: 'tool_use', id: 'toolu_0123456789abcdef', name: 'Read', input: { planted_input_name: 1, model: 'planted' } };
const send = (path, body) => fetch(`${base}${path}?beta=true`, { method: 'POST', headers: { authorization: 'Bearer ' + placeholder, 'content-type': 'application/json', 'anthropic-beta': 'oauth-2025-04-20' }, body: JSON.stringify(body) }).then((r) => r.arrayBuffer());
(async () => {
  if (process.env.FAKE_SLOW) await new Promise((ok) => setTimeout(ok, 90000));
  const content = [text(`[recording ${NAME};]`)];
  if (NAME === 'picture') content.push(image, use, { type: 'tool_result', tool_use_id: use.id, content: [image] });
  await fetch(`${base}/api/hello?${placeholder}=1`, { method: 'HEAD' });
  const turns = NAME.startsWith('pair-') ? 2 : 1;
  for (let i = 0; i < turns; i++) await send('/v1/messages', { model: full, stream: true, max_tokens: 10, messages: [{ role: 'user', content }] });
  if (NAME === 'compact') await send('/v1/messages/count_tokens', { model: full, messages: [{ role: 'user', content: 'planted' }] });
  console.log(JSON.stringify({ session: NAME, model: MODEL, finished: true, tool_calls: {}, compactions: NAME === 'compact' ? 1 : 0, submit_accepted: true, version: '2.1.284', result: 'success', is_error: false, turns, exit: 0, seconds: 1 }));
})();
