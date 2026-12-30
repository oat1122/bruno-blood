# collection.git

Run on a worker. Call `surroundings()` on the main thread and `discover(around)` once, then use `provide { Mac(installation) } { … }` with the host services. The `Git` service keeps raw argv and raw output inside this namespace. The test layer is `Scripted`. No package changes are required.

All functions fail with `Problem { reason: Reason, message: str, cut: bool }`. Show the message as plain text. Refresh status after any attempted write, including cancellation. A late failure may occur after Git has written a commit or the remote has accepted a push. Never retry a write automatically.

## Signatures

`surroundings` needs `std.sys.Env`, and `discover` needs `std.sys.Process, std.sys.Fs`. All repository functions need `Git`. A star means they also need `std.sys.Fs`, two stars `std.sys.Fs, model.contract.Files`. `fingerprint` needs only `std.sys.Fs` and does not fail. The transport validator is pure.

```text
surroundings() -> Surroundings
discover(around) -> Installation
address(url: str) -> Privacy
find(folder: str) -> Option<Repo>
init(folder: str) -> Repo
clone(address_text: str, to: str, t: Transfer) -> Repo *
risks(repo: Repo) -> Vec<Risk> *
programs(repo: Repo) -> Programs *
status(repo: Repo) -> Status *
diff(repo: Repo, path: str, side: Side) -> Diff
stage(repo: Repo, paths: Vec<str>) -> () *
unstage(repo: Repo, paths: Vec<str>) -> () *
commit(repo: Repo, message: str, paths: Vec<str>) -> Commit *
fingerprint(repo: Repo, path: str) -> Option<Fingerprint>
discard(repo: Repo, reviewed: Vec<Change>) -> () **
log(repo: Repo, skip: u64, count: u64) -> History
branches(repo: Repo) -> Vec<Branch>
create_branch(repo: Repo, name: str) -> ()
switch_branch(repo: Repo, name: str) -> ()
remotes(repo: Repo) -> Vec<Remote>
add_remote(repo: Repo, name: str, url: str) -> Privacy
set_remote(repo: Repo, name: str, url: str) -> Privacy
remove_remote(repo: Repo, name: str) -> ()
destination(repo: Repo) -> Option<Destination>
fetch(repo: Repo, remote: str, t: Transfer) -> ()
pull(repo: Repo, policy: Policy, t: Transfer) -> Pull *
push(repo: Repo, t: Transfer) -> ()
conflict(repo: Repo, path: str) -> Sides *
resolve(repo: Repo, reviewed: Sides, text: str) -> () **
resolve_deleted(repo: Repo, reviewed: Sides) -> () **
ready(s: Status) -> Vec<str>
finish_merge(repo: Repo, message: str, reviewed: Vec<str>) -> Commit *
abort_merge(repo: Repo, proof: Option<AbortProof>) -> () *
```

## Opening a folder

1. `find` returns the enclosing worktree and collection prefix, or None outside a worktree. `init` expects an existing folder. Clone needs a new absolute destination. Discovery looks for Git 2.45 or newer and checks developer tools before using Apple's launcher.
2. Call `programs` before trusting the folder. Show its `risks`: the setting names, hooks and submodule warning. Ask the person whether they trust this repository and its programs **before enabling writes or transfers**, and keep the `seal` that they accepted. Call `programs` again right before each write or transfer and do nothing when the seal is another one. The layer `Agreed(repo, seal)` does this before every command that writes, so that a program put in place between two commands of one action does not run. Fail closed if inspection fails. `risks` alone gives only the names.
   The seal covers the dangerous settings of the repository and the worktree with their values, each file that such a value names by a path with a slash, and each hook with its real place, its mode and its contents. A program that a hook or script calls is not followed, and neither are the settings of the person or of the computer.
3. Reads suppress optional locks, the filesystem monitor, hooks, paging, lazy fetches and submodule recursion. Status and diff override configured filter commands and requirements. Diffs suppress external diff and text conversion. This can show raw files as changed in repositories that depend on filters.
4. Inspection is a snapshot. Git still reads configuration, includes, attributes, object stores and filesystem paths. The scan does not certify the executable, PATH, global configuration, SSH setup or the owner of the folder. Writes can invoke hooks, filters, signing tools and merge drivers. Transfers can invoke SSH, credential helpers, local remote programs and URL rewrites. Confirm the destination and whether plain HTTP is acceptable. Trust a local source before cloning it. Prefer a credential helper over secrets in URLs, which Git may store on disk. Use only the redacted display addresses from `remotes`, never as replacement URLs.
5. Serialize writes per worktree and avoid concurrent edits from other programs. Keep the original `Repo` unchanged. A second process can alter a file between a check and a write.

