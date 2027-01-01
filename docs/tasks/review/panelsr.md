# Review: Devtools, documentation, mock page, variables, the App tab (X9, X13, X5, U24, X18, D16)

Claude wrote all of it. Code: `apps/desktop/{devtools,docs,mock,variables,scripts,code}/`, the Tests tab in `apps/desktop/response/`, and their wiring in `apps/desktop/shell/`. Rows X9, X13, X5, U24, X18, D16 of `docs/progress.md`.

1. **Nothing typed is lost**: each editor of these pages with unsaved text, then: another tab, another collection, a file changed on the disk, a save that fails, quitting. Follow each message to the place that does the work, a button that is not wired is a finding.
2. **Secrets**: nothing secret in Console, Network, "copy as cURL", the variables panel, a tooltip, the text for VoiceOver or a saved log before the person asks for it.
3. **Bounds**: 100,000 lines in the console in one second, one line of 20 MB, 10,000 rows in Network, a body of 50 MB in Network: memory stays bounded and no step of the window takes longer than 16 ms (measure the longest).
4. **Documentation**: a link in Markdown opens only `http`, `https` and `mailto`, and only on a click; an image from the network is not fetched without a question; a table of 5,000 rows, a list 1,000 deep, text with no end of a code block.
5. **Mock page**: a port that is taken, start and stop ten times quickly, a route that is changed while the server runs, closing the collection or the app while it runs (nothing keeps listening).
6. **Keyboard**: every control of each page with Tab and back (see `apps/desktop/shell/keyboard_walk_tests.blood`), Escape, both themes, a window of 900 by 600.
7. **Scripts when sending (D16)**: what the window shows is the result of this send, not of the one before; cancel during a script; a script that prints 100,000 lines.
