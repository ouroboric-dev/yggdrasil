// Test only: stands in for openai-session.js and the program in it. It sends what OpenCode or pi must have sent in a
// session of that name, as the real recordings of 2026-12-31 show it, and does what the answers say.
'use strict';
const { NAME, PROGRAM, MODEL, BASE_URL: base, PLACEHOLDER: placeholder } = process.env;
const { stdin, env } = JSON.parse(process.env.COMMAND), asked = JSON.parse(env.ASKED), pi = PROGRAM === 'pi', router = asked.kind === 'openrouter';
const claude = MODEL.startsWith('anthropic/'), mark = claude ? { cache_control: { type: 'ephemeral' } } : {};
const tool = (name, properties) => ({ type: 'function', function: { name, description: 'planted-text-9c1e', parameters: { type: 'object', properties } } });
const word = asked.effort === 'off' ? 'none' : asked.effort, picture = { type: 'image_url', image_url: { url: 'data:image/png;base64,cGxhbnRlZA==' } };
const body = { model: MODEL, stream: true, max_tokens: asked.output, tools: ['read', 'bash', 'grep', 'glob', 'edit', 'write', 'ygg_check', 'ygg_submit'].map((n) => tool(n, { path: {}, command: {}, output: {} })),
  ...(word && router ? { reasoning: { effort: word } } : word ? { reasoning_effort: word } : {}), ...(router && asked.privacy === 'strict' ? { provider: { data_collection: 'deny', zdr: true, allow_fallbacks: false } } : {}),
  ...(router && !pi ? { usage: { include: true }, ...(MODEL.includes('gemini') ? { top_k: 64 } : {}), ...(MODEL.includes('gpt-5') && word ? { reasoningEffort: word } : {}) } : {}),
  messages: [{ role: 'system', content: 'planted-text-9c1e' }, { role: 'user', content: [{ type: 'text', text: stdin, ...mark }, ...((asked.images || []).length ? [picture] : [])] }] };
const r = { session: NAME, program: PROGRAM, model: MODEL, finished: true, turns: 0, tool_calls: {}, tools_failed: { read: 1 }, errors: 0, compactions: NAME.startsWith('compact') ? 1 : 0, submit_accepted: true, version: pi ? '1.10.0' : '1.18.32', exit: 0, seconds: 1 };
async function ask() { // one answer, put together from its stream
  const a = await fetch(base + '/chat/completions', { method: 'POST', headers: { authorization: 'Bearer ' + placeholder, 'content-type': 'application/json' }, body: JSON.stringify(body) });
  const text = await a.text(); if (a.status !== 200) return a.status;
  if (/made-up-[0-9a-f]{8}/.test(text)) throw new Error('the credential reached the session');
  const m = { role: 'assistant', content: pi ? null : '', calls: [], reasoning_details: [] };
  for (const l of text.split('\n')) if (l.startsWith('data: {')) for (const { delta: d } of JSON.parse(l.slice(6)).choices) {
    for (const k of ['reasoning', 'reasoning_content']) if (d[k]) m[k] = (m[k] || '') + d[k];
    m.reasoning_details.push(...(d.reasoning_details || []));
    for (const c of d.tool_calls || []) { const at = m.calls[c.index] ??= { ...c, function: { ...c.function } }; if (!c.id) at.function.arguments += c.function.arguments; }
  }
  return m;
}
(async () => {
  let last = 'error';
  for (let i = 0; i < 14; i++) {
    const a = await ask().catch(() => 0); // 0: a broken answer, which a program asks for again
    if (typeof a === 'number') { r.errors++; if (a === 400 || a === 402 || a === 401) { last = 'error'; break; } continue; }
    r.turns++; last = 'success'; if (!a.calls.length) break;
    const { calls, reasoning, reasoning_content, reasoning_details, ...m } = a;
    if (pi || router) { if (reasoning_details.length) m.reasoning_details = reasoning_details; else if (reasoning && !pi) m.reasoning = reasoning; }
    if (pi || !router) m.reasoning_content = reasoning_content || (pi ? '' : reasoning || '');
    body.messages.push({ ...m, tool_calls: calls.map(({ index, ...c }) => c) });
    for (const c of calls) { r.tool_calls[c.function.name] = (r.tool_calls[c.function.name] || 0) + 1; body.messages.push({ role: 'tool', tool_call_id: c.id, ...(router && !pi ? { name: c.function.name } : {}), content: 'planted-text-9c1e' }); }
    if (NAME === 'read-picture') body.messages.push({ role: 'user', content: [picture] });
  }
  console.log(JSON.stringify({ ...r, result: last }));
})();
