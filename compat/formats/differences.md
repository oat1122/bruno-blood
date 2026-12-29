# Bruno reader comparison

Run `sh compat/formats.sh` from the repository root. The test follows the complete index,
including hidden directories. The runner stages its own Blood workspace under `compat/`
because the app workspace excludes this directory. It uses only checked-in dependencies.
The folder test loads the reference trees under `packages/bruno-tests/collection/` and
`e2e/tests/http2/collection/` into the model's fake disk. It adds a synthetic bruno.json
because the index contains only BRU and YAML inputs. It verifies counts, parent links,
unique ids and unchanged input text. No scripts run.

The comparison checks the fields represented by `pkg/model` as mapped in `docs/format.md`
section 8, including inactive auth and body modes, table order, annotations, enabled flags,
typed variables, settings, example payloads and script code. It ignores generated identifiers
and file metadata. It checks null separately from empty strings, compares typed objects as JSON,
normalizes HTTP method case and separates query and path rows. Failures need a reason and a
positive line number. An omitted forwarding option stays off per Q21, with a warning, even
where the reference materializes true. The test reports that difference separately.

## Nulls, empty strings and missing fields

The reference has 41 BRU folders without an auth mode. Absent or null means inheritance in
those folders. An explicit empty mode or `none` disables authentication. YAML folders
materialize their own mode. The old comparison missed all 41 because it used the empty
mode for missing fields.

A strict first pass treating every explicit null as distinct from string defaults found 732
first differences. These include 412 request docs/URL checks, 73 folders, 160 collections,
60 environments and 7 EdgeGrid checks. The model has no nullable string for these fields.
The comparison now requires non-null text by default. Only string fields with a documented
empty default use `plain` (docs, color, sequence text, proto path, inactive body text,
multipart content type and optional login, token and signing fields). A null script means
the phase must be absent. BRU emits an empty tests string even for 516 inputs without a
tests block. No empty script is invented for them.

## Why 28 rows differ

- The CRLF line-comment YAML fixture deliberately encodes carriage returns in a script.
  Imported text uses LF throughout, including script code.

- OAuth1 private keys in 12 RSA text cases are redacted as `G0-FAKE-PEM` in the input and
  `G0-FAKE` in the expected model. In both File Key cases a relative file name is replaced
  with `G0-FAKE` only on the expected side. The reader preserves the input or file reference.
- The OAuth2 extra values in inherited-auth and API key values in login and complex-with-auth
  are independently redacted to `G0-FAKE` on the expected side. The reader retains the
  provided values. API key literals are unsaved secrets. No value is logged.
- Four bundled collections include embedded items. These require W8 and cannot be returned
  as single collection headers without dropping data. Two OpenAPI specifications and four
  mock servers belong to separate importers. All ten are passed through the YAML reader and
  rejected with a diagnostic.

The following list records the exact path and first differing field or diagnostic.
Any change to this list in the test output fails the comparison.

```text
DIFF e2e/tests/auth/inherited-auth/fixtures/collection/opencollection.yml | oauth2 extra
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA1 200.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA1 Body 200 formurlencoded.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA1 Body 200.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA1 File Key 200.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA1 Query Params 200.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA256 200.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/bru/OAuth1 RSA-SHA512 200.bru | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA1 200.yml | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA1 Body 200.yml | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA1 Body formurlencoded 200.yml | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA1 File Key 200.yml | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA1 Query Params 200.yml | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA256 200.yml | oauth1 private key
DIFF e2e/tests/auth/oauth1/fixtures/collections/yml/OAuth1 RSA-SHA512 200.yml | oauth1 private key
DIFF e2e/tests/import/bruno/fixtures/descriptions-collection.yml | line 1: bundled OpenCollection needs the bundle importer
DIFF e2e/tests/import/bruno/fixtures/ws-collection.yml | line 1: bundled OpenCollection needs the bundle importer
DIFF e2e/tests/import/openapi/fixtures/all-fields.openapi.yml | line 1: unsupported YAML request type
DIFF e2e/tests/import/openapi/fixtures/missing-fields.openapi.yml | line 1: unsupported YAML request type
DIFF e2e/tests/mock-server/fixtures/workspaces/file-format/mocks/file-format-mock.yml | line 1: unsupported YAML request type
DIFF e2e/tests/mock-server/fixtures/workspaces/legacy-formats/mocks/current-mock.yml | line 1: unsupported YAML request type
DIFF e2e/tests/mock-server/fixtures/workspaces/legacy-formats/mocks/legacy-pets-mock.yml | line 1: unsupported YAML request type
DIFF e2e/tests/mock-server/fixtures/workspaces/legacy-formats/mocks/legacy-settings-mock.yml | line 1: unsupported YAML request type
DIFF e2e/tests/request/binary-file/fixtures/binary-file-missing-warning.yml | line 1: bundled OpenCollection needs the bundle importer
DIFF e2e/tests/request/sensitive-field-warnings/fixtures/collection/login.yml | api key
DIFF e2e/tests/scripting/crlf-line-comment/fixtures/collections/crlf-line-comment/opencollection.yml | script req CRLF to LF
DIFF e2e/tests/variable-datatypes/fixtures/import/datatypes-collection.yml | line 1: bundled OpenCollection needs the bundle importer
DIFF packages/bruno-lang/v2/tests/examples/fixtures/bru/complex-with-auth.bru | api key
```
