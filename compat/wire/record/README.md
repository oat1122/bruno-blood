# Recording Wire Goldens on Colab (Original Bruno CLI @ `820a6da8d`)

Run these commands **only on a disposable Linux Colab runtime** with Node 24. Never run Bruno's JavaScript on the Mac.

## 1. Check out and build Bruno CLI at commit `820a6da8d`

```bash
git clone --filter=blob:none --no-checkout https://github.com/usebruno/bruno.git /content/bruno-wire
git -C /content/bruno-wire fetch --depth 1 origin 820a6da8d5fb4456e1c7e4a547fbc0342f8bfb8f
git -C /content/bruno-wire checkout 820a6da8d5fb4456e1c7e4a547fbc0342f8bfb8f

cd /content/bruno-wire
npm ci --ignore-scripts
npm run build:schema-types
npm run build:bruno-query
npm run build:bruno-common
npm run build:bruno-requests
npm run build:bruno-filestore
npm run build:bruno-io
npm run build:bruno-converters
npm run sandbox:bundle-libraries --workspace=packages/bruno-js
```

## 2. Syntax-check and run the recorder

Leave localhost ports `18081` and `18082` free (used by the literal-URL cases `05-auth/apikey-query-literal.bru`, `05-auth/apikey-query-existing.bru`, and `05-auth/url-userinfo.bru`).

```bash
cd /content/w/bruno-blood-wire
node --check compat/wire/record/server.cjs
node --check compat/wire/record/run.cjs
node compat/wire/record/run.cjs /content/bruno-wire compat/wire/cases /content/wire-goldens
```

## 3. Inspect and copy the recorded goldens back

Inspect `/content/wire-goldens/manifest.json` (verify `failed: []` and `recorded === total`), review the captured `.wire` files, then copy them into `compat/wire/goldens/` in the repository (replacing the three hand-written starter goldens). Do **not** copy `/content/bruno-wire` or `node_modules`.

```bash
tar -czf /content/wire-goldens.tgz -C /content/wire-goldens .
# On the Mac:
# colab download -s "${COLAB_SESSION:-blood}" /content/wire-goldens.tgz build/colab/wire-goldens.tgz
# tar -xzf build/colab/wire-goldens.tgz -C compat/wire/goldens
# sh compat/wire.sh
```
