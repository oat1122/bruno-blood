"""Patches the staged copy of Blood's `tls`: PeerInfo also hands out the server's DER chain, which
the package keeps to itself, so that macOS can judge it. The pinned source is never touched."""
import sys

root = sys.argv[1]


def change(name, pairs):
    path = f"{root}/{name}"
    text = open(path).read()
    for old, new in pairs:
        assert text.count(old) == 1, f"{name}: expected once: {old!r}"
        text = text.replace(old, new)
    open(path, "w").write(text)


change("types.blood", [(
    "    /// The leaf's notAfter, in Unix seconds.\n    pub not_after: i64\n}\n",
    "    /// The leaf's notAfter, in Unix seconds.\n    pub not_after: i64\n    pub chain: Vec<Vec<u8>> = []\n}\n",
)])
change("handshake.blood", [(
    "    priv cert_request: bool\n    priv ccs_sent: bool\n    priv idle: u8\n}\n\n/// The verified leaf",
    "    priv cert_request: bool\n    priv ccs_sent: bool\n    priv idle: u8\n    priv chain: Vec<Vec<u8>> = []\n}\n\n/// The verified leaf",
)])
change("handshake/wire.blood", [
    ("    let leaf_span: std.bytes.Span = certs[0]\n",
     "    for c in certs { fl.chain.push(std.slice.to_vec(span_bytes(msg, c))) }\n    let leaf_span: std.bytes.Span = certs[0]\n"),
    ("chain_len: leaf.chain_len, not_after: leaf.not_after }\n",
     "chain_len: leaf.chain_len, not_after: leaf.not_after, chain: std.mem.replace(mut fl.chain, []) }\n"),
])
