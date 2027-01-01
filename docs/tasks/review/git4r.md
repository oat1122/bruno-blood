# Fourth review: what the Git page and its engine changed after the third (X7)
Review at the head of `main`. The author is another vendor's model. The changes are `git show fcfa720` (the answer to `git3r.out` in `build/`) and `git show 546b5ad` (three more points).
Contracts: `pkg/collection/git/API.md`, `docs/differences.md`, `docs/design/README.md`.

1. For each defect of `git3r.out` one row: gone, partly or not, with evidence, and its neighbouring cases.
2. The three points of `546b5ad`: a hook, filter or merge driver must see the same environment as from a terminal, except where API.md says otherwise; a file name with `*`, `[`, `:`, a leading `-`, a newline or letters with marks in either form is only ever that one file; every setting through which a repository can start a program is asked about first (go through `git help config` of the Git installed here and list the ones that are missing); an address with a password is refused or cut everywhere it can enter or be shown.
3. Tests the author changed. Say for each whether that is fair: the last test of `apps/desktop/git/third_clone_tests.blood` is gone, one in `pkg/collection/git/third_merge_tests.blood` is narrower, `worktree_tests`, `destination_tests` and `clone_tests` were changed.
4. Known and not fixed, so no need to report: `http.proxy` and `http.sslVerify` in `.git/config`, `fetch.bundleURI`, `lfs.customtransfer.*.path` are not counted; `discard` runs no `post-checkout`; `set_remote` with several addresses; a writing command with very long output is told as failed though it is done; a `pre-commit` hook runs twice in a merge; a merge that moves a submodule must be ended in a terminal.
Tests use no network and never the Git settings of this computer (HOME and GIT_CONFIG_* point into a temporary folder). Nothing goes to the real Trash.
Report as in the rules: three tables, new defects with tests, measurements where you doubt one, then what is fine.

Run only the tests of the parts you look at (`tools/blood.sh test <path>`), never the whole workspace, one command at a time, heavy measurements only through `tools/queue.sh alone`. Others share the compile queue: set `QUEUE_WAIT=1800`. Leave your `_tests.blood` files in the worktree, no commit, change no other file; bring pictures back with `git checkout -- docs/design/screens`.
