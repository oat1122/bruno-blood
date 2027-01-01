# Modules that turned scripts load

What the rules in this folder write, and what the module behind it has to do. D9 builds the libraries, D5 the schemas,
D8 requests and cookies. Names, arguments and results are fixed here: changing one means changing `modules.blood` too.

- A module is loaded at the top of the file: `local hash = require("hash")`. If the script uses the name itself, it is
  `local hash_lib = require("hash")`.
- A text is its bytes. There is no `Buffer`: `Buffer.from(x)` and `.toString("utf8")` fall away, `.length` is `#x`.
- Wrong arguments raise an error with a text that a person understands. A missing optional argument is `nil`.
- Where Bruno or Postman take a callback, it is the last argument and gets `(error, result)`. `error` is `nil` or a table
  with `message`. It is called before the function returns. Without a callback the error is raised as a text: a turned `catch`
  gets a `js.Error` made of it, which seven tests of Bruno ask for with `instanceof Error`.
- Lists start at 1. Results that come from JSON use `null` of `script.value` for null.
- A library that needs something of `js`, as `bru.cookies` needs `js.Date`, takes the global `jsHost`. `require("js")` is for scripts:
  from there on the whole run reads fields and long numbers as JavaScript does. A library that asks for it gets an error, so that a
  handwritten script never changes unnoticed. `jsHost` is only in the template for scripts that use `js`. `runner.pipeline` has to
  choose that one for scripts with such a library, as `touched.blood` does for `bru.cookies`.
- A function of a library that writes a table of a script as JSON, as `bru.setVar` does, has to be named in `ported/leaving.blood`.
  Else a date of a turned script arrives there as `{}`, and `undefined` as null. `json.encode` in the Lua of a library is covered.
- *Seen* counts calls in the samples: 1,428 scripts of `compat/references`, `packages/bruno-tests`, `e2e/tests` and the Postman
  collections.

## D9

### `hash`

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `hash.md5(text[, format])`, also `sha1` `sha224` `sha256` `sha384` `sha512` | The digest | `CryptoJS.SHA256(x).toString()`, `crypto.createHash("sha256").update(x).digest("hex")` | 7 |
| `hash.hmac_md5(text, key[, format])`, also `hmac_sha1` … `hmac_sha512` | The keyed digest. The text comes first | `CryptoJS.HmacSHA256(x, key)`, `crypto.createHmac("sha256", key).update(x).digest("hex")` | 1 |

`format` is `"base64"` (with padding) or `"raw"` (the bytes). Without it the result is hex in small letters.

```lua
hash.sha256("a")                          -- "ca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb"
hash.hmac_sha256("a", "key", "base64")
hash.hmac_sha256("a", hash.sha256("b", "raw"))   -- a digest as the key of another
```

### `aes`

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `aes.encrypt(text, passphrase)` | Base64 that starts with `Salted__` and 8 random bytes | `CryptoJS.AES.encrypt(x, "secret").toString()` | 1 |
| `aes.decrypt(text, passphrase)` | The bytes, empty when the passphrase is wrong | `CryptoJS.AES.decrypt(x, "secret").toString(CryptoJS.enc.Utf8)` | 1 |

This is what `openssl enc -aes-256-cbc -md md5` writes: AES-256-CBC with PKCS 7, key and IV from the passphrase and the
salt by one round of MD5 (`EVP_BytesToKey`). Keys, IVs, modes and paddings of one's own are issues.

### `base64`, `hex`, `random`, `uuid`

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `base64.encode(text[, "url"])` | Base64 with padding. With `"url"`: the URL alphabet, no padding | `Buffer.from(x).toString("base64")` | 1 |
| `base64.decode(text)` | The bytes. Takes both alphabets, padding or not, skips spaces and line ends | `Buffer.from(x, "base64")`, `CryptoJS.enc.Base64.parse(x)` | 2 |
| `hex.encode(text)`, `hex.decode(text)` | Hex in small letters, the bytes of it | `Buffer.from(x).toString("hex")`, `Buffer.from(x, "hex")` | 2 |
| `random.bytes(count)` | Bytes from the secure source of the system | `crypto.randomBytes(16)` | 5 |
| `uuid.v4()` | `"9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d"` | `require("uuid").v4()`, `crypto.randomUUID()` | 3 |
| `uuid.nanoid([size])` | 21 (or `size`) random characters of `A-Za-z0-9_-` | `nanoid()` | 1 |

