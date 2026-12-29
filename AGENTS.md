This is a Blood workspace (`workspace.blood`, one `package.blood` per folder in `apps/` and `pkg/`).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run Blood only through `tools/blood.sh` (for example `tools/blood.sh test <file>`, then `check` and `lint`). It holds the machine-wide queue and caps RAM. Never call `blood` directly. Exit code 75 means the queue was busy, not that a test failed.
Read `CLAUDE.md` first, then `.claude/rules/structure.md` before creating a file, and `.claude/reference/architecture.md` before adding a package or crossing package boundaries.
