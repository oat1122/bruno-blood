# bruno-blood desktop shell

The normal entry point in [main.blood](../main.blood) uses the macOS directory panel and writes geometry and relative tab paths to `~/Library/Application Support/bruno-blood/session.json` at shutdown. The initial Open and Import actions use the coffee shop demo. New creates an empty in-memory collection. The request and response panes are placeholders.

## Wiring

Replace `Catalog.Fake` and `Sender.Fake` in the demo block in `main.blood`. Remove the programmable `model.contract.Transport.Fake` and the canned 201 reply together. Keep folder selection on the main thread. The worker builds the tree and delivers results through the window's file descriptor. Cancellation must unblock a pending `next` on the worker.

```blood
desktop.shell.Folders.choose(action: desktop.workspace.Msg) -> Option<str>
desktop.shell.Catalog.load(path: str, action: desktop.workspace.Msg, move ids: model.Ids) -> Result<Collection, str>
desktop.shell.Catalog.save(collection: Collection) -> Result<model.Collection, str>
desktop.shell.Sender.send(request: model.Request) -> model.contract.SendId
desktop.shell.Sender.next(id: model.contract.SendId) -> Option<model.contract.SendEvent>
desktop.shell.Sender.cancel(id: model.contract.SendId)
desktop.session.Store.read() -> desktop.session.Snapshot
desktop.session.Store.write(snapshot: desktop.session.Snapshot) fails { std.sys.IoError }
desktop.session.decode(text: str) -> desktop.session.Snapshot
```

[Collection](catalog.blood) carries workspace and collection metadata, preorder `model.Item` rows, requests, expanded folder ids and the initial tab ids. Use the supplied id range. The session reopens tabs by path under new ids. `Folders.Fake` takes an optional path. `Store.Fake` and `Catalog.Fake` retain data only for the lifetime of the layer.

## Shell API

Types in this block are local to `desktop.shell`. The host calls `jobs` after dispatch, sends each job to `perform` on the worker, then routes `Msg.Complete` to the shell. The request editor can send `Msg.Tabs(.Change(id))` to mark a tab dirty and `Msg.Send(id)` to send or cancel. The pulse endpoints are local to the content area below the tab strip.

```blood
initial(move snapshot: desktop.session.Snapshot) -> State
snapshot(s: State) -> desktop.session.Snapshot
draw(s: State, mut v: ui.View<Msg>)
on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>)
jobs(mut s: State) -> Vec<Job> needs { Folders, Sender }
perform(move job: Job) -> Completion needs { Catalog, Sender }
shutdown(mut s: State) needs { Sender }
turn(mut r: ui.app.Runner<ui.app.Main, Msg>, mut s: State, host: Host) -> bool needs { ui.WindowHost }
preference() -> ui.MotionPref needs { AppKit }
path(size: ui.Size, endpoints: Endpoints, axis: widget.split.Axis) -> widget.graphic.Path
method(t: widget.theme.Theme, value: model.Method) -> (str, ui.Style)
measurement(enabled: bool) -> Measurement
Measurement.record(mut m: Measurement, mut r: ui.app.Runner<ui.app.Main, Msg>, s: State) -> bool
    needs { Darwin, ui.WindowHost, std.sys.Stdio } fails { std.sys.IoError }
```

## Child APIs

Each row uses the local `State` and `Msg` for the named namespace. `Theme` is `widget.theme.Theme`. All updates use `on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>)` with the return type below.

| Namespace under `desktop` | View | Update result |
| --- | --- | --- |
| workspace | `draw(s: State, mut v: ui.View<Msg>, t: Theme)` | `()` |
| sidebar | `draw(s: State, mut v: ui.View<Msg>, t: Theme, height: f32)` | `Action` |
| tabs | `draw(s: State, mut v: ui.View<Msg>, t: Theme, width: f32)` | `Option<model.Id>` to close |
| request | `draw(s: State, mut v: ui.View<Msg>, layout: Layout)` | `()` |
| response | `draw<M>(mut v: ui.View<M>, t: Theme, stamp: str)` | Stateless |
| notice | `draw(s: State, mut v: ui.View<Msg>, t: Theme)` | `Option<Intent>` on confirmation |

