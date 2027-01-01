---
name: next-task
description: Takes the next unfinished piece of bruno-blood from docs/tasks and builds it to the end. Use when the user says "ทำต่อ", "continue", "next task", names a task such as tables or signin, or asks to finish the app.
---
# Build the next task

1. Open `docs/tasks/README.md`. Take the task the user named, else the first row that is "not started". Set its state to "being written" with your branch.
2. Make the worktree and the branch as AGENTS.md says. Work only there, and only in the folders the sheet gives you.
3. Read the sheet `docs/tasks/<name>.md` in full, then for every row the original's code (`tools/where.sh bruno`) and ours. If ours has it already, write where and skip the row.
4. Write the smallest correct thing, row by row, with a test for each row. Look at neighbours first: a page with a list, a dialog or a form exists already, and its pieces are in `pkg/widget/`.
5. `tools/colab.sh check`, fix, then `tools/colab.sh test <the folders under "Done when">`, then `python3 tools/calls.py`. Compile seldom, put everything into one command.
6. Get the pictures your tests drew with `tools/colab.sh get` and look at them: nothing cut, nothing on top of something else, readable in dark and light.
7. Rows in `docs/differences.md`. State in `docs/tasks/README.md`: "written, not reviewed", with the commit and the last line of the tests.
8. Commit on the branch. Then use the skill `review-task`, best with a model of another maker than the one that wrote.

Report per row: what is done and how a person reaches it, what is left out and why, tests whose expectation changed, the last lines of every command. Say plainly what does not work.
