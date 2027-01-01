'use strict';
const assert = require('node:assert/strict');

module.exports = function normalized(raw) {
  const split = raw.indexOf('\r\n\r\n');
  assert(split > 0);
  let body = raw.subarray(split + 4).toString('latin1');
  let headers = raw.subarray(0, split).toString('latin1');
  headers = headers.replace(/^(Host:\s*127\.0\.0\.1:)\d+$/gim, '$1<port>')
    .replace(/^(Date:[ \t]+)[^\r\n]+$/gim, '$1<date>')
    .replace(/^(X-Nonce:[ \t]+)[^\r\n]+$/gim, '$1<nonce>')
    .replace(/^(X-UUID:[ \t]+)[\da-f-]{36}$/gim, '$1<uuid>');
  const boundary = /^Content-Type: multipart\/form-data; boundary=([^\r\n]+)$/im.exec(headers)?.[1];
  if (boundary) {
    assert(body.startsWith('--' + boundary + '\r\n'));
    headers = headers.replace('boundary=' + boundary, 'boundary=<boundary>');
    body = body.split('\r\n').map(line => {
      if (line === '--' + boundary) return '--<boundary>';
      if (line === '--' + boundary + '--') return '--<boundary>--';
      return line;
    }).join('\r\n');
  }
  return Buffer.from(headers + '\r\n\r\n' + body, 'latin1');
};
