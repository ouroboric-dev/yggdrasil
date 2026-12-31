// Test only: stands in for the llama-server of ygg-gateway-record.sh. It asks for one tool, then says that it is done.
'use strict';
const https = require('https'), fs = require('fs');
https.createServer({ key: fs.readFileSync('/key.pem'), cert: fs.readFileSync('/cert.pem') }, (req, res) => {
  let raw = ''; req.on('data', (c) => { raw += c; }); req.on('end', () => {
    const j = JSON.parse(raw), last = j.messages[j.messages.length - 1];
    const say = (delta, end = null) => res.write('data: ' + JSON.stringify({ id: 'chatcmpl-1', model: j.model, choices: [{ index: 0, delta, finish_reason: end }] }) + '\n\n');
    res.writeHead(200, { 'content-type': 'text/event-stream' });
    say({ role: 'assistant', content: null }); say({ reasoning_content: 'planted-text-9c1e' });
    if (last.role === 'tool' || fs.existsSync(process.env.FAKE_STATE + '/no-tools')) { say({ content: 'ok' }); say({}, 'stop'); } else {
      say({ tool_calls: [{ index: 0, id: 'call1', type: 'function', function: { name: 'read', arguments: '{"path":"add.js"}' } }] }); say({}, 'tool_calls');
    }
    res.end('data: [DONE]\n\n');
  });
}).listen(443, () => console.error('srv server_on_li: listening on https://0.0.0.0:443'));