`atob` and `btoa` are `js.atob` and `js.btoa`: they exist already.

### `jwt`

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `jwt.sign(payload, key[, options][, callback])` | The token | `jsonwebtoken.sign` | 18 |
| `jwt.verify(token, key[, options][, callback])` | The payload as a table | `jsonwebtoken.verify` | 22 |
| `jwt.decode(token)` | The payload without a check, `nil` if it is no token | `jsonwebtoken.decode` | 1 |

The names of the options are those of `jsonwebtoken`. Used are `algorithm` and `algorithms` (only `HS256`), `expiresIn` (a number
of seconds or `"10m"`, `"1h"`, `"2d"`) and `ignoreExpiration`. `sign` adds `iat`, and `exp` with `expiresIn`. An unknown option or
algorithm is an error, never ignored. All uses stand in seven files of the original,
`e2e/tests/scripting/inbuilt-libraries/jsonwebtoken/fixtures/collection`. They ask for these messages:

| Case | The message has |
|---|---|
| Another key | exactly `invalid signature` |
| No token | `jwt malformed` |
| The token has an algorithm that `algorithms` does not list | `invalid algorithm` |
| `verify` without a key | `key must be provided` |
| `sign` without a key | `private key must have a value` |
| `expiresIn = "not-a-time"` | `expiresIn` |
| `algorithm = "FOO256"` | `algorithm` |

```lua
local token = jwt.sign({ sub = "u1" }, bru.getEnvVar("secret"), { algorithm = "HS256", expiresIn = "10m" })
jwt.verify(token, "key", function(err, payload) print(payload.sub) end)
```

### `xml`

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `xml.parse(text[, options][, callback])` | A table in the shape of `xml2js` | `xml2js.parseString`, `parseStringPromise`, `xml2Json` of Postman | 3 |

`<a id="1"><b>x</b><b>y</b></a>` gives `{ a = { ["$"] = { id = "1" }, b = {"x", "y"} } }`: every child is a list, attributes are in
`$`, a text beside attributes or children is in `_`. Options: `explicitArray = false` makes a list only where a name repeats,
`trim = true` cuts spaces around texts. `xml2Json(x)` is `xml.parse(x, { explicitArray = false, trim = true })`.
An unknown option is an error. No DTD, no entities from outside.

### `date`, `path`, `query`, `lodash`

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `date.format([pattern])` | The time of now in the letters of moment: `YYYY YY MM M MMMM MMM DD D dddd ddd HH H hh h mm m ss s SSS A a Z ZZ X x`, `[text]` as it is. Without a pattern `YYYY-MM-DDTHH:mm:ssZ` | `moment().format("YYYY-MM-DD")` | 2 |
| `path.join(…)`, `path.basename(path[, ending])`, `path.dirname(path)`, `path.extname(path)` | As in Node, with `/`. `extname(".gitignore")` is empty | `require("path")` | 9 |
| `query.parse(text[, between[, equals]])` | A table of texts. A name that repeats has a list. `query.parse("a:1;b:2", ";", ":")` | `querystring.parse`, `qs.parse` | 2 |
| `query.write(table[, between[, equals]])` | `a=1&b=x%20y` in the order of the table. A list repeats its name | `querystring.stringify`, `qs.stringify` | 3 |
| `lodash.chunk(list, size)` | Lists of up to `size` items | `_.chunk` | 2 |
| `lodash.capitalize(text)` | The first letter large, all others small | `_.capitalize` | 1 |

`date.format` shows local time, as `js.Date` does.
`moment().unix()`, `.valueOf()` and `.toISOString()` need no module. 44 functions of lodash are written with `js` or plain Lua
(`lodash.blood`, end of `modules.blood`).

