# Why results differ

Run `sh compat/postman.sh` from the root of the repository. It compares `convert.postman` with what Bruno made of the same
input: 48 files and 233 calls that its tests make, and 35 calls of small functions. Every `DIFF` line below is a known
difference, `-` for Bruno and `+` for ours. A new one or one that is gone fails the test.

What is not compared: ids, `seq` (Bruno counts again after leaving something out, ours keeps the place in the file), file
names, the package report, and what scripts say, because ours stay as they are and Bruno translates them. Calls with
`preserveScripts` compare the scripts too. Of the calls of `processAuth` Bruno's tests recorded no result, so they are in
`auth_tests.blood` next to the reader. Every place where Bruno had a problem must have a note here.

## Values that the reference hides

The recorder replaced made-up keys with `G0-FAKE` in the result but not in the input, or cut them in another way.

```text
DIFF e2e/tests/import/postman/fixtures/postman-import-oauth2-implicit-fields.json | "-0 auth clientId = G0-FAKE"
DIFF e2e/tests/import/postman/fixtures/postman-import-oauth2-implicit-fields.json | "+0 auth clientId = my-client-id-12345"
DIFF e2e/tests/import/postman/fixtures/postman-url-import-collection.json | "+16.1 example 0 url = http://{{url}}/oauth/authorize?client_id=5e4af71a81966cfff3ef6550&response_type=code&state=Pending&redirect_uri=https://example.org"
DIFF e2e/tests/import/postman/fixtures/postman-url-import-collection.json | "-16.1 example 0 url = http://{{url}}/oauth/authorize?client_id=G0-FAKE&response_type=code&state=Pending&redirect_uri=https://example.org"
DIFF e2e/tests/import/postman/fixtures/postman-url-import-collection.json | "+16.1 url = http://{{url}}/oauth/authorize?client_id=5e4af71a81966cfff3ef6550&response_type=code&state=Pending&redirect_uri=https://example.org"
DIFF e2e/tests/import/postman/fixtures/postman-url-import-collection.json | "-16.1 url = http://{{url}}/oauth/authorize?client_id=G0-FAKE&response_type=code&state=Pending&redirect_uri=https://example.org"
DIFF packages/bruno-converters/tests/postman/round-trip/fixtures/Oauth2Folder.postman_collection.json | "-0 auth clientId = G0-FAKE"
DIFF packages/bruno-converters/tests/postman/round-trip/fixtures/Oauth2Folder.postman_collection.json | "+0 auth clientId = folder-client-id"
DIFF packages/bruno-converters/tests/postman/round-trip/fixtures/Oauth2Folder.postman_collection.json | "-0.1 auth clientId = G0-FAKE"
DIFF packages/bruno-converters/tests/postman/round-trip/fixtures/Oauth2Folder.postman_collection.json | "+0.1 auth clientId = client-id-empty-prefix"
DIFF packages/bruno-converters/tests/postman/round-trip/fixtures/Oauth2Folder.postman_collection.json | "-0.2 auth clientId = G0-FAKE"
DIFF packages/bruno-converters/tests/postman/round-trip/fixtures/Oauth2Folder.postman_collection.json | "+0.2 auth clientId = client-id-query"
DIFF postman/postman-to-bruno/request-auth.spec.js:13 | "-0 auth value = G0-FAKE"
DIFF postman/postman-to-bruno/request-auth.spec.js:13 | "+0 auth value = secret-token"
DIFF postman/postman-to-bruno/request-auth.spec.js:14 | "-0 auth value = G0-FAKE"
DIFF postman/postman-to-bruno/request-auth.spec.js:14 | "+0 auth value = secret-token"
DIFF postman/postman-to-bruno/request-auth.spec.js:15 | "-0 auth value = G0-FAKE"
DIFF postman/postman-to-bruno/request-auth.spec.js:15 | "+0 auth value = secret-token"
DIFF postman/round-trip/auth.spec.js:19 | "-4 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "+4 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "-5 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "+5 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "-6 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "+6 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "-7 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:19 | "+7 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/auth.spec.js:25 | "-0 auth clientId = G0-FAKE"
DIFF postman/round-trip/auth.spec.js:25 | "+0 auth clientId = folder-client-id"
DIFF postman/round-trip/auth.spec.js:25 | "-0.1 auth clientId = G0-FAKE"
DIFF postman/round-trip/auth.spec.js:25 | "+0.1 auth clientId = client-id-empty-prefix"
DIFF postman/round-trip/auth.spec.js:25 | "-0.2 auth clientId = G0-FAKE"
DIFF postman/round-trip/auth.spec.js:25 | "+0.2 auth clientId = client-id-query"
DIFF postman/round-trip/descriptions.spec.js:19 | "-4 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "+4 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "-5 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "+5 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "-6 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "+6 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "-7 auth privateKey = G0-FAKE\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:19 | "+7 auth privateKey = G0-FAKE CERTIFICATE-----\nTest Certificate\n-----END CERTIFICATE-----\nG0-FAKE-PEM"
DIFF postman/round-trip/descriptions.spec.js:25 | "-0 auth clientId = G0-FAKE"
DIFF postman/round-trip/descriptions.spec.js:25 | "+0 auth clientId = folder-client-id"
DIFF postman/round-trip/descriptions.spec.js:25 | "-0.1 auth clientId = G0-FAKE"
DIFF postman/round-trip/descriptions.spec.js:25 | "+0.1 auth clientId = client-id-empty-prefix"
DIFF postman/round-trip/descriptions.spec.js:25 | "-0.2 auth clientId = G0-FAKE"
DIFF postman/round-trip/descriptions.spec.js:25 | "+0.2 auth clientId = client-id-query"
```

