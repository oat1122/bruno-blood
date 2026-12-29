# Gallery and widget API

Run `sh pkg/widget/control/gallery.sh` from the repository root on macOS to regenerate both 2× PNGs. The script stages the widget sources in an isolated test workspace so its test root can provide `ui.WindowHost`. All packages resolve offline.

## Integration

- Give controls stable keys. Use `Button.symbol` for an icon-only button and keep `Button.label` for VoiceOver. Apply field changes to the original `ui.TextField` with `apply_change`. A secret field displays one bullet per grapheme.
- Draw overlays as siblings in a viewport-sized stack. Call `Stack.push` with the previous focus ID and the new dialog ID. Draw dialogs in opening order. Call `Stack.pop` on close or Escape.
- Give `Menu.open` the popup ID, trigger ID and `Anchor.Mouse` or `Anchor.Under`. For search, draw the trigger with `select` and set `Open.mode` to `.Select`. Forward messages to `Menu.on` and use the returned item ID.
- Reserve 26 pt for the grip and pass the remaining extent in `Limits`. Use `State.position` for layout and forward divider messages to `State.on`.
- Start with `p.on(.Travelling, w.now_ns)`. Join `p.wakeup(w.motion.pref)` into the host wakeup. After updating the scene clock and before stepping, call `p.tick(mut w, canvas_id)` with the fully scoped ID of `Path.key`. Dispatch `.Arrived`, `.Failed` or `.Idle` on completion, failure or cancellation. Invalidate the scene for changes made outside the regular update handler.

## `widget.theme`

```blood
pub fn blood() -> Theme
pub fn blood_light() -> Theme
pub fn themes() -> Vec<(str, Theme)>
pub fn Theme.window(t: Theme) -> ui.Theme
pub fn Theme.mono(t: Theme) -> ui.Font
```

## `widget.control`

```blood
pub fn button<M>(mut v: ui.View<M>, t: widget.theme.Theme, b: Button, move msg: M)
pub fn badge<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, text: str)
pub fn tooltip<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, text: str)
pub fn toast<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, notice: Notice, move dismiss: M)
pub fn progress<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, label: str, width: f32, fraction: f32)
pub fn key_row<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, label: str, shortcut: str)
pub fn field<M>(mut v: ui.View<M>, t: widget.theme.Theme, item: Field, f: ui.TextField, send: |move ui.FieldChange| -> M)
pub fn icon<M>(mut v: ui.View<M>, symbol: Icon, ink: ui.Color)
pub fn tabs<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, items: [Tab], active: u64, pick: |u64| -> M)
pub fn checkbox<M>(mut v: ui.View<M>, t: widget.theme.Theme, item: Toggle, move msg: M)
pub fn switch<M>(mut v: ui.View<M>, t: widget.theme.Theme, item: Toggle, move msg: M)
```

## `widget.overlay`

```blood
pub fn Stack.new() -> Stack
pub fn Stack.push<M>(mut s: Stack, mut cmds: ui.Cmds<M>, origin: ui.Id, layer: ui.Id)
pub fn Stack.pop<M>(mut s: Stack, mut cmds: ui.Cmds<M>)
pub fn Stack.depth(s: Stack) -> u64
pub fn dialog<M: std.Clone + std.Storable>(mut v: ui.View<M>, t: widget.theme.Theme, panel: Panel, move close: M, body: |mut ui.View<M>| -> ())
pub fn Menu.new() -> Menu
pub fn Menu.open<M>(mut s: Menu, items: [Item], info: Open, mut cmds: ui.Cmds<M>)
pub fn Menu.on<M>(mut s: Menu, items: [Item], move msg: Msg, mut cmds: ui.Cmds<M>) -> Option<u64>
pub fn menu<M: std.Clone + std.Storable>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, s: Menu, items: [Item], send: |move Msg| -> M)
pub fn select<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, label: str, move open: M)
pub fn popover<M: std.Clone + std.Storable>(mut v: ui.View<M>, t: widget.theme.Theme, panel: Panel, close: M, body: |mut ui.View<M>| -> ())
pub fn panel_id(id: ui.Id) -> ui.Id
```

## `widget.split`

```blood
pub fn State.new(size: f32) -> State
pub fn State.position(s: State, l: Limits) -> f32
pub fn State.on(mut s: State, msg: Msg, l: Limits)
pub fn divider<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, label: str, axis: Axis, s: State, l: Limits, send: |Msg| -> M)
```

## `widget.graphic`

```blood
pub fn brush(mut c: ui.canvas.Ctx, ink: ui.Color)
pub fn underline(mut c: ui.canvas.Ctx, ink: ui.Color, span: (f32, f32))
pub fn stamp<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, status: Option<(str, ui.Color)>)
pub fn drop<M>(mut v: ui.View<M>, t: widget.theme.Theme, key: str, size: f32, state: Drop)
pub fn enter<M>(mut v: ui.View<M>, key: str, curve: ui.motion.Curve) -> f32
pub fn hatch(mut c: ui.canvas.Ctx, t: widget.theme.Theme, range: (f32, f32))
pub fn Pulse.new() -> Pulse
pub fn Pulse.on(mut p: Pulse, phase: Phase, now_ns: u64)
pub fn Pulse.wakeup(p: Pulse, pref: ui.MotionPref) -> ui.Wakeup
pub fn Pulse.tick<M>(mut p: Pulse, mut w: ui.Scene<M>, id: ui.Id)
pub fn pulse<M>(mut v: ui.View<M>, t: widget.theme.Theme, path: Path, p: Pulse)
```
