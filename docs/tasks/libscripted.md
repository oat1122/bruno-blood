# Task: the converter and the comparison catch up with the libraries

Branch `feat/lib-scripted`, made from `main`. You are its only writer. 
Yours: `compat/script/`, `tools/script.sh`, `pkg/convert/js/api/{words,sure,expect,response,assert,modules,loads,digests,schemas,bytes,lodash}.blood` with their tests, `LIBRARIES.md`, your rows of `docs/differences.md`. If the fix belongs elsewhere, make the smallest one there and say so.

Since the comparison ran, scripts got their libraries (`pkg/script/API.md`: `require("hash" | "aes" | "base64" | "hex" | "random" | "uuid" | "jwt" | "xml" | "date" | "path" | "query" | "lodash" | "schema")`, files of the collection) and more words of `expect` (`pkg/script/expect/API.md`).

## Must
1. The converter knows the new words with the meaning that Chai 4 gives them, plain and negated, in `expect`, `should` and `assert`: `extensible`, `sealed`, `frozen`, `change|increase|decrease` with `by`, `ownPropertyDescriptor`, `instanceof`, `arguments`, `containSubset` when the script loads chai-subset. What still has no equal stays an issue that says what to write instead. The hint of a word that now exists goes away.
2. The scripts of `compat/script/excluded.txt` that only waited for the libraries (crypto-js, crypto-utils, nanoid, uuid, tv4, ajv, xml2js, jsonSchema, node-crypto, node-path, node-querystring, web-crypto, local modules, buffer) take part: by hand in Lua and turned by machine, as the README of the folder tells. What stays out has its reason beside it.
3. Every difference that is found is decided from the original's code: our fault is fixed with a test, a difference on purpose is a row in `docs/differences.md`.
4. Counts before and after: files that turn without an issue in the 1,428 recorded scripts, requests that agree in `tools/script.sh`.

## Done when
`check --all-errors .`, lint of your files, `tools/blood.sh test pkg/convert/js --skip-tag slow` and `tools/script.sh` pass (the script ends with 0 when nothing differs that is not explained). Never run the whole suite.
Report: counts, what was fixed, what stays out and why, last lines of every command.
