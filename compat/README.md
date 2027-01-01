# Bruno read references · 820a6da8d

The generator lives on the branch `archive/reference-generators` in `make/`, because this tree holds no JavaScript.
Run only in a disposable Linux Colab runtime with Node 24, npm and tar. Keep networking offline.
Upload that directory as `/content/make` and the unprefixed, uncompressed `git archive --format=tar 820a6da8d` as `/content/bruno.tar`.
Before running, stage the pinned Linux dependencies under `/content/bruno/` with workspace links intact.
Include root and package-local node_modules, dev dependencies and both separate bruno-tests trees
(`collection` and `additional-context-root-lib`). Leave out source and dist. The Git archive lacks dependencies.
Remove `node_modules/canvas` from that tree: it is an optional dependency whose native file was never built, and jsdom fails when it finds it.
Use a fresh directory tree per run. The runner syntax-checks its scripts, runs the `bruno-sqlite` generate step and builds offline without installing packages.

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
- `wire/` (`sh compat/wire.sh`, Task B11) holds 85 fabricated `.bru` wire cases, the Colab-only Node recorder (`wire/record/`), goldens (`wire/goldens/`), documented allowances (`wire/differences.md`), and the Blood byte-level comparison test.
- `js/` holds what JavaScript itself does, for the translator to Lua: `cases.jsonl` has 169 small scripts with everything that they gave
  to `out(...)`, `pairs.jsonl` every operator over pairs of 20 values. Node 24.24.0 on Colab, 2026-12-30. What JSON cannot say is `{"$":"NaN"}`.
  Its generator is `make-js/` on the branch `archive/reference-generators` (`node run.cjs`).
- `replacements.jsonl` lists source or result, category, count and replacement template, never the original value.
  The pinned format and direct import inputs include 18 private-key blocks and five JWT-like strings.
  Rules cover OAuth PEM keys and certificates, JWTs, provider and EdgeGrid keys, credential fields, emails,
  home paths and Postman links and exporter IDs. Review this heuristic log and output before importing any data.

## What failed on purpose

These rows are part of the reference. Anything else that fails is a fault in the run.

- `formats/`: eight files cannot be read. Four are the broken fixtures of `invalid-file-indicator`. Four use the older BRU layout
  (`bruno-lang/example/` and `bruno-lang/v1/tests/fixtures/`), which the current parser rejects.
- `convert/`: nine inputs report an error, all named malformed, broken, empty, invalid or multifile.
- `scripts/`: nine requests are blocked because they call the internet. Seven more fail their own checks: five expect the public address
  of the original server, `setCookieHeader` sets its cookie for `echo.usebruno.com`, and `echo xml parsed` expects an array where
  the server in the source tree returns a plain string. `onFail.yml` reports an error by design. The collection runs with its `Prod` environment.
- `convert/spec/`: four converter tests are pending in the original suite.

## Screenshots

`screens/light/` and `screens/dark/` hold seven pages of the shipped Bruno 4.4.0 app at 1280x768, with generated data only.
They show the page without the macOS window buttons. The steps are in `bench/rival/screens.txt` and `bench/rival/screens-empty.txt`.
The shipped app differs from the source at `820a6da8d` in places, such as the runner. Trust the app for the look and the source for file formats.
