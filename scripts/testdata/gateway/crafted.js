// The part with the stand-in only: one request that holds every place which a real session should never send, so that the recorder's
// other fields are shown to work, and planted values that must not come out.
'use strict';
const UUID = '99999999-8888-4777-8666-555555555555';
const body = { model: 'claude-sonnet-5-5', max_tokens: 1, speed: 'fast', container: 'container_' + UUID, fallbacks: [{ model: 'claude-opus-5-5' }], helper: 'claude-haiku-4-5',
  metadata: { user_id: 'account_' + UUID }, [UUID]: { x: 1 }, mcp_servers: [{ type: 'url', url: 'https://planted-text-9c1e.invalid', name: 'x', authorization_token: 'planted-token' }],
  system: [{ type: 'text', text: 'planted-text-9c1e' }],
  output_config: { format: { type: 'json_schema', schema: { properties: { planted_schema_name: { type: 'planted_schema_type' } } } } },
  tools: [{ type: 'web_search_20250305', name: 'web_search' }, { type: 'advisor_20260301', name: 'advisor', model: 'claude-opus-5-5' }, { name: 'Agent', input_schema: { properties: { planted_schema_name: {}, model: { type: 'string' } } } }],
  messages: [{ role: 'user', content: [{ type: 'image', source: { type: 'url', url: 'https://planted-text-9c1e.invalid' } }, { type: 'text', text: 'claude-planted-in-text' }] },
    { role: 'assistant', content: [{ type: 'tool_use', id: 't1', name: 'x', input: { planted_input_name: 1, model: 'planted-input-model', type: 'planted_input_type' } }] },
    { role: 'user', content: [{ type: 'tool_result', tool_use_id: 't1', content: [{ type: 'document', source: { type: 'file', file_id: 'file_' + UUID } }] }] }] };
fetch(`${process.env.ANTHROPIC_BASE_URL}/v1/organizations/${UUID}/messages?beta=true&account=${UUID}`, { method: 'POST', headers: { authorization: 'Bearer ' + process.env.CLAUDE_CODE_OAUTH_TOKEN, 'content-type': 'application/json', 'x-ygg-record': 'crafted', 'anthropic-beta': 'oauth-2025-04-20,web-search-2025-03-05' }, body: JSON.stringify(body) })
  .then((r) => console.log('crafted: ' + r.status), () => console.log('crafted: failed'));
