// Test only: stands in for openai-session.js and the program in it. It sends what OpenCode or pi must have sent in a
// session of that name, as the real recordings of 2026-12-31 show it, and does what the answers say.
'use strict';
const { NAME, PROGRAM, MODEL, BASE_URL: base, PLACEHOLDER: placeholder } = process.env;
const { stdin, env } = JSON.parse(process.env.COMMAND), asked = JSON.parse(env.ASKED), pi = PROGRAM === 'pi', router = asked.kind === 'openrouter';
const claude = MODEL.includes('claude'), mark = claude ? { cache_control: { type: 'ephemeral' } } : {};
const tool = (name, properties) => ({ type: 'function', function: { name, description: 'planted-text-9c1e', parameters: { type: 'object', properties } } });
const word = asked.effort === 'off' ? 'none' : asked.effort, picture = { type: 'image_url', image_url: { url: 'data:image/png;base64,cGxhbnRlZA==' } };
const samplingK = !pi && /gemini-(2|3-|3\.1|3\.5-flash$)|minimax-m2/.test(MODEL), samplingP = samplingK || (!pi && /kimi-k2\.5|0731/.test(MODEL));
const body = { ...(samplingP ? { top_p: 0.95 } : {}), model: MODEL, stream: true, max_tokens: asked.output, tools: ['read', 'bash', 'grep', 'glob', 'edit', 'write', 'ygg_check', 'ygg_submit'].map((n) => tool(n, { path: {}, command: {}, output: {} })),
  ...(word && router ? { reasoning: { effort: word } } : word ? { reasoning_effort: word } : {}), ...(router && asked.privacy === 'strict' ? { provider: { data_collection: 'deny', zdr: true, allow_fallbacks: false } } : {}),
  ...(router && !pi ? { usage: { include: true }, ...(samplingK ? { top_k: 64 } : {}), ...(MODEL.includes('gpt-5') && word ? { reasoningEffort: word } : {}) } : {}),
  messages: [{ role: 'system', content: 'planted-text-9c1e' }, { role: 'user', content: [{ type: 'text', text: stdin }, ...((asked.images || []).length ? [picture] : [])] }] };
const r = { session: NAME, program: PROGRAM, model: MODEL, finished: true, turns: 0, tool_calls: {}, tools_failed: { read: 1 }, errors: 0, compactions: NAME.startsWith('compact') ? 1 : 0, submit_accepted: true, version: pi ? '1.10.0' : '1.18.32', exit: 0, seconds: 1 };
// The two programs mark other places: OpenCode the last part of the last two messages, pi the last text.
function marked() {
  const o = structuredClone(body); if (!claude) return JSON.stringify(o);
  const last = o.messages.slice(-2), text = (m) => { if (typeof m.content === 'string') m.content = [{ type: 'text', text: m.content }]; return (m.content || []).find((c) => c.type === 'text'); };
  if (pi) { Object.assign(o.tools.at(-1), mark); Object.assign(last.map(text).filter(Boolean).at(-1), mark); return JSON.stringify(o); }
  // The results of one answer are one message to OpenCode, so the one before them is the answer.
  let i = o.messages.length - 1; while (o.messages[i].role === 'tool' && o.messages[i - 1].role === 'tool') i--;
  for (const m of [o.messages[i - 1], o.messages.at(-1)]) if (m.role !== 'system') Object.assign(Array.isArray(m.content) ? m.content.at(-1) : m.tool_calls && !router ? m.tool_calls.at(-1) : m, mark);
  return JSON.stringify(o);
}
async function ask(o = marked()) { // one answer, put together from its stream
  const a = await fetch(base + '/chat/completions', { method: 'POST', headers: { authorization: 'Bearer ' + placeholder, 'content-type': 'application/json' }, body: o });
  const text = await a.text(); if (a.status !== 200) return a.status;
  if (/made-up-[0-9a-f]{8}/.test(text)) throw new Error('the credential reached the session');
  const m = { role: 'assistant', content: pi ? null : '', calls: [], reasoning_details: [] };
  for (const l of text.split('\n')) if (l.startsWith('data: {')) for (const { delta: d, finish_reason: end } of JSON.parse(l.slice(6)).choices) {
    if (end === 'tool_calls') m.again = true;
    for (const k of ['reasoning', 'reasoning_content', 'reasoning_text', 'reasoning_opaque']) if (d[k]) m[k] = (m[k] || '') + d[k];
    m.reasoning_details.push(...(d.reasoning_details || []));
    for (const c of d.tool_calls || []) { const at = m.calls[c.index] ??= { ...c, function: { ...c.function } }; if (!c.id) at.function.arguments += c.function.arguments; }
  }
  return m;
}
(async () => {
  let last = 'error';
  for (let i = 0; i < 14; i++) {
    if (NAME.startsWith('compact') && i === 2) { const { tools, ...rest } = JSON.parse(marked()); await ask(JSON.stringify(rest)); } // it asks for the summary
    const a = await ask().catch(() => 0); // 0: a broken answer, which a program asks for again
    if (typeof a === 'number') { r.errors++; if (a === 400 || a === 402 || a === 401) { last = 'error'; break; } continue; }
    r.turns++; last = 'success'; if (!a.calls.length && !(a.again && !pi)) break;
    const { calls, again, reasoning, reasoning_content, reasoning_text, reasoning_opaque, reasoning_details, ...m } = a;
    if (pi || router) { if (reasoning_details.length) { m.reasoning_details = reasoning_details; if (reasoning && !pi) m.reasoning = reasoning; } }
    if (pi || !router) m.reasoning_content = reasoning_content || (pi ? '' : reasoning || '');
    if (pi && reasoning_opaque) m.reasoning_opaque = reasoning_opaque; else if (pi && reasoning_text) m.reasoning_text = reasoning_text;
    body.messages.push({ ...m, ...(calls.length ? { tool_calls: calls.map(({ index, ...c }) => c) } : {}) });
    for (const c of calls) { r.tool_calls[c.function.name] = (r.tool_calls[c.function.name] || 0) + 1; body.messages.push({ role: 'tool', tool_call_id: c.id, ...(router && !pi ? { name: c.function.name } : {}), content: 'planted-text-9c1e' }); }
    const pictures = calls.filter((c) => c.function.arguments.includes('.png')).map(() => picture);
    if (pictures.length) body.messages.push({ role: 'user', content: [{ type: 'text', text: 'planted-text-9c1e' }, ...pictures] });
  }
  console.log(JSON.stringify({ ...r, result: last }));
})();