### `require` of a local file

`require("lib/sign")` finds `lib/sign.lua` from the collection root (matching Bruno's request, folder and collection scripts;
a name that collides with a built-in library such as `hash` is written `"hash.lua"`). Inside a module file turned by
`turn_file`, `require("./constants")` and `require("../shared")` stay relative to that module file. The file ends with `return`.
It runs once per run of a script, and `req`, `res`, `bru` in it are those of the script. A path that leaves the collection
is refused.

## D5

| Function | Result | Turned from | Seen |
|---|---|---|---|
| `schema.validate(value, schema[, options])` | `true` or `false`. Sets `schema.errors` and `schema.error` | `ajv.validate(schema, value)`, `tv4.validate(value, schema)` | 2 |
| `schema.compile(schema[, options])` | A check to call: `check(value)`. It sets `check.errors` | `ajv.compile(schema)` | 2 |
| `schema.errors` | All errors of the last check, `nil` when there were none | `ajv.errors` | 0 |
| `schema.error` | The first of them, or `nil` | `tv4.error` | 2 |
| `expect(value).to.have.jsonSchema(schema[, options])` | An assertion, also with `Not` | Bruno's own assertion, `pm.response.to.have.jsonSchema` | 76 |

An error has `message`, `instancePath` (`/items/0/id`), `schemaPath` and `keyword`, as in Ajv, and `dataPath` with the text of
`instancePath`, as in tv4. Every check lists all errors. Options: `coerceTypes`, `useDefaults`, `removeAdditional`, `validateFormats`,
`strict` (`strict = false` allows unknown keywords; default strict mode rejects them). `jsonSchema` also accepts `allErrors`.
Formats in use: `date-time date time duration email hostname ipv4 ipv6 uri uri-reference uri-template uuid json-pointer regex byte int32 int64 float double`.
`pattern` and the names in `patternProperties` are patterns of JavaScript with the flag `u`: `script.ported.pattern` reads them.
A schema that is wrong raises an error that starts with `JSON schema compile error`: two tests of Bruno compare that.

```lua
local check = schema.compile({ type = "object", required = {"id"} })
expect(check(res.body)).to.be.True()
expect(res.body).to.have.jsonSchema({ type = "object", required = {"id"} })
```

## D8

### `bru.sendRequest`

| Form | Turned from | Seen |
|---|---|---|
| `bru.sendRequest(config[, callback])` | `bru.sendRequest`, `axios(config)`, `axios.post(url, data, config)`, `pm.sendRequest` | 130 |
| `bru.sendRequest(url[, callback])` | the same with a text | |
| `bru.sendRequest(config, options[, callback])` | `pm.sendRequest` with a configuration that is not written out in the call | |

It answers before the next line runs, so `await` is gone. `.then()` is `js.method(js.async(bru.sendRequest)(…), "then", …)`.

- `config`: `url`, `method` (GET), `headers` (a table), `data`, `params`, `auth` (`{ username, password }`), `timeout`,
  `maxRedirects`, `validateStatus`.
  `data` as a table is written as JSON, or as the `Content-Type` says: `application/x-www-form-urlencoded`, `multipart/form-data`.
- `validateStatus` is `false` (every status is an answer) or a function `(status)` that gives true for an answer. Without it a status
  of 400 or more is an error, as in Bruno. Scripts of Postman always say `validateStatus = false`.
- The answer: `status`, `statusText`, `headers` (a table with names in small letters), `data` (JSON is decoded), `text` (the body as
  it came), `duration` (milliseconds), `size` (bytes).
- An error is a table with `message` and `code`, and with `status`, `statusText`, `headers`, `data`, `response` if the server answered.
  `error` is `nil` when there was none. Without a callback the same table is raised: scripts read `err.response` in `catch`.
- `options` belongs over `config`: `bru.sendRequest(login, { validateStatus = false }, function(err, response) … end)`. Then `config` can
  still have the shape of Postman: `header` for `headers` (a table, a list of `{ key, value }` or of `"Name: value"`, or one text), and
  `body = { mode, raw, urlencoded, formdata, graphql, file }`.