```blood
sidebar.initial(move items: Vec<model.Item>) -> State
sidebar.refresh(mut s: State)
sidebar.State.item(s: State, id: model.Id) -> Option<view model.Item> from { s }
sidebar.visible(s: State, height: f32) -> ui.ListAt
sidebar.root() -> ui.Id
tabs.initial() -> State
tabs.open(mut s: State, move tab: Tab)
tabs.remove(mut s: State, id: model.Id)
tabs.State.find(s: State, id: model.Id) -> Option<u64>
request.restore(snapshot: desktop.session.Snapshot) -> State
request.sidebar(width: f32) -> widget.split.Limits
request.limits(s: State, size: ui.Size) -> widget.split.Limits
notice.push(mut s: State, dialog: Dialog, origin: ui.Id, mut c: ui.Cmds<Msg>)
```

## Integration notes

- The desktop manifest declares the existing offline motion pin, AppKit selectors and Darwin counters. The widget package provides `blood` and `blood_light`.
- Blood 0.0.26 rejects `Cmds.scope` with `block_expand` for the owning parent message. [update.blood](update.blood) maps drained effects. Views use `View.scope`.
- The split grip reports local pointer positions as it moves. [request/update.blood](../request/update.blood) restores the current origin before applying each delta.
- Drag onto the center of a folder to move into it. Drop at the upper or lower edge to reorder. Escape abandons a drag. Cmd-/ opens the shortcut list.

## Verification on 2026-12-29

[Empty](../../../docs/design/screens/empty.png) · [Collection](../../../docs/design/screens/collection.png) · [Discard](../../../docs/design/screens/dialog.png)

The release app ran in a standard 1280×800 window with one process. `--measure` injects an in-memory session and a fixed folder answer. It posts a native click on the Open button as soon as the first frame presents. V1 measures from process start until the shell requests the picker. The worker loads the sample before the idle interval. V2 uses Darwin physical footprint. V3 divides process CPU time by elapsed time over about 2.05 seconds.

| Measure | First launch after build | Ten warm launches, median | Warm range |
| --- | ---: | ---: | ---: |
| V1 click | 563.118 ms | 134.690 ms | 127.403–136.763 ms |
| V2 idle | 47.531 MB | 47.703 MB | 47.498–47.826 MB |
| V3 one core | 0.027% | 0.081% | 0.023–0.102% |
| Idle frames | 0 | 0 | 0 |

The first launch missed 310 ms and 500 ms. An earlier build measured 604.035 ms. Caches were left intact, so a cache-cleared V1 remains open. The final app spent 559.347 ms before the first frame and 3.771 ms from that frame to the click response. The next useful measurement is a breakdown of process startup, window creation and first presentation.

The S3 stress fixture uses a separate floating panel with 10,000 rows. At 2560×1600 pixels it retained 90,592 KiB after scrolling, above 88 MB. This simulates the pixel count of 2×. The U9 timing measures headless outline frames and excludes GPU presentation. There is no sidebar in `main` to use as a like-for-like `profile --compare` baseline.

Computer Use returned `Computer Use was not approved to use bruno-blood`. Real panel selection and disk-backed reopening were not verified manually. The fake panel, session encode/decode, reopening with new ids and real host events were exercised separately.

### Release build and launches

```sh
tools/mac/app.sh apps/desktop/shell/.blood/build && tools/queue.sh alone sh -c 'for i in 0 1 2 3 4 5 6 7 8 9 10; do apps/desktop/shell/.blood/build/bruno-blood.app/Contents/MacOS/bruno-blood --measure || exit; done'
```

```text
ok: built desktop.main -> /var/folders/n6/44x_8zwx5lx_t27yqhwxrz4m0000gn/T/tmp.a1FSyZDFh3/bruno-blood.app/Contents/MacOS/bruno-blood
/var/folders/n6/44x_8zwx5lx_t27yqhwxrz4m0000gn/T/tmp.a1FSyZDFh3/bruno-blood.app: replacing existing signature
apps/desktop/shell/.blood/build/bruno-blood.app
frame_us=559347 click_us=563118 footprint_bytes=47530944 wall_us=2051006 cpu_us=557 idle_frames=0
frame_us=132733 click_us=135114 footprint_bytes=47793088 wall_us=2050790 cpu_us=469 idle_frames=0
frame_us=128691 click_us=132139 footprint_bytes=47498176 wall_us=2050905 cpu_us=643 idle_frames=0
frame_us=132172 click_us=134616 footprint_bytes=47743936 wall_us=2050754 cpu_us=1565 idle_frames=0
frame_us=123988 click_us=127403 footprint_bytes=47793088 wall_us=2050906 cpu_us=1514 idle_frames=0
frame_us=132067 click_us=134533 footprint_bytes=47580096 wall_us=2050911 cpu_us=1826 idle_frames=0
frame_us=132179 click_us=135684 footprint_bytes=47678400 wall_us=2050804 cpu_us=1766 idle_frames=0
frame_us=132949 click_us=135366 footprint_bytes=47645632 wall_us=2050770 cpu_us=1946 idle_frames=0
frame_us=131192 click_us=134256 footprint_bytes=47825856 wall_us=2050813 cpu_us=1788 idle_frames=0
frame_us=132945 click_us=136763 footprint_bytes=47612840 wall_us=2050816 cpu_us=2099 idle_frames=0
frame_us=130979 click_us=134763 footprint_bytes=47727552 wall_us=2050756 cpu_us=701 idle_frames=0
```

