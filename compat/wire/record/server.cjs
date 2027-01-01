'use strict';

// Raw TCP loopback capture servers for recording Bruno CLI wire bytes on Colab.
// Never run against real hosts or real secrets; binds 127.0.0.1 only.

const net = require('node:net');
const { once } = require('node:events');

const CRLF2 = Buffer.from('\r\n\r\n');
const CRLF = Buffer.from('\r\n');

function findChunkedEnd(buf, bodyStart) {
  let pos = bodyStart;
  while (pos < buf.length) {
    const lineEnd = buf.indexOf(CRLF, pos);
    if (lineEnd === -1) return -1;
    const sizeText = buf.subarray(pos, lineEnd).toString('latin1').split(';')[0].trim();
    const size = parseInt(sizeText, 16);
    if (!Number.isFinite(size) || size < 0) return -1;
    pos = lineEnd + 2;
    if (size === 0) {
      if (buf.length < pos + 2) return -1;
      if (buf[pos] === 13 && buf[pos + 1] === 10) return pos + 2;
      const trailerEnd = buf.indexOf(CRLF2, pos);
      return trailerEnd === -1 ? -1 : trailerEnd + 4;
    }
    if (buf.length < pos + size + 2) return -1;
    pos += size + 2;
  }
  return -1;
}

function completeRequestLength(buf) {
  const headEnd = buf.indexOf(CRLF2);
  if (headEnd === -1) return -1;
  const headerLines = buf.subarray(0, headEnd).toString('latin1').split('\r\n');
  let contentLength = 0;
  let chunked = false;
  for (let i = 1; i < headerLines.length; i++) {
    const line = headerLines[i];
    const colon = line.indexOf(':');
    if (colon === -1) continue;
    const name = line.slice(0, colon).trim().toLowerCase();
    const value = line.slice(colon + 1).trim();
    if (name === 'transfer-encoding' && value.toLowerCase().includes('chunked')) {
      chunked = true;
    } else if (name === 'content-length') {
      const parsed = Number.parseInt(value, 10);
      if (Number.isFinite(parsed) && parsed >= 0) contentLength = parsed;
    }
  }
  const bodyStart = headEnd + 4;
  if (chunked) return findChunkedEnd(buf, bodyStart);
  const total = bodyStart + contentLength;
  return buf.length >= total ? total : -1;
}

function buildResponse(rawReq, otherPort) {
  const lineEnd = rawReq.indexOf(CRLF);
  const reqLine = (lineEnd === -1 ? rawReq : rawReq.subarray(0, lineEnd)).toString('latin1');
  const parts = reqLine.split(' ');
  const method = (parts[0] || 'GET').toUpperCase();
  const target = parts[1] || '/';
  const qIdx = target.indexOf('?');
  const pathname = qIdx === -1 ? target : target.slice(0, qIdx);

  const redirects = {
    '/wire/redir/301': { status: '301 Moved Permanently', location: '/wire/redir/landed', body: 'moved' },
    '/wire/redir/302': { status: '302 Found', location: '/wire/redir/landed', body: 'found' },
    '/wire/redir/303': { status: '303 See Other', location: '/wire/redir/landed', body: 'other' },
    '/wire/redir/307': { status: '307 Temporary Redirect', location: '/wire/redir/landed', body: 'temp' },
    '/wire/redir/308': { status: '308 Permanent Redirect', location: '/wire/redir/landed', body: 'perm' },
    '/wire/redir/cross-301': { status: '301 Moved Permanently', location: `http://localhost:${otherPort}/wire/landed`, body: 'moved' },
    '/wire/redir/cross-302': { status: '302 Found', location: `http://localhost:${otherPort}/wire/landed`, body: 'found' },
    '/wire/redir/cross-307': { status: '307 Temporary Redirect', location: `http://localhost:${otherPort}/wire/landed`, body: 'temp' },
    '/wire/redir/cross-308': { status: '308 Permanent Redirect', location: `http://localhost:${otherPort}/wire/landed`, body: 'perm' }
  };

  const hit = redirects[pathname];
  if (hit) {
    const bodyBuf = Buffer.from(hit.body, 'utf8');
    const head = `HTTP/1.1 ${hit.status}\r\nLocation: ${hit.location}\r\nContent-Type: text/plain\r\nContent-Length: ${bodyBuf.length}\r\nConnection: close\r\n\r\n`;
    return method === 'HEAD' ? Buffer.from(head, 'latin1') : Buffer.concat([Buffer.from(head, 'latin1'), bodyBuf]);
  }

  const okBody = Buffer.from('ok', 'utf8');
  const head = `HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: ${okBody.length}\r\nConnection: close\r\n\r\n`;
  return method === 'HEAD' ? Buffer.from(head, 'latin1') : Buffer.concat([Buffer.from(head, 'latin1'), okBody]);
}

function createCaptureListener(captured, getOtherPort) {
  const sockets = new Set();
  const server = net.createServer((socket) => {
    sockets.add(socket);
    let buf = Buffer.alloc(0);
    let handled = false;

    const finish = (reqBytes) => {
      if (handled) return;
      handled = true;
      captured.push(reqBytes);
      const reply = buildResponse(reqBytes, getOtherPort());
      socket.end(reply);
    };

    socket.on('data', (chunk) => {
      if (handled) return;
      buf = buf.length === 0 ? Buffer.from(chunk) : Buffer.concat([buf, chunk]);
      const need = completeRequestLength(buf);
      if (need > 0) {
        finish(Buffer.from(buf.subarray(0, need)));
      }
    });

    socket.on('end', () => {
      if (!handled && buf.length > 0) {
        finish(Buffer.from(buf));
      }
    });

    socket.on('error', () => {
      socket.destroy();
    });

    socket.on('close', () => {
      sockets.delete(socket);
    });
  });

  return { server, sockets };
}

async function startCaptureServers({ primaryPort = 18081, otherPort = 18082 } = {}) {
  const captured = [];
  let actualOtherPort = otherPort;

  const primary = createCaptureListener(captured, () => actualOtherPort);
  const secondaryV4 = createCaptureListener(captured, () => actualOtherPort);
  let secondaryV6 = null;

  primary.server.listen(primaryPort, '127.0.0.1');
  await once(primary.server, 'listening');
  const actualPrimaryPort = primary.server.address().port;

  secondaryV4.server.listen(otherPort, '127.0.0.1');
  await once(secondaryV4.server, 'listening');
  actualOtherPort = secondaryV4.server.address().port;

  // Also listen on ::1 for the secondary host in case localhost resolves to IPv6 first.
  const v6Candidate = createCaptureListener(captured, () => actualOtherPort);
  try {
    v6Candidate.server.listen({ port: actualOtherPort, host: '::1', ipv6Only: true });
    await once(v6Candidate.server, 'listening');
    secondaryV6 = v6Candidate;
  } catch (_) {
    v6Candidate.server.on('error', () => {});
    if (v6Candidate.server.listening) v6Candidate.server.close();
  }

  return {
    primaryPort: actualPrimaryPort,
    otherPort: actualOtherPort,
    clear() {
      captured.length = 0;
    },
    take() {
      return captured.splice(0);
    },
    async close() {
      const group = [primary, secondaryV4, ...(secondaryV6 ? [secondaryV6] : [])];
      for (const entry of group) {
        for (const s of entry.sockets) s.destroy();
        if (entry.server.listening) entry.server.close();
      }
    }
  };
}

module.exports = {
  startCaptureServers,
  completeRequestLength
};
