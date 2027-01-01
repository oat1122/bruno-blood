# Task: signing in: tokens, inherited rules, certificates

Branch `feat/signin`, made from `main`. You are its only writer.
Yours: `apps/desktop/request/auth/`, `apps/desktop/request/http/access.blood`, `apps/desktop/response/signin/`, `apps/desktop/settings/proxy*.blood` and a new page for certificates, `pkg/request/auth/oauth2/`, `pkg/script/api/bru/` for the three functions, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 05:54 · U9 | OAuth controls | part | request/http/access:37 and response/signin/view offer Get, Clear, cancel and lifetime. No manual Refresh button or token and decoded JWT viewer. · `C/RequestPane/Auth/OAuth2/Oauth2TokenViewer/index.js:69` | **Loss:** Cannot explicitly refresh a token or inspect its decoded JWT.
| 05:53 · U9 | Twelve auth modes | part | request/http/access:14 shows the inherited scheme only. No read-only effective form naming the exact parent. request/http/tabs_tests:128. · `C/RequestPane/Auth/index.js:17` | **Loss:** Cannot inspect the exact parent and inherited sign-in fields in place.
| 04:84 · U13 | Proxy and client certificates | part | settings/proxy supports custom, system and PAC. Client identities only in collection/form, no app-wide list. · `E/store/preferences.js:33` | **Loss:** Cannot maintain an app-wide client certificate list.
| 05:29 · U4 | Completion | part | shell/assist:23 offers scopes, fake data, .env and script calls. No full OS environment or OAuth token catalogue. shell/completion_focus_tests:76. · `A/utils/codemirror/brunoVarInfo.js:178` | **Loss:** No completion catalogue for OS names and OAuth tokens.
| EX:17 · U13 | Inspect and refresh proxy settings | missing | settings/proxy:95 selects system or PAC. No system proxy details, PAC browse or manual refresh command. · `C/Preferences/ProxySettings/index.js:427` | **Loss:** Cannot inspect or refresh the system proxy or manually refresh PAC.

4. No client certificates for the whole app. They must be set again in each collection · `bruno-electron/src/store/preferences.js:33,518`, `ipc/network/cert-utils.js:224-227`, `bruno-app/src/components/Preferences/ClientCertSettings/index.js` · `certificates` in `apps/desktop/settings`: nothing. Only `apps/desktop/collection/form.blood` and CLI `--client-cert-config` · no row · middle (rows X4)
11. Scripts lack `req.onFail`, `bru.getOauth2CredentialVar`, `bru.resetOauth2Credential`. `{{$oauth2.<id>.<field>}}` stays as text · `bruno-js/src/bruno-request.js:418`, `bruno-js/src/bru.js:664,676`, `bruno-electron/src/ipc/network/index.js:633,1144` · each name in `pkg/script/{api,expect,js,value}`: nothing · rows 334, 335. `resetOauth2Credential`: no row · middle (rows E30, S3, X10)

## Decided
1. The page of OAuth 2.0 shows the token that is kept: when it ends, what it may do, and what is inside a JWT (decoded, never checked, and saying so), masked until asked for. "Renew now" uses the refresh token.
2. A request that inherits shows whose rule it is, with its fields read only and a button that goes there.
3. Client certificates for the whole app: a list in the settings (host, kind PEM or PFX, files, passphrase in the Keychain). That of the collection comes first. The command line and the load test keep their own rules; say which.
4. `bru.getOauth2CredentialVar`, `bru.resetOauth2Credential` and `{{$oauth2.<id>.<field>}}` work, only in a collection that is trusted, and what they give counts as a secret everywhere a secret is veiled. `req.onFail` as the original has it. Names of tokens and of the variables of this Mac are offered while typing, without their values.
5. The settings show which proxy macOS would use for an address that is typed there, and a button reads the PAC file again. Read only: never change a setting of the computer. Never run a PAC script that loops or waits.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/request/auth apps/desktop/response/signin apps/desktop/settings pkg/request/auth pkg/script/api/bru pkg/runner/pipeline --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
