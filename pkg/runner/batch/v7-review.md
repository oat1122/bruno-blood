# Collection runner after review 3 · 2026-12-30

## V7

The two release clients ran in pairs on 127.0.0.1. The baseline was built from the starting worktree before the fixes. Each trial used 16 workers and sent 1,000 requests. Both clients required 1,000 passes, zero retries and zero cookie resends. The harness checked the server count after each trial. Worker intervals overlapped for 999 or 1,000 of the 1,000 requests in each current-client trial.

| Case | Before ms | After ms | Median change | Median peak MiB before / after |
| --- | ---: | ---: | ---: | ---: |
| Plain, 20 ms | 1348.694 / 1370.360 / 1341.749 | 1345.910 / 1352.179 / 1337.805 | -0.21% | 12.91 / 12.88 |
| Bearer, 20 ms | 1347.108 / 1358.315 / 1339.964 | 1342.198 / 1352.681 / 1354.171 | +0.41% | 13.23 / 13.20 |
| Every tenth 200 ms, 20 ms | 2746.694 / 2759.892 / 2761.237 | 2743.816 / 2743.756 / 2748.320 | -0.58% | 13.52 / 13.42 |
| Unchanged cookie, 20 ms | 1496.958 / 1496.326 / 1495.887 | 1484.132 / 1496.001 / 1492.098 | -0.28% | 13.05 / 12.97 |
| 3,000 other sites, 20 ms | 1350.890 / 1360.901 / 1350.409 | 1365.176 / 1359.874 / 1357.812 | +0.67% | 16.36 / 16.27 |
| One 5 s reply, 20 ms | 6351.224 / 6351.764 / 6352.127 | 6353.521 / 6329.515 / 6342.263 | -0.15% | 13.56 / 13.50 |
| Plain, 0 ms | 27.816 / 24.455 / 24.664 | 23.908 / 24.755 / 24.876 | +0.37% | 12.97 / 12.91 |
| Bearer, 0 ms | 23.834 / 24.869 / 24.217 | 24.338 / 24.170 / 24.397 | +0.50% | 13.17 / 13.12 |
| Every tenth 200 ms, 0 ms | 2057.975 / 2076.115 / 2063.462 | 2071.322 / 2063.379 / 2054.257 | <0.01% faster | 13.73 / 13.58 |
| Unchanged cookie, 0 ms | 25.482 / 25.659 / 26.831 | 24.996 / 23.875 / 23.919 | -6.78% | 13.06 / 13.16 |
| 3,000 other sites, 0 ms | 24.411 / 24.134 / 24.502 | 24.287 / 24.349 / 24.016 | -0.51% | 16.38 / 16.30 |

The paired changes range from a 6.78% reduction to a 0.67% increase. The separate client-only series below uses the command in V7. The historical medians are from the checks-before-redaction series. A wrapper repeated the client-only series after success and replaced its first log. The table uses the complete second series. The paired log was unaffected.

| Case | Historical median ms | Client-only trials ms | Median change ms |
| --- | ---: | ---: | ---: |
| Plain, 20 ms | 1410.797 | 1346.124 / 1354.841 / 1358.031 | -55.956 |
| Bearer, 20 ms | 1409.136 | 1348.652 / 1347.324 / 1356.740 | -60.484 |
| Every tenth 200 ms, 20 ms | 3000.521 | 2743.384 / 2756.929 / 2742.758 | -257.137 |
| Unchanged cookie, 20 ms | 1725.671 | 1481.260 / 1495.595 / 1491.298 | -234.373 |
| 3,000 other sites, 20 ms | 1403.578 | 1339.836 / 1359.206 / 1340.427 | -63.151 |
| One 5 s response, 20 ms | 6556.862 | 6355.838 / 6356.550 / 6353.617 | -201.024 |
| Plain, 0 ms | 22.751 | 26.922 / 23.462 / 24.751 | +2.000 |
| Bearer, 0 ms | 22.495 | 23.825 / 23.349 / 23.801 | +1.306 |
| Every tenth 200 ms, 0 ms | 2104.730 | 2065.260 / 2058.075 / 2055.300 | -46.655 |
| Unchanged cookie, 0 ms | 22.731 | 25.680 / 25.095 / 25.671 | +2.940 |
| 3,000 other sites, 0 ms | 23.173 | 23.345 / 23.642 / 23.894 | +0.469 |

