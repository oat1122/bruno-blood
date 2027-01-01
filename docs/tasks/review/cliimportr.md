# Review W12: `import` and `docs` on the command line

Worktree: branch `feat/cliimportr`, detached. Look at `git show 330e77d8`.
The sheet of the author is `docs/tasks/done/cliimport.md`; what differs from the original on purpose are the rows W12 in `docs/differences.md`.

Look hardest at:
1. `apps/cli/import/place.blood`: after every step at which a write or a move can fail, is what was there still there, and does the message say where? `--force` twice, a name that differs only in case (the disk does not tell them apart), a link in the way, `--output` that is the source itself or lies inside it. The secrets of the old folder: say what becomes of them in the Keychain and whether the message tells it.
2. `pkg/convert/docs/`: HTML from every field that a collection can hold (names, addresses, Markdown, bodies, examples, tags, environments), also in attributes and in `style`: nothing may run or load. Passwords in headers, query, body, address, examples, environments. Endless or quadratic work for a body of some MB: try sizes that double, never above 8 MB.
3. `apps/cli/import/fetch.blood`: redirects, address with a password, size, time, encoding of the answer, an answer that is an error page. Localhost only.
4. The code moved out of the window into `pkg/collection/exchange/{any,words}`: does the window say and do the same as before (`git diff 330e77d8~1 330e77d8 -- apps/desktop`)?
5. Exit codes and what goes to stdout and stderr, with a file that is broken, empty, or of another kind than was said.
Never write to the real Keychain (`--no-secrets` for the built program), never read `~/.aws`.
