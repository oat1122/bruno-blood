# Bruno read references · 820a6da8d

The generator lives outside Git at `/Volumes/SSD1TB/caches/blood/bruno-reference/make/`.
Run only in a disposable Linux Colab runtime with Node 24, npm and tar. Keep networking offline.
Upload that directory as `/content/make` and the unprefixed, uncompressed `git archive --format=tar 820a6da8d` as `/content/bruno.tar`.
Before running, stage the pinned Linux dependencies under `/content/bruno/` with workspace links intact.
Include root and package-local node_modules, dev dependencies and both separate bruno-tests trees
(`collection` and `additional-context-root-lib`). Leave out source and dist. The Git archive lacks dependencies.
Use a fresh directory tree per run. The runner syntax-checks its scripts and builds offline without installing packages.

```bash
cd /content
node make/run.cjs bruno.tar references
```

Leave 8081 free and 59999 closed for the onFail fixture.
Check exit status, `references/manifest.json`, all three suite summaries and the blocked and failed script rows.
Copy only reviewed data from `references/`. Keep the MIT notice. Never copy the extracted tree, scratch files or JS.
`fixtures.md` records static expectations for the unmodified endpoints. They can differ from the following local probes.

- `formats/<source>.json` stores sanitized text and a model or parser error. The index covers 833 BRU and 739 YML files.
  GitHub automation and Docker Compose are excluded. No writer runs. Read losses can be inspected against the saved input.
- `convert/files/` holds file inputs and results. `convert/spec/` records original Jest calls as JSONL, including thrown errors.
  Function arguments and cycles use descriptive markers. Suite reports list pending tests and files without captured calls.
- `assertions/` crosses the value expressions with all 28 operators in Node VM and QuickJS. Generated uid fields are omitted.
- `scripts/` holds runtime probes, phase results and an index. The runner uses port 8081 and substitutes local echo,
  custom-response and execution-order targets. Hard-coded external calls are blocked. OAuth and Keycloak stay inventory-only.
- `wire/<case>/` holds the CLI input and numbered HTTP/1.1 socket captures, one per hop. Only fabricated inputs go on this wire.
  The TCP listener copies bytes before forwarding to a local HTTP server. Raw files are immutable comparison evidence.
  Compare `*.normalized.bin` after replacing the loopback Host port, Date, X-Nonce and X-UUID values with
  `<port>`, `<date>`, `<nonce>` and `<uuid>`. Replace the multipart header boundary and matching delimiter tokens
  with `<boundary>`. Preserve all other bytes, including length fields, order, casing, CRLF, encoding and binary content.
- `replacements.jsonl` lists source or result, category, count and replacement template, never the original value.
  The pinned format and direct import inputs include 18 private-key blocks and five JWT-like strings.
  Rules cover OAuth PEM keys and certificates, JWTs, provider and EdgeGrid keys, credential fields, emails,
  home paths and Postman links and exporter IDs. Review this heuristic log and output before importing any data.