All six delayed medians improved compared with the historical runs. Four immediate-response medians increased by 0.469–2.940 ms per 1,000 requests. An isolated trial skipped wire preparation during planning for literal addresses with no dynamic wire fields except a plain Bearer template. Across five pairs per case this cut coordinator allocations but changed the timing medians by +0.790 ms for plain, −0.126 ms for Bearer, −0.201 ms for a steady cookie and +0.760 ms for unrelated sites. The planner keeps the original preparation path.

## Cookie renewal

Starting with an empty jar, 1,000 GETs with 20 ms delay took 1,589.822 ms when the site gave a session once and 24,082.282 ms when it replaced the cookie on every reply. Each case passed 1,000 rows and made 15 extra requests.

The intermittent renewal fixture used 320 rows per run. The test compared each result with a serial run, including the final cookie jar and variable changes.

| Renew every | Requests | Resends | Most sends for one row | Serial ms | Batch ms |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 2 | 341 | 21 | 3 | 628 | 640 |
| 3 | 338 | 18 | 3 | 631 | 639 |
| 4 | 336 | 16 | 2 | 633 | 629 |
| 5 | 346 | 26 | 3 | 622 | 629 |
| 8 | 340 | 20 | 3 | 628 | 617 |
| 16 | 347 | 27 | 3 | 626 | 604 |

The 500 generated collections matched the serial runner across 11,875 rows, with 3,004 overlapping rows and 2,887 extra sends. A further 12 seeded suites combined fake Keychain waits, expiry, intermittent rotation and a silent host. They also compared the answering rows with individual sends. In the separate silent-host test, the first two reports arrived at 24 ms in both modes. The silent host timed out at 4,025 ms in serial mode and at 8,002 ms after a retry in parallel mode.

## Large replies and cancellation

The review client ran 16 requests with 16 workers and 5 ms server delay. Each 20 MB case used no cookie, a long fixture cookie and a one-digit cookie. Peak RSS includes timed stops and full runs. The 87 stop offsets included 15 that fell after completion and measured zero. Elapsed time runs from the call to cancel until the runner returns.

| Check | Timed stops | Maximum stop ms | Peak MiB | Full-run results |
| --- | ---: | ---: | ---: | --- |
| Five indexed `res('[k].id')` checks | 18 | 1.629 | 440.7 | 48 passed |
| Five whole-array `Contains` checks on objects | 18 | 5.565 | 440.7 | 48 failed as expected |
| Five whole-array `NotContains` checks on objects | 15 | 3.962 | 441.6 | 48 passed |
| Five whole-array `NotContains` checks on numbers | 15 | 12.468 | 538.0 | 48 passed |
| First object, `res.body[0]` | 9 | 2.247 | 441.6 | 48 passed |
| JSON encoded twice as a string, 0.5, 1 and 2.5 MB | 12 | 10.269 | 52.2 | Stops only |

The queued-answer test retained 95 answer statuses and returned in 1 ms after stop with 2.5 MB per response. Interrupted redaction replaces an incomplete body with an omission notice and preserves the original byte count.

The original review client looks for the string `Product` as an element of an array of objects. The two `NotContains` cases use the same operand to exercise a successful check. Large whole-body checks reserve the shared decoding allowance for one response at a time. The HTTP workers continue receiving other responses.

## Commands

Build the baseline client before changing the runner, save it as `.blood/before`, then build the current client. The measurement scripts use the machine-wide exclusive queue. Local copies of the review client and server, their argument matrix and the full logs are under `pkg/runner/batch/.blood/run5/` in the measurement worktree.

```sh
base=pkg/runner/batch
d=$base/.blood/run5
tools/blood.sh build bench.server.main --opt 3 -o "$base/.blood/server"
bash "$base/offline.sh" delay
bash "$base/offline.sh" build
QUEUE_WAIT=300 tools/queue.sh alone sh "$base/series.sh" before client
QUEUE_WAIT=300 tools/queue.sh alone sh "$base/series.sh" client
bash "$d/stage.sh" build runner.serve.main serve
bash "$d/stage.sh" build runner.batch.main client
QUEUE_WAIT=300 tools/queue.sh alone sh "$d/bench.sh" "$d/matrix"
```
