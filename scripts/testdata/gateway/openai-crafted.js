// The part with the stand-in, for the protocol of openai: one request that holds every place which a real session should
// never send, so that the recorder's other fields are shown to work, and planted values that must not come out.
'use strict';
const UUID = '99999999-8888-4777-8666-555555555555', address = 'https://planted-text-9c1e.invalid';
const body = { model: 'maker/crafted', models: ['maker/other'], route: 'planted', max_tokens: 1, stop: ['planted-text-9c1e'], reasoning_effort: 'planted', plugins: [{ id: 'planted' }], [UUID]: { x: 1 }, tool_choice: 'auto',
  tools: [{ type: 'web_search', name: 'planted' }, { type: 'function', function: { name: 'x', parameters: { planted_schema_name: { type: 'planted_schema_type' } } } }],
  messages: [{ role: 'developer', content: 'planted-text-9c1e' }, { role: 'user', content: [{ type: 'image_url', image_url: { url: address } }] },
    { role: 'assistant', content: null, reasoning: 'planted-text-9c1e', tool_calls: [{ id: 'call_' + UUID, type: 'function', function: { name: 'x', arguments: '{"planted_input_name":1}' } }] }, { role: 'planted', content: 'x' }] };
fetch(process.env.BASE_URL + '/organizations/' + UUID, { method: 'POST', headers: { authorization: 'Bearer ' + process.env.PLACEHOLDER, 'content-type': 'application/json', 'x-ygg-record': 'crafted' }, body: JSON.stringify(body) })
  .then((r) => console.log('crafted: ' + r.status), () => console.log('crafted: failed'));