## Editing

- Paths are individual, root-relative UTF-8 names from `Status.files`. Preserve bytes including newlines and leading punctuation. `prefix` includes a trailing slash for nested collections. `outside` counts other records. A rename crossing the boundary appears once. Refresh from `find(repo.root)` for a whole-worktree review.
- XY columns use Git's porcelain v2 single-letter codes. A dot means unchanged, a question mark means untracked. `previous` is the original name. Select the destination of a staged rename. Empty branch names indicate detached HEAD. `unborn` means there is no first commit.
- Commit takes current content of selected files. Files with a separate staged version must be handled separately in Git. Other staged files remain staged. Unstage only changes the index. Switch refuses to overwrite ignored files.
- `discard` takes changes back that a person reviewed. Take the `fingerprint` of a file before reading what the person will see, and pass it in `Change.print`. Everything has to be as in a fresh status, and every file as its fingerprint says, or it fails with `Changed` and does nothing. A file with a separate staged version goes back to that one, any other to the last commit, and an untracked one goes as a whole. Working files go to the Trash first, and it ends at the first one that the Trash refuses: those before it are taken back, the others stay. Git never replaces a file that appeared meanwhile: that fails with `Refused`. It refuses while a merge, rebase or cherry-pick is open.
- `Side.Staged` compares index to HEAD and `Side.Working` compares working files to index. Line numbers start at one. Zero denotes an absent side. Binary files have no text hunks. Log pages are newest first.
- `discard`, `resolve`, `resolve_deleted` and `finish_merge` hold `index.lock` from their first look to their last command, and work on that copy of the index. Another program that stages something meanwhile is told by Git that the index is in use. When Git is at work already, they fail with `Refused` and name the file. An app that dies in that time leaves the lock, as Git does.
- Read limits are 8 MiB stdout and 128 KiB stderr per child. Status returns up to 100,000 changes, diff up to 100,000 patch rows. Incomplete records are omitted. Check `Status.cut`, `Diff.cut` and `History.cut`. Other operations report `Reason.Cut`. Invalid UTF-8 in structured text fails with `Malformed`. Binary conflicts require an external resolution.

## Transfers and merges

- Use a fresh `Transfer {}` per call, or one for a whole queue: number the transfers upwards, call `t.begin(number)` before each, and `t.end(number)` ends that one and those before it, whether they began or not. `t.far(number)` is 0 before the transfer begins. A worker reads `t.stop` and publishes the latest Git phase percentage to `t.percent`. Call `t.stop.store(true, .Release)` from another task and read progress with `.load(.Acquire)`. Percentage can restart at each phase. Completion comes from the call result. The engine drains both pipes and stops the process group. Clone cleans up only its own new destination, and refuses when `insteadOf` turns an address into `http://` that was typed as something else.
- Branch names from `branches` are full refs. Pass a short branch name when creating or switching. Push and pull use the current branch's upstream. Without one they use the same name on `origin`, or on the first remote when there is no `origin`, and without any remote they fail with `NoRemote`. First push sets the upstream. `destination` says where both go after `insteadOf` and `pushInsteadOf`. Git fetches from the first URL of a remote and pushes to all of them, so `Address.url` joins those of a push with ` + `, and its privacy is `PlainHttp` when one of them is. `Address.sum` tells two addresses apart whose differing part is hidden. Fetch updates remote-tracking branches without pruning.
- Use `Policy.FastForward` by default. Only pass `Policy.Merge` on explicit request. Pull fetches then merges FETCH_HEAD with a clean tree, bypassing pull.rebase. Refresh after `Pull.Updated`. On `Pull.Conflicted(proof)`, retain the proof while displaying conflicts.
- Load `conflict`, edit a copy of `marked`, then pass the original `Sides` to `resolve`. A missing stage is None. Resolution compares the reviewed content before replacing and staging the file. When the reviewed file has a line that neither side has and `text` leaves out, a copy named `<file> (before merge)` goes to the Trash first. `resolve_deleted` agrees with the side that deleted the file, whose rest goes to the Trash. Review the entire index before `finish_merge` and pass what `ready` said about it: another index fails with `Changed`. Status leaves submodules out, so `finish_merge` refuses a merge that moves one. Abort only accepts an unchanged merge with the proof from this session. Without it the engine refuses to guess whether local work was present. Git itself writes over files with conflicts in `merge --abort`, so a save in the few milliseconds between the last check and this command is not kept.
