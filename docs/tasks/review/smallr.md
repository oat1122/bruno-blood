# Second reviews: WebSocket page and event answers (V11, V12), saved examples (V13), GraphQL (B18, V10)
Review at the head of `main`. The author is another vendor's model. Three changes, each the answer to an earlier review in `build/`:
- A. `git show 99f2ad4` for `socketfixr.out`
- B. `git show e2de06f` for `examples2r.out` (without the four about hiding secrets, which are reviewed elsewhere)
- C. `git show ae08779` for `graphqlr.out`
Contracts: `pkg/request/websocket/API.md`, `docs/design/README.md`, `docs/differences.md`.

1. For each defect of the three reviews one row: gone, partly or not, with evidence, and its neighbouring cases.
2. What the changes touched besides: order of messages in one turn, focus, undo, saving, closing a tab or the window while something runs, no frame when idle.
3. Tests of the reviews that the author changed; say for each whether that is fair:
   - A: `session_tests`, `prepare_tests`, `address_review_tests` (two that call `address` are gone), `socket_again_tests`, `event_burst_tests:48`, `socket_review_tests:148`
   - C: `check_tests:17,:40`, `offers_tests`, `build_tests`, `question_tests`
4. Known and not fixed: with two tabs on one GraphQL server, closing the tab that asked makes the other load again; place and repetition of directives and the type of variables are not checked.
Only against servers on this computer that you start and stop yourself.
Report as in the rules: three tables, then new defects with tests, then measurements where you doubt one, then what is fine.
