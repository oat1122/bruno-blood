# S2 review — MUST FIX

**Build on A’s document storage and wrapping, with B’s display-only IME composition and text-field geometry.** Neither spike is ready to become the shared editor unchanged.

### Claims and acceptance criteria

| Claim | Verdict | Evidence |
|---|---|---|
| A1. JSON colour, gutter, caret, mouse/keyboard selection, copy, undo/redo, scrolling | PARTLY | Existing headless tests pass. Wrap and colouring defects below. |
| A2. Thai, mixed text, whole-grapheme editing, unclipped marks | PARTLY | `select.png` and `plain_1x.png` show intact sample marks. Grapheme edge cases fail. |
| A3. macOS marked text | PARTLY | Repeated conversion and cancellation without selection pass. Selection and external changes lose text. Real input sources remain unverified. Manual command `tools/blood.sh run spike_editor_a.main` |
| A4. Six 50 MiB cases, 2–12 ms, ≤2.8×, reported scroll outliers | PARTLY | Six generators and screenshots exist. No timing transcript committed. First frame reads 256 KiB. Offscreen layout occurs. The reported two slow frames exceed V6. |
| A5. 32–64 KiB pieces and claimed typing medians | PARTLY | `store/chunk.blood:9–12` permits smaller pieces. Timing figures unverified. The long-line benchmark misses its target. |
| A6. Folding, search and variable-colour design | FALSE | No design report in the reviewed commit. B documents all three. |
| B. Opening 14–24 ms, ≤2.6×, typing 1.2 ms | TRUE | `results.txt` records medians 14.261–23.875 ms, maximum growth 2.56×, typing 1.234 ms, worst scroll 2.103 ms. |
| B. Whole-document copy | PARTLY | Blood `pkg/ui/doc/doc.blood:293` copies non-tail edits. Appends have a fast path. B rebuilds the line index. |

### Reproduced defects

Fixed seed `20261229`, 20,000 operations. **Text and LF line counts matched throughout. 378 caret comparisons failed.** The oracle includes lone CR, CRLF, tabs, Thai, joined emoji, empty documents and piece boundaries.

All paths below are relative to `spikes/editor_a/`. Test references omit `_tests.blood`.

| Code | Input → actual / expected | Failing test |
|---|---|---|
| `core/editor.blood:47` | Insert ZWJ between 👩 and 💻 → caret byte 7 / 11 | `core/differential:101,108` |
| `store/chunk.blood:69` | ก with 22,000 marks → Right stops at 32,766 / 66,003 | `core/differential:115` |
| `core/editor.blood:74` | Select `bc` in `abcd`, compose, cancel or commit then undo → `ad` / `abcd` | `core/composition:25,35` |
| `core/editor.blood:97` | Compose `ka` in `xy`, externally prepend `X`, commit か → `Xかay` / `Xxかy` | `core/composition:46` |
| `rows/row.blood:34` | 93 columns followed by CRLF and `y` → 3 rows / 2 | `pane/pane:154` |
| `pane/pane.blood:145` | End at wrap, type, undo → next row start / previous row end | `pane/pane:180` |
| `store/chunk.blood:68` | 32,768 backslashes inside JSON string → subsequent numbers painted as string / numeric | `pane/jump:33` |
| `rows/row.blood:78` | Jump to byte 30,000 → measures invisible Thai prefix / skip it | `pane/jump:41` |
| `measure/run.blood:64` | Long-line benchmark click → line index 7012 / 7001 | `measure/target:15` |

**Passed attacks:** jumping into a 5 MB string containing `\"`, `//` and braces, reverse selection across a wrap with undo, one million empty lines, repeated IME replacement and cancellation without selection.

**Undo memory:** 10,000 independent single-letter middle insertions into 50 MiB reserved 1,572,864 bytes for history. Process footprint increased 1,638,424 bytes.

### Production decision

The 5 ms versus 1.2 ms comparison mixes workload and design. A redraws a wrapped 1200×800 Thai-heavy viewport over 1,000 keys. B draws 15 unwrapped rows at 948×560 over 27 keys per run. A also repeatedly calculates wrap positions and scans caret stops. The measurements cannot establish how much each factor costs.

Keep A’s incremental storage, add bounded history, grapheme-safe seams, revision-aware composition, cached wrapped rows and lexer checkpoints. Use B’s shaped caret geometry. Give U14 a read-only incremental source. Represent folds as hidden intervals, search as revision-indexed ranges and variable colours as visible overlays. Benchmark identical fixtures and assert the edited line.

### Exact results

34/44 editor tests passed, plus the memory test. The separate benchmark-target test failed. All final runs had `refused=0`.

```text
entries=10000 history_bytes=1572864 base=133693968 current=135332392 peak=135332392

ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

```text
listed=0 picked=44 executed=44 passed=34 failed=10 skipped=0 refused=0
ok: check
ok: 0 lint findings
```

Final command `tools/blood.sh test spikes/editor_a/measure/target_tests.blood --engine native`

```text
query-v2 test scope=reaching
spike_editor_a.measure.keys long line click lands in the 1 MiB line (depth 0, Direct) native
  fail cases=1: blood failure: assert failed in spike_editor_a:spike_editor_a.measure.keys long line click lands in the 1 MiB line (spikes/editor_a/measure/target_tests.blood:15)
7012 != 7001

  rerun: blood test 'spike_editor_a.measure.keys long line click lands in the 1 MiB line' --engine native
listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

Only test files changed. No commit, interactive window, clipboard access or heavy benchmark run.