```lua
bru.sendRequest({ url = "http://localhost:5000", validateStatus = false }, function(err, response)
  bru.setEnvVar("token", response.data.token)
end)
```

### `bru.runRequest`

`bru.runRequest(path)` gives the same answer. `status` is `"skipped"` if the request was skipped. Seen: 7.

### `bru.cookies`

The functions of `req.headerList`, for the cookies of the URL of the request: `get one has all idx count indexOf find filter each map
reduce toObject toString add upsert remove clear`. Positions start at 1, `indexOf` gives -1 for nothing. `add`, `upsert`, `remove` and
`clear` take a callback `(error)` as their last argument. Seen: 65.

A cookie is a table with `key` **and** `name` (the same text: Bruno says `key`, Postman `name`), `value`, `domain`, `path`, `secure`,
`httpOnly`, `expires` (as `js.Date`). A script may give a cookie with either name.

`bru.cookies.jar()` has, each with an optional callback `(error, result)` at the end:

| Function | Result | In Postman | Seen |
|---|---|---|---|
| `getCookie(url, name)` | The cookie, or `nil` | `get`, which gives the value | 3 |
| `getCookies(url)` | A list of cookies | `getAll` | 3 |
| `setCookie(url, name, value)`, `setCookie(url, cookie)` | - | `set` | 7 |
| `setCookies(url, cookies)` | - | - | 0 |
| `hasCookie(url, name)` | `true` or `false` | - | 1 |
| `deleteCookie(url, name)` | - | `unset` | 3 |
| `deleteCookies(url)` | - | `clear(url)` | 3 |
| `clear()` | - | - | 0 |

## Made-up values

`faker.person.firstName()` becomes `bru.interpolate("{{$randomFirstName}}")`, so `bru.interpolate` has to know the dynamic values:
`UUID FirstName LastName FullName JobTitle Email UserName Password Url IP PhoneNumber CompanyName City Country StreetAddress LoremWord
LoremWords LoremSentence LoremParagraph`, each behind `$random`. Scripts of Postman use the others as well
(`pm.variables.replaceIn("{{$randomInt}}")`, `$guid`, `$timestamp`, `$isoTimestamp`).

## Not here

Each of these is an issue that names the function. The number says how often the samples have it.

| What | Seen | Instead |
|---|---|---|
| `cheerio`, `$(…)` | 4 | `string.match`, or `xml` |
| `crypto.subtle`, `getRandomValues`, `createCipheriv`, `pbkdf2Sync`, `scryptSync`, `getHashes`, `getCiphers` | 21 | - |
| `Buffer.alloc`, `isBuffer`, `subarray`, `Uint8Array`, `TextEncoder`, `TextDecoder` | 20 | `string` |
| `process.*` besides `process.env.NAME` | 11 | `bru.getProcessEnv` |
| `path.resolve`, `parse`, `format` | 2 | - |
| `faker` with arguments, and functions that no dynamic value has | 2 | `bru.interpolate("{{$randomWord}}")` |
| `fetch`, `Request`, `Response`, `Headers`, `FormData`, `Blob`, `AbortController`, `node-fetch`, `form-data` | 12 | `bru.sendRequest` |
| `Event`, `EventTarget`, `CustomEvent`, `Intl`, `queueMicrotask`, `setImmediate` | 28 | - |
| `fs`, `os`, `net`, `stream`, `util`, `zlib` and other modules of Node, `__dirname`, `__filename` | 19 | `bru.cwd()` |
| `moment(value)`, `.add()`, `.diff()`, `dayjs`, `date-fns`, `luxon` | 0 | `js.Date` |
| `jose`, `csv-parse`, `postman-collection`, `@team/package`, packages of one's own | 7 | `jwt`, or a file of the collection |
| `_.get`, `_.isEmpty`, `_.isEqual`, `_.sortBy`, `_.sample`, `_.pick`, `_.omit`, `_.merge`, `_.groupBy`, `_.sumBy` | 0 | a line of Lua. First candidates if real scripts ask for them |
