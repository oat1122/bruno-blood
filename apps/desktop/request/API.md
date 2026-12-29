# Request frame integration

The names below live in `desktop.request.http`. Keep one `State` per open document. The authoritative, edited `model.Request` is `state.document`. The frame supplies `state.known: Vec<str>` with the names visible in the active environment. Never pass secret values or log UI messages.

```blood
initial(move document: model.Request, move ids: model.Ids) -> State
address<M: std.Storable>(s: State, mut v: ui.View<M>, layout: Bar, wrap: |move Msg| -> M)
draw(s: State, mut v: ui.View<Msg>, layout: Layout)
popup(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme)
on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>) -> Action
settle<M>(mut s: State, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> Turn
    needs { ui.WindowHost, widget.editor.core.rows.Shape }
```

## Shell changes

Add these fields to `desktop.shell.State` and `desktop.shell.Msg` respectively.

```blood
priv editors: Vec<desktop.request.http.State> = []
Http { id: model.Id, msg: desktop.request.http.Msg }
```

Clear editors when replacing the collection. Remove the editor by document id when closing its tab. In `open_tab`, after resolving the document and before opening the tab, initialize only once.

```blood
if s.editors.find_index({ e => e.document.id == id }).is_none() {
    let .Some(i) = s.documents.find_index({ d => d.id == id }) else { return }
    s.editors.push(desktop.request.http.initial(s.documents[i].clone(), s.ids.split(10000000)))
}
```

In `workbench`, replace the address and frame calls inside `content`. Retain the existing pulse sibling. The second callback is the response agent's slot. Remove the shell's duplicate Cmd-Enter binding.

```blood
let id = tab.id
let .Some(e) = s.editors.find_index({ x => x.document.id == id }) else { return }
let editor = s.editors[e]
desktop.request.http.address(editor, mut v, desktop.request.http.Bar {
    theme: t.clone(), width: total.w, running: tab.job.is_some()
}) { move msg => .Http { id, msg } }
v.col("frame", ui.Box.fill()) { mut v =>
    desktop.request.panes(s.frame, mut v, desktop.request.Layout {
        size: panes, theme: t.clone(), stamp: tab.stamp.clone()
    }, frame_msg, |mut v, move size| {
        v.scope("http", |move msg: desktop.request.http.Msg| -> Msg { .Http { id, msg } }) { mut child =>
            desktop.request.http.draw(editor, mut child, desktop.request.http.Layout { theme: t.clone(), size })
        }
    }, |mut v, move _size| { desktop.response.draw(mut v, t, tab.stamp) })
}
```

In the root stack after `body` and before shell popups and dialogs, add the request menu.

```blood
let id = s.tabs.active
if s.editors.find_index({ x => x.document.id == id }) is .Some(e) {
    v.scope("picker", |move msg: desktop.request.http.Msg| -> Msg { .Http { id, msg } }) { mut child =>
        desktop.request.http.popup(s.editors[e], mut child, t)
    }
}
```

Add the following arm to `shell.on`. Both Send and Cancel use the frame's existing toggle. Keep its job guard for delayed messages.

```blood
.Http { id, msg } => {
    let .Some(e) = s.editors.find_index({ x => x.document.id == id }) else { return }
    let action = scoped(mut c, |move m: desktop.request.http.Msg| -> Msg { .Http { id, msg: m } }) {
        mut child => desktop.request.http.on(mut s.editors[e], move msg, mut child)
    }
    let .Some(i) = s.tabs.find(id) else { return }
    match action {
        .Changed => edited(mut s, e)
        .Send if s.tabs.opened[i].job.is_none() => c.send(.Send(id))
        .Cancel if s.tabs.opened[i].job.is_some() => c.send(.Send(id))
        _ => {}
    }
}
```

Use this bridge with the current shell's separate documents array. A frame that sends and saves directly from `editor.document` can avoid cloning on each edit.

```blood
priv fn edited(mut s: State, e: u64) {
    let doc = s.editors[e].document
    let id = doc.id
    let .Some(i) = s.tabs.find(id) else { return }
    let .Some(d) = s.documents.find_index({ x => x.id == id }) else { return }
    s.documents[d] = doc.clone()
    s.tabs.opened[i].method = doc.method.clone()
    s.tabs.opened[i].url = doc.url.clone()
    s.tabs.opened[i].dirty = true
    s.revision += 1
}
```

In `shell.turn`, after `sample_scene` and before restoring the slot, settle exactly once. Handle dirty state before draining jobs. The editor only needs another turn when it reports one or invalidates the scene.

```blood
let id = s.tabs.active
if s.editors.find_index({ x => x.document.id == id }) is .Some(e) {
    let root = ui.key("root").child("body").child("main").child("panels").child("right")
    let scope = root.child("work").child("content").child("frame").child("split").child("left").child("http")
    provide { widget.editor.core.rows.Shape.Host } {
        let turn = desktop.request.http.settle(mut s.editors[e], mut slot.sh, mut slot.session.scene, scope)
        if turn.changed { edited(mut s, e) }
        if turn.again { r.wake_now() }
    }
}
```

For the file worker, wrap the same request in `collection.format.Document.Request` and call `collection.edit.save(path, mut document)?`. Return the settled request to the matching editor and catalog when their revision still matches. Preserve newer edits if the save completes late. A newly typed secret stays `Sensitive.Unsaved` until the secret layer stores it.

API READY
