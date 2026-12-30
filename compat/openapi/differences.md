# Recorded OpenAPI and Swagger results

Run `sh compat/openapi.sh` in the workspace. The comparison uses the same collection, request, example, body and sign-in fields as Postman. It also checks tags, request sequence numbers, the full JavaScript text and each server environment. The two sides use the model's separate query and path lists, preserving order within each. Missing `encodeUrl` means true. OAuth's header placement is `BasicHeader`, and its unused query key defaults to `access_token`.

Generated IDs and Bruno's optional `.bru` filename are outside the collection model. The disk adapter assigns safe `.api` paths. The test decodes the recorder's `$undefined` and cyclic example markers. The staged adapter passes the extra YAML and sync options from the recordings to the same reader.

Each line below must appear exactly once. The minus sign identifies Bruno's value and the plus sign identifies ours.

## Unsupported version

The file declares `openapi: 2.0`. The reader accepts `swagger: 2.0` and OpenAPI 3.x.

```
DIFF e2e/tests/import/openapi/fixtures/openapi-invalid-version.yaml | "+refused"
```

## An example for the default response

The response has no numeric status. Bruno represents that as null. The model has a required unsigned status, so we use zero with empty status text.

```
DIFF e2e/tests/import/openapi/fixtures/openapi-simple.json | "+2 example 0 status = 0"
```

## Shared JavaScript objects in the Swagger tests

In `swagger2-circular-references.spec.js`, the body schema is a shallow spread of `folder`. Its properties and `definitions.Folder.properties` are the same JavaScript object. The two recorded JSON inputs contain two separate copies and no marker for their shared identity. In calls 9 and 10 the paths precede the definitions. The first recursive reference in the second copy therefore sees an empty placeholder. The generated array is empty where Bruno, given the shared object in memory, produces one empty object. Merging equal-looking JSON objects would incorrectly combine unrelated schemas.

```
DIFF swagger2-circular-references.spec.js.jsonl:10 | "+0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": []\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:10 | "+0 example 0 answer content = {\n  \"name\": \"\",\n  \"children\": []\n}"
DIFF swagger2-circular-references.spec.js.jsonl:10 | "+0 example 0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": []\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:10 | "-0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": [\n        {}\n      ]\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:10 | "-0 example 0 answer content = {\n  \"name\": \"\",\n  \"children\": [\n    {}\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:10 | "-0 example 0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": [\n        {}\n      ]\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:9 | "+0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": []\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:9 | "+0 example 0 answer content = {\n  \"name\": \"\",\n  \"children\": []\n}"
DIFF swagger2-circular-references.spec.js.jsonl:9 | "+0 example 0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": []\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:9 | "-0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": [\n        {}\n      ]\n    }\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:9 | "-0 example 0 answer content = {\n  \"name\": \"\",\n  \"children\": [\n    {}\n  ]\n}"
DIFF swagger2-circular-references.spec.js.jsonl:9 | "-0 example 0 content = {\n  \"name\": \"\",\n  \"children\": [\n    {\n      \"name\": \"\",\n      \"children\": [\n        {}\n      ]\n    }\n  ]\n}"
```
