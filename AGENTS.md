# bruno-blood

A rewrite of the API client Bruno as a native macOS app and a CLI in the language **Blood 0.0.26** (pinned). One workspace (`workspace.blood`), one `package.blood` per folder in `apps/` and `pkg/`. The app already runs; what is left is in `docs/tasks/README.md`.

**Always answer the user in Thai.** If something is unclear or not decided, ask the user; never guess.

## Start here
1. New computer: `tools/setup.sh` (checks the Mac, installs the pinned Blood, fetches packages, puts the original Bruno and the source of Blood beside this checkout).
2. Next piece of work: skill `next-task`. Checking somebody's work: skill `review-task`. Bringing it in and making the app: skill `merge-task`.
3. Read before coding: `.claude/rules/structure.md` (before you create a file), `.claude/rules/blood.md` (mistakes everybody makes), `.claude/reference/architecture.md` (before you touch a second package), `docs/design/README.md` and `docs/design/look.jpg` (anything visible), `docs/plan.md` sections 2 and 3 (targets, decisions). On an error message: `rg -il "<words>" .claude/knowledge`.

## Commands
| For | Command |
|---|---|
| Syntax and typed signatures | `tools/blood.sh guide <topic>` (`language ownership effects ui testing concurrency packages traps std`, all: `guide list`) |
| The machine for check and tests | `tools/colab.sh up` in the morning, `tools/colab.sh down` at the end (it costs money while it is open) |
| Check everything | `tools/colab.sh check` |
| Tests of what you changed | `tools/colab.sh test <files or folders …>` (never the whole suite) |
| Loops of calls over the window's state | `python3 tools/calls.py` must end with `[]` |
| A picture that a test drew on Colab | `tools/colab.sh get docs/design/screens/<name>.png` → `build/colab/` |
| Only a Mac can do it: `pkg/mac`, real TLS, the `.app` | `tools/blood.sh test <file>`, `tools/mac/app.sh build` |
| Speed | `tools/queue.sh alone <command>` in release, one at a time |
| Where the original and Blood's source are | `tools/where.sh bruno`, `tools/where.sh blood` (both read only) |

- **Check and tests run on Colab, not on the Mac**: the Mac has 16 GB and freezes. `tools/colab.sh` sends the uncommitted files along and keeps the whole output in `build/colab/`. Two compiles at the same moment is the limit on the Mac; `tools/blood.sh` and `tools/queue.sh` hold that queue. Never call `blood` directly.
- A pass is the line `listed=… failed=0 refused=0`. `refused` other than 0 is a failure, the exit code alone proves nothing, exit 75 only says that the machine or the queue was not ready.
- Put several files into one `test` command; commands of one worktree wait for each other.
- Some tests cannot pass on Linux, and that is known: those that `refused` names with `os = "macos"` (the real disk), those that stop with `macOS only: <name>` because they really call macOS (Keychain, TLS, Trash), those that draw a picture (`native window host unavailable`), and the ones below, whose errors have other numbers or words there. Run them on the Mac, a few at a time, before merging. Anything else that fails is yours to explain.
  - `pkg/runner/load/engine/sockets_tests.blood:91`, `pkg/net/h1/race_tests.blood:70`, `pkg/request/send/{failure_tests.blood:30,busy_tests.blood:81,answers_tests.blood:64}`, `pkg/request/websocket/peer_tests.blood:160`

## Rules
- Blood is newer than your training data. Do not derive syntax from Rust, Go or Swift: read the guide, or code beside yours.
- **Only Blood**: no JavaScript, C or web view in our code. Exceptions that the user allowed are in `docs/plan.md` section 3.
- Never weaken, skip or delete a test to make it pass. Never lower a target of section 2.
- No function in `apps/desktop/shell` that takes `mut s: State` may reach itself again through others: Blood then refuses every `mut` of the window's state in the whole app. Send a message with `c.send(…)` or return it instead.
- One job per file, about 200 lines, folders by domain, tests beside the file as `*_tests.blood`, no `util helper common misc`, comments only for a why that the code cannot say.
- Words on the screen in Thai, with "request" and "collection" as they are. Everything works by keyboard. No frame is drawn while nothing changes. Nobody's typed text is lost without a word. No secret on the screen, in a file, in a log or in an error by itself.
- What is different from Bruno on purpose gets a row in `docs/differences.md`. Do not build what the task does not list.
- macOS caps every listen queue at 128: never open more than about 100 connections at one moment in a test.

## Safety
- TLS and crypto have not been reviewed. Only made-up passwords, tokens and data, only servers on this computer. This repository is **public**: nothing private goes into a commit.
- Tests never read `~/.aws`, never put things into the real Trash, never change the Git settings of the computer, never talk to a real AI provider. Tests of the Keychain use only services that begin with `local.bruno-blood.test.` and remove their own entries. Do not run the built app or CLI with a collection that signs in with OAuth 2.0; run its `import` only with `--no-secrets`.
- Do not run a PAC script that loops or waits, and no hostile OpenAPI file of several megabytes.
- The OAuth client id of Copilot that is in the original belongs to the makers of Bruno. Never copy it.
- The original (`tools/where.sh bruno`) is read only. Its JavaScript runs on Colab, never on the Mac.
- Ask the user before: another version of Blood, a download that no script here makes, `git push`, `--force`, `branch -D`, deleting what you did not make.

## Git
One task = one worktree = one branch: `git worktree add ../_worktrees/bruno-blood/bruno-blood-<task> -b feat/<task>` from the main checkout. Commit on the branch, merge with `--no-ff` into `main` after the check and the tests pass, then remove the worktree and the branch that you made. `docs/differences.md` and `docs/progress.md` conflict often: keep both sides.

## Waiting for the user (do not decide, do not ask again by yourself)
- V9: measure load over HTTPS with two processes, and move the target for CPU to 2.1 times. Unanswered means no.
- The OAuth app for Copilot (`docs/tasks/copilot.md`).