## A limit for redirects

Ours holds a number up to 4294967295. More means the same: no limit.

```text
DIFF e2e/tests/import/postman/fixtures/postman-with-max-redirects.json | "-2 maxRedirects = 1e+31"
DIFF e2e/tests/import/postman/fixtures/postman-with-max-redirects.json | "+2 maxRedirects = 4294967295"
DIFF postman/postman-to-bruno/max-redirects.spec.js:5 | "+0 maxRedirects = 4294967295"
DIFF postman/postman-to-bruno/max-redirects.spec.js:5 | "-0 maxRedirects = 9007199254740991"
DIFF postman/postman-to-bruno/max-redirects.spec.js:6 | "-0 maxRedirects = 1e+21"
DIFF postman/postman-to-bruno/max-redirects.spec.js:6 | "+0 maxRedirects = 4294967295"
DIFF postman/postman-to-bruno/max-redirects.spec.js:7 | "+0 maxRedirects = 4294967295"
DIFF postman/postman-to-bruno/max-redirects.spec.js:7 | "-0 maxRedirects = 9.999999999998865e+21"
```

## A value that points at itself

JSON cannot have one. The recorder wrote `$cycle` where the original threw, so there is nothing to refuse.

```text
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 auth = inherit"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 encodeUrl = true"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 headers 0 enabled = true"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 headers 0 name = {\"self\":{\"$cycle\":7}}"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 headers 0 value = test"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 method = POST"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 name = Circular Request"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 type = http-request"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "+1 url = https://example.com"
DIFF postman/postman-to-bruno/partial-import.spec.js:2 | "-issue at Circular Request"
```

## Saved responses without a status

Bruno keeps no status. Ours needs one, so it is 200 OK, with a note.

```text
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:28 | "+0 example 0 status = 200"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:28 | "+0 example 0 statusText = OK"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:28 | "+0 example 1 status = 200"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:28 | "+0 example 1 statusText = OK"
```

## Names of variables

Bruno turns every letter outside `A-Z a-z 0-9 _ . -` into `_`, and `{{api key}}` in a request no longer finds its variable. Ours keeps the name.

```text
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:30 | "+ vars 1 name = api key"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:30 | "- vars 1 name = api_key"
```

## Parameters in the address of a GraphQL request, version 3

Bruno makes rows of them. Ours leaves them in the address, where the screen reads them when the request opens.

```text
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 0 enabled = true"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 0 name = debug"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 0 type = query"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 0 value = true"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 1 enabled = true"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 1 name = flag"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:56 | "-0 params 1 type = query"
```

## Saved responses of a GraphQL request, version 3

Bruno leaves them out. Ours has a place for them.

```text
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:62 | "+0 example 0 format = text"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:62 | "+0 example 0 method = POST"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:62 | "+0 example 0 name = eg 1"
DIFF postman/postman-v3-to-bruno/postman-v3-to-bruno.spec.js:62 | "+0 example 0 status = 200"
```
