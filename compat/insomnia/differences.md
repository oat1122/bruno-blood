# Recorded Insomnia results

Run `sh compat/insomnia.sh` in the workspace. The comparison uses the same lines as Postman and OpenAPI, and each environment with every variable. The two calls of the specs that only make environments get an export around what they were given.

Three things are said in two ways and are left out on both sides. Bruno numbers the requests of a folder only, and here a number is a place among folders and requests; the path of each line has that place too. A folder without a sign-in inherits, and a collection without one has none, where Bruno says nothing.

Each line below must appear exactly once. The minus sign identifies Bruno's value and the plus sign identifies ours.

## Descriptions

Bruno leaves out the description of a workspace, a folder and a request. Here it is the documentation.

```
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4-with-envs.json | "+ docs = Test collection for Insomnia v4 format with environments"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4-with-envs.json | "+0 docs = Fetch all users from the API"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "+ docs = Test collection for Insomnia v4 format"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "+0 docs = Authentication related endpoints"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "+0.0 docs = User authentication endpoint"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "+1 docs = Fetch all users from the API"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5.yaml | "+0.1 docs = Retrieve all users from the system"
DIFF e2e/tests/import/test-data/sample-insomnia.json | "+ docs = Sample Insomnia collection for testing"
DIFF e2e/tests/open-collection-modal/import/fixtures/import-files/sample-insomnia.json | "+ docs = Sample Insomnia collection for testing"
```

## Requests in a folder of version 4

Bruno lists each request in a folder twice, because it adds the requests of a folder when it makes the folder and once more when it fills it. Here a request is there once.

```
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 auth = none"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 body = json"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 content = {\n  \"username\": \"admin\",\n  \"password\": \"password123\"\n}"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 encodeUrl = true"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 headers 0 enabled = true"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 headers 0 name = Content-Type"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 headers 0 value = application/json"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 method = POST"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 name = Login User"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 type = http-request"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v4.json | "-0.1 url = {{baseUrl}}/api/auth/login"
DIFF insomnia-collection.spec.js.jsonl:1 | "-0.1 auth = none"
DIFF insomnia-collection.spec.js.jsonl:1 | "-0.1 encodeUrl = false"
DIFF insomnia-collection.spec.js.jsonl:1 | "-0.1 method = GET"
DIFF insomnia-collection.spec.js.jsonl:1 | "-0.1 name = Request1"
DIFF insomnia-collection.spec.js.jsonl:1 | "-0.1 type = http-request"
DIFF insomnia-collection.spec.js.jsonl:1 | "-0.1 url = https://testbench-sanity.usebruno.com/ping"
DIFF insomnia-collection.spec.js.jsonl:1 | "-1.1 auth = none"
DIFF insomnia-collection.spec.js.jsonl:1 | "-1.1 encodeUrl = true"
DIFF insomnia-collection.spec.js.jsonl:1 | "-1.1 method = GET"
DIFF insomnia-collection.spec.js.jsonl:1 | "-1.1 name = Request2"
DIFF insomnia-collection.spec.js.jsonl:1 | "-1.1 type = http-request"
DIFF insomnia-collection.spec.js.jsonl:1 | "-1.1 url = https://testbench-sanity.usebruno.com/ping"
```

## Dates in YAML

`2024-01-01` without quotes is a date for the YAML reader of Bruno. As a parameter it becomes the long text of that date in JavaScript, and as a value of an environment it is lost. Here it stays the text that is in the file. In the environment the values after it move by one place.

```
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+0 params 0 value = 2024-01-01"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 0 name = expiry_date"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 0 value = 2024-12-31"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 1 name = max_retries"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 1 value = 3"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 2 enabled = true"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 2 name = enabled"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 2 type = text"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "+environment 0 2 value = true"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "-0 params 0 value = Mon Jan 01 2024 00:00:00 GMT+0000 (Coordinated Universal Time)"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "-environment 0 0 name = max_retries"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "-environment 0 0 value = 3"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "-environment 0 1 name = enabled"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-dates.yaml | "-environment 0 1 value = true"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-unquoted-query-params.yaml | "+0 params 0 value = 2024-01-01"
DIFF e2e/tests/import/insomnia/fixtures/insomnia-v5-unquoted-query-params.yaml | "-0 params 0 value = Mon Jan 01 2024 00:00:00 GMT+0000 (Coordinated Universal Time)"
```
