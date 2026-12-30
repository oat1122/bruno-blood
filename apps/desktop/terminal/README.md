# desktop.terminal

The panel keeps its histories in the window. Shells live in one worker, which sends a single block of output at a time and waits for `Next`. Closing sends `Look`; the host hands the `Jobs` that comes back to `on` as `Answered`, which closes shells with nothing under them and asks about the others.

## Public API

```blood
namespace desktop.terminal

pub fn initial() -> State
pub fn visible(s: State) -> bool
pub fn is_open(s: State) -> bool
pub fn asking(s: State) -> bool
pub fn height(s: State, room: f32) -> f32
pub fn focus() -> ui.Id
pub fn draw(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme, room: f32)
pub fn dialog(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme)
pub fn on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>) -> Action
pub fn settle<M>(mut s: State, mut sh: ui.Window, mut scene: ui.Scene<M>) -> bool needs { ui.WindowHost }
pub fn wakeup(s: State) -> Option<u64>
pub fn orders(mut s: State) -> Vec<Order>
pub fn receive(mut s: State, move event: Event)
pub fn login() -> Login needs { std.sys.Env }
pub fn wake(writer: std.os.Fd) needs { std.os.Libc }
pub fn work(user: Login, orders: std.sync.Channel<Order>, reader: std.os.Fd, send: |move Event| -> ())
    needs { pty.PtySys, std.os.Libc, Groups }
```

[State, Msg and Action](state.blood) belong to the view. [Order and Event](work.blood) cross the channel. [Login](process.blood) is captured before forking. [Groups](groups.blood) is a Darwin extern service.

## Verification

```sh
tools/blood.sh check --all-errors apps pkg bench vendor/brotli vendor/lua vendor/yaml
tools/blood.sh lint apps/desktop/terminal
tools/blood.sh test apps/desktop/terminal
tools/queue.sh alone tools/blood.sh test apps/desktop/terminal --release --show-output
tools/blood.sh build apps/desktop --release --opt 3 -o Bruno
```

The test fixtures use temporary homes and local shells. The speed test measures per-block VT processing, headless layout and frame encoding. It excludes Metal presentation and the rest of the app. The memory numbers during output sum the test host and login shell. The eight-shell CPU sample sums those shells and the host.
