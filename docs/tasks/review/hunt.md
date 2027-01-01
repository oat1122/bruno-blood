# Review: use the whole app as a person does and look for defects

Everything in `docs/guide.md`, chapter by chapter. For each thing that it promises, find the code, read it with the question "when is this not true?", and write a test for the cases that nobody tested. Work with the scenes of `apps/desktop` (`ui.Scene`, `ui.FakeShell`) and with the command line through its functions.

Look first where parts that were written by different hands meet:

1. A request that is changed and not saved, and then: renamed, moved, deleted or changed on disk by another program, its collection closed, the workspace switched, the app closed, a run started, a Git pull that changes the same file.
2. Two tabs of one request, an example, a scratch request that gets a place, undo after a save, undo after a tab switch.
3. A request that is being sent when its tab is closed, its environment is switched, it is sent again, the window is closed. Nothing may turn for ever, nothing may arrive in the wrong tab.
4. Names: two that differ only in upper and lower case, or only in the way a Thai or accented letter is put together; very long ones; names that begin with a dot; an emoji.
5. An empty collection, a folder without rights, a full disk while saving (a fake of the test), a file that is not UTF-8, a file of 10 MB.
6. Thai: cursor, selection, deleting and searching with letters that stand above and below; the same in each field that takes text.
7. The command line: the exit code of each failure, output into a closed pipe, `--help` of each command says what it really does.

Repair what you find, as the lines above say.
