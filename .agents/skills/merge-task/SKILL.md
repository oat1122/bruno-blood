---
name: merge-task
description: Brings a finished branch of bruno-blood into main, checks it and builds the macOS app. Use when a branch passed its tests or review, or when the user asks to merge, "รวมงาน", "ออกรุ่น", "สร้างแอป".
---
# Merge and build

1. The main checkout must be clean and on `main`. If files are lying there that you did not make, stop and ask.
2. `git merge --no-ff feat/<name>`. In `docs/differences.md`, `docs/progress.md` and the lists in `apps/desktop/shell/` keep both sides; read the rest and decide by what each side wanted. If you cannot tell, `git merge --abort` and ask.
3. Lists that both sides made longer: `python3 tools/words.py` keeps both and prints what you must read. Then `python3 tools/calls.py` must end with `[]`.
4. `tools/colab.sh check`, then `tools/colab.sh test` with the folders that both sides touched. Merging is where tests break: run also `pkg/runner/pipeline` when scripts or sending changed.
5. Build on the Mac, it finds things that `check` does not: `tools/mac/app.sh build`. Open `build/bruno-blood.app` only after asking if it is not running already, and try what is new by hand.
6. Update `docs/tasks/README.md` and the rows of `docs/progress.md`, commit, remove the worktree and the branch that you made. `git push` only when the user said so.
