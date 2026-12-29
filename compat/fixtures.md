# Testbench request inventory

Paths start at `packages/bruno-tests/` in `820a6da8d`. Each request appears once, including companion collections.
Intent assumes all listed prerequisites, including the host and Prod name used by the main collection in `.github/actions/tests/run-cli-tests/action.yml`.
Offline predicts a run with the original endpoints and no external network. Both columns are static expectations, separate from the generator's local substitutions.
Use Local with host and localhost pointing at the HTTP testbench on port 8081, ordered execution and developer mode.
Use the safe-mode collection's own Prod environment (loopback) and safe runtime there. The onFail port stays closed.
No external services, OAuth sessions or Keycloak realm are assumed. External targets are listed for identification only.
Pass means the fixture checks should hold, including expected HTTP errors. Prod literals check the production host or environment name.
The login column lists route requirements. Basic, bearer and cookie use testbench data. Inherited headers alone do not require login.
Dependencies include direct imports, collection-relative files and sibling paths. Node built-ins and bundled modules are included.
Keycloak auth and token are siblings of userinfo. OAuth rows with no request URL describe token acquisition only.

| Request | Method and server route | Module, file or prerequisite | Network | Login | Intent | Offline |
|---|---|---|---|---|---|---|
| `collection/asserts/test-assert-combinations.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/auth/basic/via auth/Basic Auth 200.bru` | `POST /api/auth/basic/protected` | — | loopback | basic | pass | pass |
| `collection/auth/basic/via auth/Basic Auth 401.bru` | `POST /api/auth/basic/protected` | — | loopback | basic | pass (401) | pass (401) |
| `collection/auth/basic/via script/Basic Auth 200.bru` | `POST /api/auth/basic/protected` | btoa | loopback | basic | pass | pass |
| `collection/auth/basic/via script/Basic Auth 401.bru` | `POST /api/auth/basic/protected` | btoa | loopback | basic | pass (401) | pass (401) |
| `collection/auth/bearer/via auth/Bearer Auth 200.bru` | `GET /api/auth/bearer/protected` | — | loopback | bearer | pass | pass |
| `collection/auth/bearer/via auth/Bearer Auth undefined.bru` | `GET /api/auth/bearer/protected` | — | loopback | bearer | pass (401) | pass (401) |
| `collection/auth/bearer/via headers/Bearer Auth 200.bru` | `GET /api/auth/bearer/protected` | — | loopback | bearer | pass | pass |
| `collection/auth/cookie/Check.bru` | `GET /api/auth/cookie/protected` | — | loopback | cookie after Login | pass | pass |
| `collection/auth/cookie/Login.bru` | `POST /api/auth/cookie/login` | — | loopback | cookie | pass | pass |
| `collection/auth/digest/Digest Auth 200.bru` | `GET www.httpfaker.org/api/auth/digest/auth/{user}/{password}` | — | external | digest | pass | fail (offline) |
| `collection/auth/digest/Digest Auth 401.bru` | `GET www.httpfaker.org/api/auth/digest/auth/{user}/{password}` | — | external | digest | pass (401) | fail (offline) |
| `collection/auth/inherit auth/inherit Bearer Auth 200.bru` | `GET /api/auth/bearer/protected` | — | loopback | bearer | pass | pass |
| `collection/echo/echo bom json.bru` | `GET /api/echo/bom-json-test` | — | loopback | — | pass | pass |
| `collection/echo/echo default request headers.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/echo/echo form-url-encoded.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/echo/echo headers.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/echo/echo json.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/echo/echo multipart scripting.bru` | `POST echo.usebruno.com/` | form-data | external | — | pass | fail (offline) |
| `collection/echo/echo multipart.bru` | `POST echo.usebruno.com/` | bruno.png | external | — | pass | fail (offline) |
| `collection/echo/echo numbers.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/echo/echo plaintext.bru` | `POST /api/echo/text` | — | loopback | — | pass | pass |
| `collection/echo/echo xml parsed(self closing tags).bru` | `POST /api/echo/xml-parsed` | — | loopback | — | pass | pass |
| `collection/echo/echo xml parsed.bru` | `POST /api/echo/xml-parsed` | — | loopback | — | pass | fail (string, not array) |
| `collection/echo/echo xml raw.bru` | `POST /api/echo/xml-raw` | — | loopback | — | pass | pass |
| `collection/echo/multiline/echo binary.bru` | `POST echo.usebruno.com/` | bruno.png | external | — | pass | fail (offline) |
| `collection/echo/test echo any.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/echo/test echo-any json.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/file-binary/binary-upload-json.bru` | `POST /api/file-binary/binary-upload-json` | file.json | loopback | — | pass | pass |
| `collection/file-binary/binary-upload-octet-stream.bru` | `POST /api/file-binary/binary-upload-octet-stream` | file.txt | loopback | — | pass | pass |
| `collection/graphql/mutation.bru` | `POST /api/graphql` | — | loopback | — | pass | pass |
| `collection/graphql/spacex.bru` | `POST /api/graphql` | — | loopback | — | pass | pass |
| `collection/graphql/variable-interpolation.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/multipart/content-types-mixed-interpolation.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/multipart/multipart-mixed-form-data-file.bru` | `POST echo.usebruno.com/` | bruno.png | external | — | pass | fail (offline) |
| `collection/multipart/multipart-mixed-form-data-parse.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/ping.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/preview/html/bruno.bru` | `GET www.usebruno.com` | — | external | — | pass | fail (offline) |
| `collection/preview/image/bruno.bru` | `GET www.usebruno.com/favicon.ico` | — | external | — | pass | fail (offline) |
| `collection/redirects/Disable Redirect.bru` | `GET /redirect-to-ping` | — | loopback | — | pass (302) | pass |
| `collection/redirects/Test Multipart Redirect Consumed FormData.bru` | `POST /api/redirect/multipart-redirect-source → /api/redirect/multipart-redirect-target` | — | loopback | — | pass | pass |
| `collection/redirects/Test Multipart Redirect Multiple Fields.bru` | `POST /api/redirect/multipart-redirect-source → /api/redirect/multipart-redirect-target` | — | loopback | — | pass | pass |
| `collection/redirects/Test Multipart Redirect.bru` | `POST /api/redirect/multipart-redirect-source → /api/redirect/multipart-redirect-target` | — | loopback | — | pass | pass |
| `collection/redirects/Test Redirect.bru` | `GET /redirect-to-ping → /ping` | — | loopback | — | pass | pass |
| `collection/request-setting/follow-redirect.bru` | `GET /api/redirect/3` | — | loopback | — | pass (302) | pass |
| `collection/request-setting/max-redirect.bru` | `GET /api/redirect/3 → 2 → 1 → /api/redirect/anything` | — | loopback | — | pass | pass |
| `collection/response-parsing/test JSON false response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON null response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON number response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON string response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON string with quotes response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON true response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test JSON unsafe-int response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test binary response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test html response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test image response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test invalid JSON response with formatting.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test plain text response with formatting.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test plain text response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test plain text utf16 response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test plain text utf16-be with BOM response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test plain text utf16-le with BOM response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test plain text utf8 with BOM response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-parsing/test xml response.bru` | `POST www.httpfaker.org/api/echo/custom` | — | external | — | pass | fail (offline) |
| `collection/response-time/delayed-body.bru` | `GET /api/wait-for/body?time=1000` | — | loopback | — | pass | pass |
| `collection/response-time/delayed-headers.bru` | `GET /api/wait-for/headers?time=1000` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/Redirect Cookie Save.bru` | `GET /api/mix?s=302&c=foo:bar&r=http://127.0.0.1:8081/query` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/clear.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/clearScope.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/crossDomainIsolation.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/deleteCookie.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/deleteCookies.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/directGet.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/directIteration.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/directReadMethods.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/directWrite.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/getCookie.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/getCookies.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/hasCookie.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/setCookie.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/cookies/setCookieHeader.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/cookies/setCookies.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/deleteAllCollectionVars.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/deleteAllEnvVars.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/bru/deleteAllGlobalEnvVars.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/deleteCollectionVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/deleteEnvVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/deleteGlobalEnvVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getAllCollectionVars.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getAllEnvVars.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getAllGlobalEnvVars.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getAllVars.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getCollectionName.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getCollectionVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getEnvName.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/bru/getEnvVar.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/bru/getFolderVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getProcessEnv.bru` | `GET /ping` | PROC_ENV_VAR=woof | loopback | — | pass | pass |
| `collection/scripting/api/bru/getRequestVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/getVar.bru` | `GET /ping` | after setVar | loopback | — | pass | pass |
| `collection/scripting/api/bru/hasCollectionVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/interpolate.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/bru/isSafeMode.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/runRequest-1.bru` | `POST echo.usebruno.com/` | runRequest-2 | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/runRequest-2.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/runRequest.bru` | `POST /api/echo/json + GET /ping ×3` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/runner/1.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/runner/2.bru` | `none (skipRequest)` | — | none | — | skip | skip by design |
| `collection/scripting/api/bru/runner/3.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/send-request/get-url-string.bru` | `POST echo.usebruno.com/ + GET testbench-sanity.usebruno.com/ping` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/send-request/usage-patterns.bru` | `POST echo.usebruno.com/ + /invalid` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/bru/setCollectionVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/setEnvVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/setGlobalEnvVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/bru/setVar.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/deleteHeader.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/deleteHeaders.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getBody.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getHeader.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getHeaders.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getHost.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/req/getMethod.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getName.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getPath.bru` | `GET /api/users/123` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getPathParams.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getQueryString.bru` | `GET /ping?page=1&limit=10&sort=desc` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getTags.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/getUrl.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/req/headerList/add.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/assimilate.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/case-insensitive-write.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/case-insensitive.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/clear.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/context-binding.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/disabled-headers.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/iteration-methods.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/populate.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/read-methods.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/remove.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/search-methods.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/headerList/transform-methods.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/setBody.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/setBody/form-urlencoded/array body.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/req/setBody/form-urlencoded/content-type via setHeader.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/req/setBody/form-urlencoded/object body.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/req/setBody/form-urlencoded/string body.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/req/setHeader.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/setHeaders.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/setMethod.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/setUrl.bru` | `GET testbench-sanity.usebruno.com/ping` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/req/tags/nested/deep/dedupes-tag-shared-with-folder.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/req/tags/nested/deep/inherits-folder-tags-without-own.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getBody.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getHeader.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getHeaders.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getResponseTime.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getSize.bru` | `GET www.httpfaker.org/api/random/json?size=1mb` | — | external | — | pass | fail (offline) |
| `collection/scripting/api/res/getStatus.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getStatusText.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/getUrl.bru` | `GET /ping` | — | loopback | — | pass | fail (Prod literal) |
| `collection/scripting/api/res/headerList/case-insensitive.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/headerList/iteration-methods.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/headerList/read-methods.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/headerList/search-methods.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/headerList/transform-methods.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/jsonBody.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/jsonSchema.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/array.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/boolean.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/isJson after setBody.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/null.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/number.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/object.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/string.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/api/res/setBody/undefined.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/inbuilt modules/axios/axios-pre-req-script.bru` | `POST testbench-sanity.usebruno.com/api/echo/json ×2` | axios | external | — | pass | fail (offline) |
| `collection/scripting/inbuilt modules/cheerio/cheerio.bru` | `POST echo.usebruno.com/` | cheerio | external | — | pass | fail (offline) |
| `collection/scripting/inbuilt modules/crypto-js/crypto-js-pre-request-script.bru` | `GET /ping` | crypto-js | loopback | — | pass | pass |
| `collection/scripting/inbuilt modules/crypto-utils/getRandomValues.bru` | `POST echo.usebruno.com/` | ./scripting/inbuilt modules/utils.js | external | — | pass | fail (offline) |
| `collection/scripting/inbuilt modules/crypto-utils/randomBytes.bru` | `POST echo.usebruno.com/` | ./scripting/inbuilt modules/utils.js | external | — | pass | fail (offline) |
| `collection/scripting/inbuilt modules/nanoid/nanoid.bru` | `GET /ping` | nanoid | loopback | — | pass | pass |
| `collection/scripting/inbuilt modules/tv4/tv4.bru` | `POST /api/echo/json` | tv4 | loopback | — | pass | pass |
| `collection/scripting/inbuilt modules/uuid/uuid.bru` | `GET /ping` | uuid | loopback | — | pass | pass |
| `collection/scripting/inbuilt modules/xml2js/xml2js.bru` | `GET /ping` | xml2js | loopback | — | pass | pass |
| `collection/scripting/js/data types - request vars.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/js/data types.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/scripting/js/folder-collection script-tests pre.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/scripting/js/folder-collection script-tests.bru` | `POST echo.usebruno.com/` | after folder-collection script-tests pre | external | — | pass | fail (offline) |
| `collection/scripting/js/setTimeout.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/local modules/additional context root.bru` | `POST /api/echo/json` | ../additional-context-root-lib, ../additional-context-root-lib/lib.js, @faker-js/faker (sibling) | loopback | — | pass | pass |
| `collection/scripting/local modules/invalid and valid module imports.bru` | `GET /ping` | ./lib/invalid (absent), ./lib/math, ./lib/constants.js | loopback | — | pass | pass |
| `collection/scripting/local modules/sum (without js extn).bru` | `POST /api/echo/json` | ./lib/math, ./lib/constants.js | loopback | — | pass | pass |
| `collection/scripting/local modules/sum.bru` | `POST /api/echo/json` | ./lib/math.js, ./lib/constants.js | loopback | — | pass | pass |
| `collection/scripting/node-builtins/buffer.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/encoding.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/events.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/fetch-api.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/intl.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/json.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-crypto.bru` | `GET /ping` | node:crypto | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-fs.bru` | `GET /ping` | node:fs, node:path, node:os, writable tmp | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-os.bru` | `GET /ping` | node:os | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-path.bru` | `GET /ping` | node:path | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-querystring.bru` | `GET /ping` | node:querystring | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-stream.bru` | `GET /ping` | node:stream | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-util.bru` | `GET /ping` | node:util | loopback | — | pass | pass |
| `collection/scripting/node-builtins/node-zlib.bru` | `GET /ping` | node:zlib | loopback | — | pass | pass |
| `collection/scripting/node-builtins/process.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/timers.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/url.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/node-builtins/web-crypto.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/scripting/npm modules/ajv.bru` | `POST /api/echo/json` | ajv | loopback | — | pass | pass |
| `collection/scripting/npm modules/external-lib-bru-req-res.bru` | `POST /api/echo/json` | external-lib-with-bru-req-res-objects, ../external-lib-with-bru-req-res-objects | loopback | — | pass | pass |
| `collection/scripting/npm modules/fakerjs.bru` | `POST /api/echo/json` | @faker-js/faker | loopback | — | pass | pass |
| `collection/scripting/npm modules/jose.bru` | `POST /api/echo/json` | jose | loopback | — | pass | pass |
| `collection/sse/sse finite stream.bru` | `GET /api/sse/finite` | — | loopback | — | pass | pass |
| `collection/string interpolation/env vars.bru` | `POST /api/echo/json` | — | loopback | — | pass | pass |
| `collection/string interpolation/missing values.bru` | `POST /api/echo/json?foo={{undefinedVar}}` | — | loopback | — | pass | pass |
| `collection/string interpolation/objects-arrays interpolation.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/string interpolation/process env vars.bru` | `POST /api/echo/json` | PROC_ENV_VAR=woof | loopback | — | pass | pass |
| `collection/string interpolation/runtime vars.bru` | `POST /api/echo/text` | — | loopback | — | pass | pass |
| `collection/url-serialization/Duplicate Keys.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/url-serialization/scheme.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `collection/variable-datatypes/form-urlencoded.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/variable-datatypes/multipart.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection/variable-datatypes/typed vars.bru` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `collection_level_oauth2/resource.bru` | `POST /api/auth/oauth2/authorization_code/resource` | — | loopback | authorization_code token | pass | fail (no token/login) |
| `collection_oauth2/auth/oauth2/authorization_code/github token with authorize.bru` | `OAuth github.com/login/oauth/{authorize,access_token}` | — | external | authorization_code | pass | fail (offline) |
| `collection_oauth2/auth/oauth2/authorization_code/google token with authorize.bru` | `OAuth accounts.google.com/o/oauth2/auth + oauth2/token` | — | external | authorization_code | pass | fail (offline) |
| `collection_oauth2/auth/oauth2/authorization_code/resource.bru` | `POST /api/auth/oauth2/authorization_code/resource` | — | loopback | authorization_code token | pass | fail (no token/login) |
| `collection_oauth2/auth/oauth2/authorization_code/token with authorize.bru` | `OAuth /api/auth/oauth2/authorization_code/authorize + callback + token` | — | loopback | authorization_code | pass | fail (no token/login) |
| `collection_oauth2/auth/oauth2/client_credentials/resource.bru` | `GET /api/auth/oauth2/client_credentials/resource` | — | loopback | client_credentials token | pass | fail (no token/login) |
| `collection_oauth2/auth/oauth2/client_credentials/token.bru` | `OAuth /api/auth/oauth2/client_credentials/token` | — | loopback | client_credentials | pass | fail (no token/login) |
| `collection_oauth2/auth/oauth2/password_credentials/resource.bru` | `POST /api/auth/oauth2/password_credentials/resource` | — | loopback | password_credentials token | pass | fail (no token/login) |
| `collection_oauth2/auth/oauth2/password_credentials/token.bru` | `OAuth /api/auth/oauth2/password_credentials/token` | — | loopback | password_credentials | pass | fail (no token/login) |
| `keycloak-authorization_code/user_info_coll-auth.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo + auth + token` | Keycloak realm | loopback | authorization_code | pass | fail (no realm/token) |
| `keycloak-authorization_code/user_info_custom.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo` | Keycloak realm | loopback | authorization_code token | pass | fail (no realm/token) |
| `keycloak-authorization_code/user_info_request-auth.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo + auth + token` | Keycloak realm | loopback | authorization_code | pass | fail (no realm/token) |
| `keycloak-client-credentials/user_info_coll-auth.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo + token` | Keycloak realm | loopback | client-credentials | pass | fail (no realm/token) |
| `keycloak-client-credentials/user_info_custom.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo` | Keycloak realm | loopback | client-credentials token | pass | fail (no realm/token) |
| `keycloak-client-credentials/user_info_request-auth.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo + token` | Keycloak realm | loopback | client-credentials | pass | fail (no realm/token) |
| `keycloak-implicit/user_info_coll-auth.yml` | `GET /realms/bruno/protocol/openid-connect/userinfo + auth` | Keycloak realm | loopback | implicit | pass | fail (no realm/token) |
| `keycloak-implicit/user_info_custom.yml` | `GET /realms/bruno/protocol/openid-connect/userinfo` | Keycloak realm | loopback | implicit token | pass | fail (no realm/token) |
| `keycloak-implicit/user_info_request-auth.yml` | `GET /realms/bruno/protocol/openid-connect/userinfo + auth` | Keycloak realm | loopback | implicit | pass | fail (no realm/token) |
| `keycloak-password-credentials/user_info_coll-auth.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo + token` | Keycloak realm | loopback | password-credentials | pass | fail (no realm/token) |
| `keycloak-password-credentials/user_info_custom.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo` | Keycloak realm | loopback | password-credentials token | pass | fail (no realm/token) |
| `keycloak-password-credentials/user_info_request-auth.bru` | `GET /realms/bruno/protocol/openid-connect/userinfo + token` | Keycloak realm | loopback | password-credentials | pass | fail (no realm/token) |
| `safe-mode/filesystem-unavailable.bru` | `GET /ping` | fs must be denied | loopback | — | pass | pass |
| `safe-mode/isSafeMode-post-response.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `safe-mode/isSafeMode-pre-request.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `safe-mode/isSafeMode.bru` | `GET /ping` | — | loopback | — | pass | pass |
| `sandwich_exec/folder/request.bru` | `GET www.example.com` | — | external | — | pass | fail (offline) |
| `sequential_exec/folder/request.bru` | `GET www.example.com` | — | external | — | pass | fail (offline) |
| `workspaces/onfail/onfail-collection/onFail.yml` | `GET http://127.0.0.1:59999/nope` | — | loopback | — | fail | fail (closed port) |
| `yml-collection/response-time/delayed-body.yml` | `GET /api/wait-for/body?time=1000` | — | loopback | — | pass | pass |
| `yml-collection/response-time/delayed-headers.yml` | `GET /api/wait-for/headers?time=1000` | — | loopback | — | pass | pass |
| `yml-collection/variable-datatypes/form-urlencoded.yml` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `yml-collection/variable-datatypes/multipart.yml` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
| `yml-collection/variable-datatypes/typed-vars.yml` | `POST echo.usebruno.com/` | — | external | — | pass | fail (offline) |
