# Task: the AI assistant: several providers, presets, what leaves the app

Branch `feat/helper`, made from `main`. You are its only writer.
Yours: `apps/desktop/ai/`, `apps/desktop/settings/assistant*.blood`, `pkg/ai/`, and their tests. Load the skill `claude-api` before you touch anything about models or the API of Anthropic; never write a list of models from memory.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 05:90 · U21 | AI Assist | part | ai/view:28,108 → ai/edits offers section generation and review. No original preset prompt buttons such as Status 200. · `C/AIAssist/index.js:13` | **Loss:** Cannot start AI generation from the original preset prompts.
| 05:91 · U21 | AI chat | part | shell/view → ai/view and update have history and accept and reject. Fixed width, no pop-out, model selected in Settings, no saved chat picker. D359/389. · `C/AiChatSidebar/index.js:148` | **Loss:** Chat cannot pop out, resize or restore earlier conversations after quitting.
| 04:86 · U13 | AI preferences | part | settings/assistant_view → settings/assistant. Single profile, no per-category redaction switches or automatic trigger modes. D359–361/387–388. · `C/Preferences/AI/index.js:49` | **Loss:** Cannot choose automatic AI completion triggers or several independently configured profiles.
| EX:15 · U13 | Test AI provider connection | missing | settings/assistant_view saves keys and model. Cannot test the endpoint with Bruno’s dedicated connection check. · `C/Preferences/AI/ProviderCard.js:108` | **Loss:** Cannot check a provider connection before starting a generation.
| EX:16 · U13 | Multiple AI providers and models | part | settings/assistant keeps a single configuration. No named endpoint array, model list per endpoint or independent completion model. · `C/Preferences/AI/index.js:31` | **Loss:** No saved list of named endpoints or separate completion model.
| EX:24 · U13 | AI redaction controls | part | settings/assistant_view has a hidden-name list and reviewed prompts. No separate controls for headers, body, variables and response. D387. · `C/Preferences/AI/index.js:52` | **Loss:** No separate redaction switches for headers, variables, body and response.

## Decided
1. Several providers with a name, address, key (Keychain) and models of their own; one for the chat and one for completion. "Try the connection" asks for the list of models, or sends the smallest request when there is none, says so first, and tells what came back in plain words.
2. The questions that the original offers ready-made (status, fields, time, schema …) are buttons in the page of a script.
3. The panel can be made wider and narrower; earlier talks can be opened again and deleted, kept only in the app's folder, without secrets, off until somebody turns it on.
4. Switches for what may go along: address, headers, variables, body, answer. What is off is not in the text that is shown for approval. That text is still shown before every send.
5. Completion by itself after a pause is a setting, off at first, and says that every pause costs a request.
Tests never use a real provider or a real key.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/ai apps/desktop/settings pkg/ai --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
