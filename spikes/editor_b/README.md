# S2 · Blood editor B

**The editor met all three V6 limits in 30 offscreen runs.** The [rendered selection](thai.png) and [AppKit probes](#native-evidence) demonstrate Thai rendering and composition. A person still needs to exercise the actual macOS input sources. The [command transcript](results.txt) includes every measurement, all seven passing tests, check, lint and build results.

## V6 measurements

Each file has 50,000,000 bytes. Columns show medians and [min–max] across ten release runs per file. The scroll column uses the slowest of 64 frames from each run.

| JSON | Lines | First frame (ms) | Slowest scroll (ms) | Peak growth (decimal MB) | Largest growth / file |
|---|---:|---:|---:|---:|---:|
| V6 limit | | 1,000 | 33 | 200 | 4× |
| Dense numbers | 793,651 | 20.783 [20.238–21.860] | 1.864 [1.641–2.050] | 127.869 [127.795–127.959] | 2.56× |
| Single string | 1 | 14.261 [13.928–15.037] | 1.112 [0.976–1.768] | 121.029 [120.898–121.127] | 2.42× |
| Nested arrays, depth 24,609,312 | 781,249 | 23.875 [22.953–26.837] | 1.617 [1.352–2.103] | 127.230 [127.140–127.271] | 2.55× |

- The harness rotates the three [generated files](src/fixtures.blood) under the exclusive queue. Each measurement starts a fresh editor process. File generation precedes timing and the filesystem cache stays warm.
- [First frame](src/timing.blood) starts before `Fs.read_text` and ends after offscreen Metal completion at 948 × 560 pt, Retina. This includes UTF-8 validation, indexing, layout and drawing. It excludes process and surface creation, display refresh and physical input latency.
- Scroll events enter through `Window.post_event` and `poll_inputs`. Seven small steps alternate with a jump of one eighth of the file, horizontally for the single line. Assertions check movement, the last byte, a maximum of 15 rows and at most two scene nodes. There were 1,920 timed scroll frames.
- [Memory growth](src/footprint.blood) uses the editor process's lifetime peak physical footprint minus its physical footprint immediately before reading, via Darwin `proc_pid_rusage` v4. The generator runs in a separate process.
- [Typing](src/timing.blood) on line 5,000 of a 10,000-line document with a 1 MB string on line 9,999 took **1.234 ms median, 1.425 ms p95, 1.108–3.669 ms range**. We posted 270 events across ten runs, `EV_KEY` for spaces and `EV_TEXT` for the other ASCII, Thai and emoji scalars. The timer ends after the drawn frame and IME cursor update. Each insertion and visible row were checked.

## Reproduce on macOS

From the repository root, open the editable demo with one command. It starts on the empty string on line 4.

```sh
(cd spikes/editor_b && { test -d syntax || cp -R /Volumes/SSD1TB/caches/blood-src/v0.0.26/pkg/syntax ./syntax; } && BLOOD_OFFLINE=1 ../../tools/blood.sh run spike_editor_b.main)
```

The spike has a nested workspace so its lockfile stays here. The pinned offline mirror lacked the blobs for `syntax`. The command uses the unchanged local 0.0.26 sources as an ignored workspace member. The UI packages use the existing Blood cache. No network is required.

To run the checks, render the pictures and measure the release executable, run these commands from the repository root. Use the normal macOS Metal environment for the last two commands.

```sh
cd spikes/editor_b
test -d syntax || cp -R /Volumes/SSD1TB/caches/blood-src/v0.0.26/pkg/syntax ./syntax
export BLOOD_OFFLINE=1
../../tools/blood.sh test src --engine native
../../tools/blood.sh check
../../tools/blood.sh lint
mkdir -p .blood
../../tools/blood.sh build spike_editor_b.main -o .blood/editor
.blood/editor pictures
../../tools/queue.sh alone .blood/editor bench
```

## What needs a person typing

1. Select a Thai input source. Type `กั้น น้ำ ปู่ที่ เก็บ` in the empty string. Check the stacked marks, arrow steps, Shift selection, Backspace, Cmd+C and Cmd+Z / Shift+Cmd+Z. A Thai layout can commit scalars directly without a marked stage.
2. On a layout that supports dead keys, type Option+E then E. Check that the pending accent updates in place and the result is one é. Try cancellation and a second composition.
3. In Japanese Hiragana input, type `nihon`, press Space to convert, navigate candidates, then confirm 日本. Repeat and cancel. Check the panel position on the actual display after moving or scrolling the window. Candidate navigation should leave the committed text untouched.
4. Check the clipboard by pasting into a scratch field. The automated run never writes the desktop pasteboard or changes input sources.

## Boundaries of the experiment

- Only full rows fit. There is no wrap. Use a trackpad to pan horizontally or press End, including on line 9,999. The scroll unit is a line vertically and a UTF-8 byte snapped to a cluster horizontally. A monospace cell budget estimates the right edge before shaping.
- The gutter, syntax, selection, IME underline and caret share one retained input target. One `ui.TextField` per visible slice supplies the CoreText caret stops. The fields have no document history. `ui.doc.Document` holds committed text and undo/redo.
- The flat index stores a byte offset per line. A file open scans bytes for newlines and validates UTF-8. Only a viewport reaches shaping and `syntax.next`. Horizontal slices lack lexer state to their left. The benchmark tests rendering and navigation of JSON text, without parsing a JSON tree.
- Typing a non-tail edit copies the committed string in `ui.doc` and this spike rebuilds the offsets. The large file measurements are for viewing. Do not infer 50 MB edit latency from the 10,000-line sample.

## Native evidence

The [selection](thai.png) covers all 54 bytes of `กั้น น้ำ ปู่ที่ เก็บ`. Each band spans the full 32 pt line height at an 18 pt font. The next row mixes Thai, English, a leaf and a ZWJ sequence with a skin tone. Navigation uses extended graphemes. For instance, กั้ and น are two steps, น้ำ is one, and เก็บ takes three (เ, ก็, บ).

[Scene tests](src/update_tests.blood) exercise dragging, Shift+Left, the Cmd+C payload, replacement, undo, redo, scrolling, Thai and emoji movement and deletion, preedit, cancellation and commit. [Layout tests](src/layout_tests.blood) cover Home/End on a long line, horizontal clipping, wide emoji and CRLF.

The probe in [marked.blood](src/marked.blood) attaches an offscreen `UiMetalView` to the same Blood host as the frame. It directly invokes the AppKit text-input callbacks with synthetic strings, then calls `poll_inputs`, draws the result and asks AppKit for the candidate rectangle. It verifies that its origin matches the drawn caret and that only the subsequent commit adds to history. See [Thai](marked-thai.png), [acute accent](dead-key.png) and [Japanese](preedit.png). This uses the internal view class from 0.0.26 only in the probe. The actual editor depends on public Blood APIs. No visible window, keyboard capture or mouse automation was used.

## Recommended split

Use this viewport for `widget/editor/core` and share layout with a one-row field. Make selection state a collection of directed byte ranges with a primary range. The spike tests one range. Maintain a flat or block-based line index underneath it. Retain only the current viewport's text fields and reuse unchanged rows. Use `ui.doc` for normal-sized edits, with a separate read-only source of byte slices for U14. Add sparse lexer checkpoints for jumping into large tokens.

The most significant cost for large edits is the copy in `pkg/ui/doc/doc.blood:293` plus this experiment's full reindex. For very large editable bodies, measure an indexed piece table and use splice deltas to update affected blocks. For viewing 50 MB, this version holds the full validated string, line offsets and visible layout. It does not implement streaming or word wrap.

The following are design options only.

- For folding, keep collapsed line intervals and translate a visible row into a document line before slicing. The gutter can expose the skipped range.
- Keep search matches as byte ranges per document revision. Intersect matches with visible slices and paint background rectangles at the same caret stops as selection.
- Combine visible `{{name}}` spans with the syntax runs. Resolve only the colour from a versioned environment and invalidate affected rows when it changes. Keep values out of the rendered text.

## Blood 0.0.26 findings

| Symptom | Cause | What worked |
|---|---|---|
| Multicolour text cannot be supplied to `v.editor_in` | Its declaration takes one font and style. A canvas is built for strokes and triangles. | A single `v.stack` owns `on_input`, `paint_rect` and `paint_text` marks. This follows the bterm split between input and rendering. |
| Clicks around combining marks cannot be located by UTF-8 length | CoreText positions graphemes with variable advances and font fallback. | Use `TextField.layout`, `byte_x` and `hit` on the same visible text. |
| End on 200 leaf emoji put the caret beyond the viewport | A fixed grapheme count underestimated wide glyphs. | Use `std.text.grapheme_width` when clipping forward and when revealing the caret backward. |
| The composing clause cannot be located with `byte_x` on a field with active preedit | The field API only exposes committed byte offsets. | Splice a display-only line for shaping. Publish its caret via `Window.set_ime_cursor` and keep the UTF-16 replacement range relative to the original slice. `ui.app.run` hides this window. |
| `FakeShell.runs` missed painted text | The projected widget counts omit the flat GPU text marks. | Compare every declared mark with `ui.engine.encode_gpu` output and inspect native PNGs. |
| `window.is_open()` was false in the sandbox | This environment could not create the native Metal surface there. | The same binary worked with normal macOS graphics access. |
| `pkg add syntax --offline` reported `unable to read sha1 file` | The local mirror lacked the package blobs. | Use the pinned, unchanged `pkg/syntax` source in the spike workspace. |
