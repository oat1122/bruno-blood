# Task X17: GitHub Copilot as a provider

Branch `feat/copilot`, made from `main`. You are its only writer. 
Write in `pkg/ai/copilot/` (`ai.copilot`), beside `pkg/ai/provider/`, whose shapes you use (read its README first and change it only where it leaves room for you). Rows at the end of `docs/differences.md` tagged X17.
Reference, read only: `$BRUNO/packages/bruno-electron/src/{ipc/ai/copilot.js,ipc/ai/credentials.js,store/ai-copilot.js,utils/github-device-flow.js}` and their specs.

## Must
1. Sign in with the device flow of GitHub as the original does: code and address for the person to open, waiting with the interval that the server asks for, `slow_down`, expired, denied, cancel. The window opens the browser, not this package.
   The client id in the original is registered by the makers of Bruno: do not use it, and do not put it in the code. Ours is not registered yet, so it is one constant that is empty; while it is, signing in says that it is not set up. The other way of the original, the token of the GitHub CLI, is offered too: read only when the person presses that button, never by itself, and never in a test (there the program is a small one of the test).
2. The token of GitHub and the short one for Copilot: only in the Keychain, the short one renewed before it ends, one renewal at a time, both sent only to the hosts that the original names. Signing out forgets both.
3. The catalog of models from the account, what each allows (chat, responses, tools, longest answer), and calls through `ai.provider` with the headers that the original sends. Say honestly in the headers who we are; if a server demands the name of another program, do not imitate it: stop, and say it in the report.
4. Errors as kinds that the window can explain: no subscription, organisation forbids, quota, signed out elsewhere.

## Done when
`check --all-errors`, lint of your files, tests with a server written in the test, a token searched for in everything that comes out, README. Never a real account. Files under ~200 lines. Never run the whole suite.
Report: API, cases ported and left out, what could not be tried without an account, last lines of every command.