### Desktop suite

```sh
tools/queue.sh alone tools/blood.sh test apps/desktop --release --show-output
```

```text
query-v2 test scope=reaching release=true
desktop.shell.memory at 1280x800 pixels (depth 0, Direct) release
  pass cases=1
== 1280.0x800.0 before 1904KB
first frame 81792KB
after start +20ms 81888KB
after start +1119ms 30688KB
after start +10118ms 29184KB
after start end 28720KB
one redraw +24ms 85952KB
one redraw +1171ms 39408KB
one redraw +1192ms 34512KB
one redraw end 34496KB
scrolling peak 94448KB
after scroll +20ms 94448KB
after scroll +1211ms 43024KB
after scroll +10210ms 41552KB
after scroll end 41552KB

desktop.shell.memory at 2560x1600 pixels, the same pixel count as 1280x800 on a 2x screen (depth 0, Direct) release
  pass cases=1
== 2560.0x1600.0 before 1952KB
first frame 97040KB
after start +30ms 97136KB
after start +992ms 45904KB
after start +10220ms 41712KB
after start end 41248KB
one redraw +24ms 113344KB
one redraw +1073ms 61904KB
one redraw end 61904KB
scrolling peak 146192KB
after scroll +20ms 146176KB
after scroll +1106ms 94736KB
after scroll +10356ms 90592KB
after scroll end 90592KB

desktop.shell.memory of an empty window, and redraws faster or slower than one second (depth 0, Direct) release
  pass cases=1
blank first frame 75456KB
blank redraw every 530ms: low 84032KB high 84064KB
blank redraw every 2000ms: low 32592KB high 84032KB
blank redraw every 100000ms: low 32592KB high 32656KB
hidden 3 s 32784KB

desktop.sidebar.10,000 row sidebar frame and allocation budget (depth 0, Direct) release
  pass cases=1
frames=1000 rows=28000 max_nodes=32 allocations=0 ns_p50=16667 ns_p95=18584 ns_max=73500

ok listed=0 picked=51 executed=51 passed=51 failed=0 skipped=0 refused=0
```

### Workspace check, desktop lint and workspace lint

The final command exits 1 for the existing warning in `bench/server`. The preceding check and desktop lint commands exit 0.

```sh
tools/blood.sh check && tools/blood.sh lint apps/desktop && tools/blood.sh lint
```

```text
ok: check
ok: 0 lint findings
pkg/model/id.blood:17:1: advice lint[unmarked_copy] (model.Ids): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `model.Ids` under `"affine"` in `blood-lint.json`
pkg/model/contract/files.blood:5:71: advice lint[error_other_variant] (model.contract.FileErrorKind): public failure enum `model.contract.FileErrorKind` defines a catch-all `Other` variant | fix: name each failure case explicitly, or wrap an existing error type so callers can match without a catch-all
pkg/model/contract/load.blood:26:1: advice lint[large_copy_struct] (model.contract.LoadSecond): `@derive(Copy)` struct `model.contract.LoadSecond` is 80 bytes (limit 64 bytes) | fix: remove `Copy` from `@derive(...)` so values move instead of copying implicitly (parameters borrow by default), or allow `large_copy_struct` in blood-lint.json
pkg/model/contract/secrets.blood:17:44: advice lint[error_other_variant] (model.contract.SecretErrorKind): public failure enum `model.contract.SecretErrorKind` defines a catch-all `Other` variant | fix: name each failure case explicitly, or wrap an existing error type so callers can match without a catch-all
bench/server/reactor.blood:19:18: warning lint[silent_catch] (bench.server.accept): catch-all arm drops the failure: it neither fails again, reports it, nor returns an error value | fix: name the failures this arm expects, and let the rest propagate or report them
```
