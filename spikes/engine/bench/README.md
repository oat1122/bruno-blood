# Reproducing S7

Run from the workspace root on this Mac. All generated workspaces and binaries live under `spikes/engine/.blood`. The only network target is the unmodified repository fixture on 127.0.0.1 port 18080. The pinned source and oha executable are local. The scripts need the installed macOS shell tools, curl and jq. Process accounting and sampling require access to the child processes.

## Build and check

```sh
export BLOOD_OFFLINE=1
d=spikes/engine
mkdir -p "$d/.blood"
tools/blood.sh build bench.server.main --opt 3 -o "$d/.blood/server"
tools/blood.sh build spike_engine.main --opt 3 -o "$d/.blood/engine"
sh "$d/bench/stock.sh"
sh "$d/bench/ramp.sh"
tools/blood.sh test "$d"/*_tests.blood "$d"/*/*_tests.blood --release
tools/blood.sh check
tools/blood.sh lint "$d"
tools/blood.sh lint
```

## Measure

Each invocation of `server.sh` uses a fresh fixture and stops just that child on exit. `compare.sh` takes the queue independently for each setting. Leave the surrounding shell outside the queue. Code 75 means wait and retry the queued command. Keep the harness and binaries unchanged while measuring.

```sh
tools/queue.sh alone bash "$d/bench/server.sh" bash "$d/bench/baseline.sh"
tools/queue.sh alone bash "$d/bench/server.sh" bash "$d/bench/pilot.sh"
bash "$d/bench/compare.sh"
tools/queue.sh alone bash "$d/bench/capacity.sh" > "$d/.blood/capacity.jsonl"
bash "$d/bench/report.sh" "$d"/.blood/c50-t{1,10,2}.jsonl "$d"/.blood/c500-t{1,2}.jsonl
```

The primary settings use one or two workers on both sides. At 50 connections an additional comparison uses the fastest engine configuration against oha's local default of ten runtime workers. The file suffix is the **oha** worker count. Each setting has a one-second server warm-up and ten pairs of fresh processes in alternating AB/BA order. Each client generates load for three seconds, then drains outstanding requests. Both use keep-alive HTTP/1.1 without pipelining, the same GET, Host, Accept and User-Agent values, no compression and a 5 s timeout. The setup and drain time reported by each client stay in its measurement. The histogram is always on.

Every trial resets the workload counter. The engine checks the status and complete decoded body length on every response. The oha JSON must have only 200 statuses, no errors and exactly 11 bytes per success in aggregate. Its JSON exposes only a total for body bytes. For either client a different server count invalidates the trial. `check.jq` also rejects warm allocation, extra dials, cancellations and errors for the engine. `report.sh` verifies the pairing and computes the median and min–max of each per-run metric and ratios of medians. To reproduce the archived tables, omit the paths for the comparison or run the following for the changes.

```sh
bash "$d/bench/report.sh"
bash "$d/bench/report.sh" "$d"/bench/results/{stock,rw,cache}50.jsonl
```

## Startup and accounting

- The kernel's listen limit is 128. The engine admits at most 96 first exchanges at once. The stock driver loads in groups of 50. At 50 connections the launcher imposes no pause. At 500, `ramp.blood.in` counts socket descriptors of its own child via `proc_pidinfo`. Both sides trigger a pause after 24 new sockets. After a 300 µs pause for the listener the launcher counts again and resumes the client. It stops monitoring at 500. The measured interval includes this cost.
- The launcher refuses oha with more than two workers above 100 connections. On this Mac, ten workers could create sockets faster than the launcher could observe and stop the child. [Both failed attempts](results/startup.txt) are excluded from the comparison.
- The externally observed batch size depends on scheduling. A missing target or a measured batch over 100 rejects the run. The report also rejects an observation above 500 sockets, since the descriptor count covers all socket types. Retain the rejected pair separately and repeat both clients in the same order. The pilot first exercises oha with only 96 sockets. Oha's burst-rate mode also throttled the steady state, so it is excluded.
- The launcher uses an explicit argument vector and only `LC_ALL=C` in the child environment. CPU is the child's user plus system time from Darwin `wait4` divided by verified successes. Switches are voluntary plus involuntary per process. Peak is `ri_lifetime_max_phys_footprint` from `proc_pid_rusage` V4 before reaping, in bytes. RSS is separate. This excludes the measuring parent and the fixture. The fixture's CPU is the change in `ps` CPU time around each run. Cores are CPU seconds divided by measured seconds. The fixture's control routes are excluded from request counts.
- The startup guard uses SIGSTOP and SIGCONT. Wrapping a stopped process with `/usr/bin/time -l` produced a premature 0.09 s result during development. The launcher now waits for actual exit without reaping, reads peak footprint, then collects the exit status and usage. For a 50-connection uninterrupted cross-check, separate runs gave 0.22 user, 2.75 system and 1,917,264 peak bytes with time versus 0.221212 user, 2.768232 system and 1,933,648 bytes with the launcher. The stock and incremental experiments at 50 use time directly and never stop a client.

## Isolating changes and profiling

`stock.sh` stages Blood 0.0.26's unmodified http package and local dependencies in an isolated workspace. `variants.sh` stages copies of the current spike, removes header reuse for v2 and changes read/write back to recv/send for v1. The name `rw` is an alias for v2 used in the last pair. These rebuilds retain subsequent validation and cleanup fixes. The measured increments were collected during development.

```sh
bash "$d/bench/variants.sh"
for pair in 'stock v1 stock50' 'v1 v2 rw50' 'rw v3 cache50'; do
    set -- $pair
    tools/queue.sh alone bash "$d/bench/server.sh" bash "$d/bench/pairs.sh" 50 1 1 5 "$1" "$2" > "$d/.blood/$3.jsonl"
done
for name in stock v1 engine; do
    tools/queue.sh alone bash "$d/bench/server.sh" bash "$d/bench/profile.sh" "$name"
    tools/queue.sh alone bash "$d/bench/server.sh" bash "$d/bench/sample.sh" "$name" 50
done
```

The profile command is `tools/blood.sh profile spike_engine.main --lines --runs 1 --no-checksum -- 50` in the corresponding workspace. `sample.sh` runs `/usr/bin/sample` for two seconds at a 1 ms interval against the release client and checks the server count again. Profiled runs are separate from the comparison.
