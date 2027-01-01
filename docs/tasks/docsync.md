# Task docsync: the lists say what the code does now

Branch `feat/docsync`. You are its only writer. Write only in `docs/differences.md`, `docs/parity/engine.md`, `docs/parity/window.md`, `docs/parity/README.md` and, for a feature without a line, `docs/guide.md`. Change no code. Both lists are in Thai or English as they are now: keep the language of each row.

Many rows were written while a feature was still missing. Sixteen sheets have been built since (`docs/tasks/README.md`, each sheet names its rows). A row is read by people who decide whether they can leave Bruno, so a wrong "cannot" is as bad as a wrong "can".

## Do
1. `docs/differences.md`, every row. Find the code that decides it. Then one of: keep it, correct the sentence, or remove the row because both behave the same now. Rows known to be old: the AI helper, the API description opened from a URL, OpenCollectionModal, StartPage, WelcomeModal, WorkspaceHome, ManageWorkspace, Preferences (Cache, Beta, Display, General), the key/value tables. They are not the only ones.
2. `docs/parity/engine.md` and `window.md`, every row that is not "the same". Set its state by the code of today and name the file and line that show it. Rows known to be old: gaps 13 and 15, `05:62` to `05:65`, `05:85`, E58, X3.
3. Count the states again and write the new numbers and the date in the table of `docs/parity/README.md`. A short list under it: what is still missing or partial, each with its row, worst for a person first.
4. What you find missing in the code although a sheet says it is done goes into the report with the file you looked in. Do not repair it.

## How
- The original is where `tools/where.sh bruno` prints, read only. Read its file when a row is unclear: do not judge by the name of a feature.
- A test that proves the behaviour is better evidence than a doc comment. A button that exists is not proof that it is wired: follow the message to the place that does the work.
- Say nothing that you did not see. A row you could not settle keeps its state and gets a line in the report.
- Keep rows short, as they are. No history ("was missing until …"), no praise.
- No tests to run. `python3 tools/calls.py` is not needed.

## Report
Counts before and after, the rows removed, the rows that changed from "missing" to "there" with their evidence, everything that is still missing, and what you could not settle.
