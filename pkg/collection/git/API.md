# collection.git

Run on a worker. Call `surroundings()` on the main thread and `discover(around)` once, then use `provide { Mac(installation) } { … }` with the host services. The `Git` service keeps raw argv and raw output inside this namespace. The test layer is `Scripted`. No package changes are required.

All functions fail with `Problem { reason: Reason, message: str, cut: bool }`. Show the message as plain text. Refresh status after any attempted write, including cancellation. A late failure may occur after Git has written a commit or the remote has accepted a push. Never retry a write automatically.

## Signatures

`surroundings` needs `std.sys.Env`, and `discover` needs `std.sys.Process, std.sys.Fs`. All repository functions need `Git`. A star means they also need `std.sys.Fs`. The transport validator is pure.

```text
surroundings() -> Surroundings
discover(around) -> Installation
address(url: str) -> Privacy
find(folder: str) -> Option<Repo>
init(folder: str) -> Repo
clone(address_text: str, to: str, t: Transfer) -> Repo *
risks(repo: Repo) -> Vec<Risk> *
status(repo: Repo) -> Status *
diff(repo: Repo, path: str, side: Side) -> Diff
stage(repo: Repo, paths: Vec<str>) -> () *
unstage(repo: Repo, paths: Vec<str>) -> () *
commit(repo: Repo, message: str, paths: Vec<str>) -> Commit *
log(repo: Repo, skip: u64, count: u64) -> History
branches(repo: Repo) -> Vec<Branch>
create_branch(repo: Repo, name: str) -> ()
switch_branch(repo: Repo, name: str) -> ()
remotes(repo: Repo) -> Vec<Remote>
add_remote(repo: Repo, name: str, url: str) -> Privacy
set_remote(repo: Repo, name: str, url: str) -> Privacy
remove_remote(repo: Repo, name: str) -> ()
fetch(repo: Repo, remote: str, t: Transfer) -> ()
pull(repo: Repo, policy: Policy, t: Transfer) -> Pull *
push(repo: Repo, t: Transfer) -> ()
conflict(repo: Repo, path: str) -> Sides *
resolve(repo: Repo, reviewed: Sides, text: str) -> () *
resolve_deleted(repo: Repo, reviewed: Sides) -> () *
finish_merge(repo: Repo, message: str) -> Commit *
abort_merge(repo: Repo, proof: Option<AbortProof>) -> () *
```

## Opening a folder

1. `find` returns the enclosing worktree and collection prefix, or None outside a worktree. `init` expects an existing folder. Clone needs a new absolute destination. Discovery looks for Git 2.45 or newer and checks developer tools before using Apple's launcher.
2. Call `risks` before trusting the folder. Show the setting names, hooks and submodule warning. Ask the person whether they trust this repository and its programs **before enabling writes or transfers**. Ask again if the folder or configuration changes. Fail closed if inspection fails.
3. Reads suppress optional locks, the filesystem monitor, hooks, paging, lazy fetches and submodule recursion. Status and diff override configured filter commands and requirements. Diffs suppress external diff and text conversion. This can show raw files as changed in repositories that depend on filters.
4. Inspection is a snapshot. Git still reads configuration, includes, attributes, object stores and filesystem paths. The scan does not certify the executable, PATH, global configuration, SSH setup or the owner of the folder. Writes can invoke hooks, filters, signing tools and merge drivers. Transfers can invoke SSH, credential helpers, local remote programs and URL rewrites. Confirm the destination and whether plain HTTP is acceptable. Trust a local source before cloning it. Prefer a credential helper over secrets in URLs, which Git may store on disk. Use only the redacted display addresses from `remotes`, never as replacement URLs.
5. Serialize writes per worktree and avoid concurrent edits from other programs. Keep the original `Repo` unchanged. A second process can alter a file between a check and a write.

## Editing

- Paths are individual, root-relative UTF-8 names from `Status.files`. Preserve bytes including newlines and leading punctuation. `prefix` includes a trailing slash for nested collections. `outside` counts other records. A rename crossing the boundary appears once. Refresh from `find(repo.root)` for a whole-worktree review.
- XY columns use Git's porcelain v2 single-letter codes. A dot means unchanged, a question mark means untracked. `previous` is the original name. Select the destination of a staged rename. Empty branch names indicate detached HEAD. `unborn` means there is no first commit.
- Commit takes current content of selected files. Files with a separate staged version must be handled separately in Git. Other staged files remain staged. Unstage only changes the index. Switch refuses to overwrite ignored files.
- `Side.Staged` compares index to HEAD and `Side.Working` compares working files to index. Line numbers start at one. Zero denotes an absent side. Binary files have no text hunks. Log pages are newest first.
- Read limits are 8 MiB stdout and 128 KiB stderr per child. Status returns up to 100,000 changes, diff up to 100,000 patch rows. Incomplete records are omitted. Check `Status.cut`, `Diff.cut` and `History.cut`. Other operations report `Reason.Cut`. Invalid UTF-8 in structured text fails with `Malformed`. Binary conflicts require an external resolution.

## Transfers and merges

- Use a fresh `Transfer {}` per call. A worker reads `t.stop` and publishes the latest Git phase percentage to `t.percent`. Call `t.stop.store(true, .Release)` from another task and read progress with `.load(.Acquire)`. Percentage can restart at each phase. Completion comes from the call result. The engine drains both pipes and stops the process group. Clone cleans up only its own new destination.
- Branch names from `branches` are full refs. Pass a short branch name when creating or switching. Push and pull use the current branch's upstream, defaulting to the same name on origin. First push sets the upstream. Multiple effective URLs for one direction are refused. Fetch updates remote-tracking branches without pruning.
- Use `Policy.FastForward` by default. Only pass `Policy.Merge` on explicit request. Pull fetches then merges FETCH_HEAD with a clean tree, bypassing pull.rebase. Refresh after `Pull.Updated`. On `Pull.Conflicted(proof)`, retain the proof while displaying conflicts.
- Load `conflict`, edit a copy of `marked`, then pass the original `Sides` to `resolve`. A missing stage is None. Resolution compares the reviewed content before replacing and staging the file. `resolve_deleted` agrees with the side that deleted the file. Review the entire index before `finish_merge`. Abort only accepts an unchanged merge with the proof from this session. Without it the engine refuses to guess whether local work was present.
