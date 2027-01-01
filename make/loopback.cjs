'use strict';
const net = require('node:net');
const dns = require('node:dns');
const { once } = require('node:events');
const { createRequire } = require('node:module');
const { pkg } = require('./corpus.cjs');

function restrictNetwork() {
  dns.setDefaultResultOrder('ipv4first');
  const connect = net.Socket.prototype.connect;
  net.Socket.prototype.connect = function (...args) {
    const [options, host] = Array.isArray(args[0]) ? args[0] : args;
    const target = typeof options === 'object' ? options.host : host;
    if (!['127.0.0.1', 'localhost', '::1'].includes(target)) throw Error('G0 requires loopback');
    return connect.apply(this, args);
  };
}

async function routes() {
  const test = createRequire(pkg('tests/src/index.js'));
  const express = test('express');
  const app = express();
  app.use((req, res, next) => {
    res.set('Connection', 'close');
    next();
  });
  app.use('/api/file-binary', test('./file-binary'));
  const options = { limit: '10mb', verify(req, res, buf) {
    req.rawBuffer = Buffer.from(buf);
    req.rawBody = buf.toString();
  } };
  app.use(express.json(options), express.urlencoded({ ...options, extended: true }), express.text(options));
  app.use(test('./utils/xmlParser')());
  app.use(express.raw({ ...options, type: req => !/application\/xml|text\//.test(req.headers['content-type'] || '') }));
  for (const name of ['echo', 'redirect', 'multipart', 'wait-for', 'sse', 'mix',
    'auth/basic', 'auth/bearer', 'auth/cookie']) {
    app.use('/api/' + name, test('./' + name));
  }
  app.get('/ping', (req, res) => res.send('pong'));
  app.get('/query', (req, res) => res.json(req.query));
  app.get('/redirect-to-ping', (req, res) => res.redirect('/ping'));
  app.all('/', (req, res) => {
    for (const [key, val] of Object.entries(req.headers)) {
      if (!['content-length', 'transfer-encoding', 'connection', 'content-encoding'].includes(key)) res.set(key, val);
    }
    res.send(req.rawBuffer || '');
  });
  app.all('/wire', (req, res) => res.json({ ok: true }));
  await test('./graphql')(app);
  return app;
}

async function withListener(action) {
  const host = '127.0.0.1';
  const backend = (await routes()).listen(0, host);
  await once(backend, 'listening');
  const sessions = [];
  const sockets = new Set();
  const listener = net.createServer(client => {
    const chunks = [];
    sessions.push(chunks);
    const upstream = net.connect({ host, port: backend.address().port });
    for (const socket of [client, upstream]) {
      sockets.add(socket);
      socket.on('close', () => sockets.delete(socket));
      socket.on('error', () => { client.destroy(); upstream.destroy(); });
    }
    client.on('data', bytes => chunks.push(Buffer.from(bytes)));
    client.pipe(upstream).pipe(client);
    client.on('close', () => upstream.destroy());
  });
  try {
    listener.listen(8081, host);
    await once(listener, 'listening');
    await action({
      base: 'http://127.0.0.1:8081',
      take: () => sessions.splice(0).map(parts => Buffer.concat(parts))
    });
  } finally {
    for (const socket of sockets) socket.destroy();
    listener.close();
    backend.close();
    backend.closeAllConnections();
  }
}

module.exports = { restrictNetwork, withListener };
