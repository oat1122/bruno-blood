# feat/after (D20: which request waits for which) · worktree branch `feat/after`
Sheet: docs/tasks/after.md · S = folder of helper scripts of that session (not kept)
State: everything is in the wip commit 1956739f on feat/after, tree clean. Not merged, not pushed (never do either).

## Rules settled on (table in pkg/runner/API.md, "ตัวไหนรอตัวไหน"; rows D20 at the end of docs/differences.md)
- Both/Unclear (uses and sets a variable, or a name not known before) wait for all before them; those behind do not wait.
- Such a request is not sent again once the server took it (status < 400): `Needs.turns`, plan/alone.blood, retry.blood.
- A script that lets time pass (bru.sleep, setTimeout, setInterval; not req.setTimeout) goes alone; label `yes` overrides that.
- Cookies (batch/proof.blood): a value no answer of this run has left alone goes with one request alone, then side by side.
- `.Retry` waits for all hosts (two names can be one server), `.Cookies`/`.Barrier` only for the same host.
- First answer accepted, repeat turned down: the first stands. Labelled writes that miss a new cookie: told in Summary.issues, never resent.
- schedule.blood `full`: a host that changes a cookie others took along gets 16, then 4, then 2 at a time, and 1 after ENOUGH = 8 times.
  A change by the first one that took a new value along does not count (`fresh` in retry.blood). Before D20: 1 after 2 times.

## Proven, on exactly the code of 1956739f (07:31-07:36, results in $S/after-all*.txt)
- check=0 · runner=0 `ok listed=0 picked=446 executed=446 passed=446 failed=0 skipped=0 refused=0`, all 1,000 seeds in it · plan=0 · client=0 · apps=0.
- lint=1: 9 findings, all in files that D20 did not touch, none in its own.
- Plan of 30,000: 3.9/13.6/16.6 ms; the first call 4.9/19.9/22.6 ms (at 06:57 3.6/13.2/17.1), so the first one can be over 20.
- 181 of the 1,000 seeds differed on the unchanged code, counted with an earlier generator. 15 of them (labelled POST that misses a cookie)
  pass now only because the generator sends labelled POSTs to another site, and a pausing script in it is never labelled `yes`.
  Both cases still differ from one by one: the first is told in Summary.issues, the second is what the label asks for.
- a5f6966f fails dependencies_tests.blood:74 ($S/after-base-1.txt); fixed here.
- patterns_tests.blood:147 (`beside * 4 > rows`, needs 2969 of 11875): a5f6966f has 2975. By number of surprises: 3 -> 2684, 4 -> 2831,
  6 -> 3012, no end -> 3188. With 8 it passes, but the count of that run was not printed. No new run is waiting.

## Not done
- Before/after numbers with the machine alone. No docs/speed.md exists; older numbers are in pkg/runner/batch/v7.md.
- Next command (.blood/client is this code, .blood/before the old runner): cd <worktree>; KINDS="plain tested steady jar" tools/queue.sh alone sh pkg/runner/batch/series.sh before client
- Final commit without "wip", the report the sheet asks for (rules, numbers, seeds, what still waits, last lines).

## Scripts in S
- after-all.sh <steps>: check runner some($SOME) plan client lint apps base explore, in one turn of the queue. Next command after a change:
  cd <worktree>; tools/queue.sh compile sh $S/after-all.sh check runner lint plan client apps   (in the background)
- after-explore.py: copy of the worktree in pkg/runner/batch/.blood/mutant with variants by collection name; its patches no longer fit the code.
- after-mutant.py: rules switched off one by one; patches are out of date too. after-run.sh, after-long.sh, after-go.sh: older, not needed.

## For the merger / the window
- feat/app is 45 commits past a5f6966f and touched pkg/runner/API.md, batch/{disclosure,progress,settle,stop}.blood, pipeline/*: expect small conflicts.
- Window and --verbose (the CLI has none yet) should show Why.text(because, name of `by` or "" for itself, variable) from Event.Waiting; before a run: runner.batch.outlook.

## Report of the writer, and what the coordinator decided (31 Dec 2026)
State: `1956739f`, tests 446/446, check ok for pkg/runner, apps/cli, apps/desktop. Speed before/after NOT measured: `KINDS="plain tested steady jar" tools/queue.sh alone sh pkg/runner/batch/series.sh before client`.
Of 1,000 seeds the old code differed in 181, now none; but the generator avoids two cases that still differ from one-by-one (a POST marked `parallel: yes` that misses a new cookie; a script that waits for an earlier one and is marked `yes`). Do not call these fixed; write them in docs/differences.md.
1. A host that keeps changing its cookie goes one by one after 8 changes instead of 2: accepted, only GET/HEAD/OPTIONS are sent again (Q2).
2. The mark `parallel: yes` wins over the rule for scripts that wait: yes, the person said so.
3. A writer marked `yes` does not wait for cookies: stays, it is told in `Summary.issues`.
4. "The server got the same set" allows GET, HEAD, OPTIONS that are sent again: yes.
Left for the window: show `Why.text(...)` of `Event.Waiting` and `runner.batch.outlook` before a run (sheet `runs`).
A plan of 30,000 took 22.6 ms the first time. Since 2027-01-01 names are read in place and looked up once: 17.4 ms the first time and 14.5 ms after that, with scripts and while the computer was busy.
Merge: feat/app moved on by 45 commits; merge feat/app into feat/after first, then check and test pkg/runner. The branch `wip/after` is older than `1956739f` and not needed any more.
