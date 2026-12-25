// Test only: loaded before the recorder, the stand-in and the probes by the fake engine of ygg-gateway-record.test.sh, so
// that they run on the host as they are. A fixed port becomes a free one of 127.0.0.1, whose number is written under
// FAKE_STATE; the provider becomes the stand-in there; a file of a mount is read where it is; and no connection leaves
// the loopback addresses.
'use strict';
const net = require('net'), http = require('http'), https = require('https'), fs = require('fs');
const state = process.env.FAKE_STATE, mounts = JSON.parse(process.env.FAKE_MOUNTS || '{}');
const PORTS = { 8080: 'gateway.port', 443: 'standin.port' };
for (const server of [http.Server, https.Server]) {
  const listen = server.prototype.listen;
  server.prototype.listen = function (port, ...rest) {
    const host = typeof rest[0] === 'string' ? rest.shift() : '127.0.0.1';
    this.on('listening', () => { const f = `${state}/${PORTS[port]}`; fs.writeFileSync(f + '.new', String(this.address().port)); fs.renameSync(f + '.new', f); });
    return listen.call(this, 0, host, ...rest);
  };
}
const request = https.request;
https.request = (o, ...rest) => {
  if (o.host !== 'api.anthropic.com' || o.port !== 443) throw new Error('the recorder dials another place');
  return request({ ...o, host: '127.0.0.1', port: Number(fs.readFileSync(`${state}/standin.port`, 'utf8')), servername: o.host }, ...rest);
};
const connect = net.Socket.prototype.connect;
net.Socket.prototype.connect = function (...a) {
  const o = Array.isArray(a[0]) ? a[0][0] : a[0];
  if (o && typeof o === 'object' && /^127\./.test(o.host || '')) return connect.apply(this, a);
  process.nextTick(() => this.destroy(Object.assign(new Error('no way out'), { code: 'ENETUNREACH' })));
  return this;
};
const read = fs.readFileSync;
fs.readFileSync = (f, ...rest) => read(mounts[f] || f, ...rest);
