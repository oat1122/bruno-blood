# S3 · native shell probe

Run from the worktree root on macOS. The workspace already includes `spikes/*`. For offline checks, `offline.sh` stages the local Blood 0.0.26 release under this folder's ignored `.blood/local`. It treats the pinned packages as local workspace members, omitting the external-only source and callback grant in the staged manifest. The coordinator can lock the real manifest together with the other spikes.

```sh
spikes/shell/offline.sh test app --release
spikes/shell/offline.sh check app
spikes/shell/offline.sh lint app
spikes/shell/offline.sh build spike_shell.main --opt 3 -o ../shell
tools/queue.sh alone spikes/shell/measure.sh
```

The last command opens temporary native panels. Use `tools/queue.sh alone spikes/shell/.blood/shell frames` for the headless timing alone. Each process closes its runner on exit.

## What the probes measure

- `frames` uses a 1280 × 800 Scene, FakeShell and OutlineText. Two warmups precede 1,000 forced redraws at changing row-aligned offsets. Each timed step includes declaration, layout and preparation of the fake frame. GPU execution and native font rasterization are outside this timing.
- `start` uses the kernel process birth timestamp from Darwin `rusage_info_v0`. Frame time ends when the first runner turn returns after submission. A down/up pair goes to the actual tab rectangle through the window's private host queue in sixteenths of a point. Click time ends in the update callback. Neither time measures display scanout. A non-key, mouse-transparent floating panel sits at the screen edge so the test cannot activate the app or send global input. These figures apply to this shell and window mode.
- Each start allows a second for settling before sampling. The first launch is recorded separately. The next ten measure warm launches. No system caches are purged. A single process owns the UI and workers, so its physical footprint is the process sum. `idle` computes one-core CPU as 100 × the change in user plus system microseconds divided by elapsed microseconds over 60 seconds.
- `transfer` uses one localhost TCP stream, paced in 500,000-byte writes every 8 ms. Each completed MB sets a progress byte on a nonblocking Unix socket pair. `Shell.fd` delivers a message to the window. The probe times each displayed update from the worker's notification timestamp through the next submission. `cancel` routes a button click at 10 MB. No real files, services or credentials are required.

## Results on 2026-12-29

[Exact release output](results.txt) from the queue command below. Tests need Metal access even when the host window is headless.

```sh
tools/queue.sh alone sh -ec 'spikes/shell/offline.sh check app; spikes/shell/offline.sh lint app; spikes/shell/offline.sh test app --release; spikes/shell/offline.sh build spike_shell.main --opt 3 -o ../shell; spikes/shell/measure.sh'
```

1. Both tabs keep separate state and messages. Use the same wrapper in `View.scope` and `Cmds.scope`. The draft's button returns an Edit, which emits Changed back through the parent. Cmd+1, Cmd+2 and Cmd+S exercise both levels.
2. A captured drag swaps two leaf rows, including across folders. Right-down at (107, 93) placed the menu at (107, 93). Two full-size modal layers kept Tab and Shift+Tab inside the front card. Esc restored focus one level at a time.
3. At 30 pt per row and a 750 pt viewport, 1,000 aligned redraws built 25,000 rows total with at most 33 scene nodes. Headless p50 / p95 / maximum were 18.834 / 23.916 / 39.709 µs. Half-row offsets need 26 rows.
4. The worker delivered 100,000,000 bytes in 100 progress wakes. Notification to submission was 1.368 ms p95 and 1.437 ms maximum. The longest interval between progress submissions was 21.496 ms. A second transfer stopped at 10,000,000 bytes through the Cancel button. These are submission timings, not display scanout.
5. AppKit's effective appearance was dark. The shell reads it at startup and on runner wakes. Both palettes, the folder symbol's box and the host icon bit passed. No live OS theme switch was attempted. File drops are unavailable in stock 0.0.26. The host reports the bit clear and `pkg/ui/window/caps.blood` reserves bit 17. Both close and app quit reached the unsaved-work guard.
6. The three absolute targets passed in this probe. Relative V1/V2 targets need matched Bruno measurements from the coordinator. No Node or Bruno processes were launched.

| Gate | Target | Result |
|---|---|---|
| V1 | Handled click ≤500 ms and ≥5× faster than Bruno | First observed frame / click 142.897 / 155.796 ms. Ten repeats had median 162.939 / 179.117 ms, ranges 144.948–195.820 / 154.349–212.744 ms. Cold cache and ratio unmeasured. |
| V2 | ≤120 MB and ≤¼ Bruno | 86.959 MB median, 86.607–89.867 MB over ten settled starts. 1280 × 800 at 1×. Ratio unmeasured. |
| V3 | ≤0.5% of one core | 16,754 µs CPU over 60,031,309 µs wall, 0.02791% in one idle interval. |

## Blood lessons

| Symptom | Cause | Fix |
|---|---|---|
| A nominally full 25-row page built 26 rows | `VList.shown()` includes the lower boundary with zero overscan | Cap the aligned end in `tree.visible`. Keep both partial rows at fractional offsets. |
| Context menu lacks the press point | `on_right_click` takes a prebuilt message | Match a right Down in `on_input` and add the presented rectangle's origin to local x/y. |
| A card-sized overlay leaves outside controls reachable | The blocking area is the overlay rectangle | Give each layer the full viewport and inset the card. Bind Escape in the layer and restore focus by key. |
| Cancel hung during a blocking receive | The stop flag ended the sender loop while the parent still owned the socket | Defer `shutdown_write` in the sender. Accept early EOF only for a cancelled download. The regression checks EOF with a nonblocking peer. |
| `linear_not_consumed` at the first task join | Propagating the first result with `?` could bypass the other join | Collect the first Result, join the second, then propagate. |
| Headless runner had handle 0 inside the sandbox | The headless host creates Metal resources. The same test passed with host access. | Use Scene/FakeShell for interaction tests and grant Metal access for native host tests. |

## Recommended composition

Keep the wrapper next to the parent Msg. Reuse the same function in both match arms. The following excerpts come from `state.blood`, `view.blood` and `update.blood`.

```blood
priv fn draft_msg(move m: spike_shell.draft.Msg) -> Msg { .Draft(m) }
```

In the parent's draw function, match the active tab.

```blood
match s.tab {
    .Tree => v.scope("tree", tree_msg) { mut child => spike_shell.tree.draw(s.tree, mut child, theme) }
    .Draft => v.scope("draft", draft_msg) { mut child => spike_shell.draft.draw(s.draft, mut child) }
}
```

In the parent's update function, route by message variant so a delayed child message can still reach an inactive tab.

```blood
.Tree(m) => c.scope(tree_msg) { mut child => spike_shell.tree.on(mut s.tree, m, mut child) }
.Draft(m) => c.scope(draft_msg) { mut child => spike_shell.draft.on(mut s.draft, m, mut child) }
```
