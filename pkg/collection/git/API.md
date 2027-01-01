# collection.git

Run on a worker. Call `surroundings()` on the main thread and `discover(around)` once, then use `provide { Mac(installation) } { … }` with the host services. The `Git` service keeps raw argv and raw output inside this namespace. The test layer is `Scripted`. No package changes are required.

All functions fail with `Problem { reason: Reason, message: str, cut: bool }`. Show the message as plain text. Refresh status after any attempted write, including cancellation. A late failure may occur after Git has written a commit or the remote has accepted a push. Never retry a write automatically.

## Signatures

`surroundings` needs `std.sys.Env`, and `discover` needs `std.sys.Process, std.sys.Fs`. All repository functions need `Git`. A star means they also need `std.sys.Fs`, two stars `std.sys.Fs, model.contract.Files`. `fingerprint` needs only `std.sys.Fs` and does not fail. `address`, `without_password` and `ready` are pure.

```text
surroundings() -> Surroundings
discover(around) -> Installation
address(url: str) -> Privacy
without_password(url: str) -> Option<str>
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
2. Call `programs` before trusting the folder. Show its `risks`: the setting names, hooks and submodule warning. Ask the person whether they trust this repository and its programs **before enabling writes or transfers**, and keep the `seal` that they accepted. Call `programs` again right before each write or transfer and do nothing when the seal is another one. The layer `Agreed(repo, seal)` does this before every command that writes, so that a program put in place between two commands of one action does not run. Fail closed if inspection fails. `risks` alone gives only the names. It counts every setting of Git 2.54 that can make a command of this engine run a program, and some that lead it elsewhere, such as `url.*` and `remote.*.proxy`. Programs that only other commands start are left out: `difftool.*`, `mergetool.*`, `browser.*`, `trailer.*`, `tar.*` and the like. Git reads `uploadpack.packObjectsHook` from no repository.
   The seal covers the dangerous settings of the repository and the worktree with their values, each file that such a value or a word of it names (also a word in quotes or beside a `;`, and one without a slash, which is looked for in the root of the repository), and each hook with its real place, its mode and its contents. A path from the home folder (`~/…`, `$HOME/…`), a program that a hook or script calls, and the settings of the person or of the computer are not followed.
3. Reads suppress optional locks, the filesystem monitor, hooks, paging, lazy fetches and submodule recursion. Status and diff override configured filter commands and requirements. Diffs suppress external diff and text conversion. This can show raw files as changed in repositories that depend on filters.
   Writes hand none of that on. A hook, a filter or another program that Git starts sees what it sees from a terminal, and besides:
   - there is no terminal and nobody can answer: `GIT_TERMINAL_PROMPT=0`, `GIT_ASKPASS`, `SSH_ASKPASS`, `GCM_INTERACTIVE`, `GIT_EDITOR`, `GIT_SEQUENCE_EDITOR`, `GIT_PAGER`, `color.ui=false`, and in transfers `GIT_SSH_COMMAND` with `BatchMode`
   - Git speaks English, and letters are UTF-8: `LC_MESSAGES`, `LC_CTYPE`
   - `core.fsmonitor=false`, which only makes Git look at every file itself
   - what belongs to the command alone: `remote.<name>.mirror=false` in a push, no `mergeOptions` and no `rerere` in the merge of a pull, `submodule.recurse=false` in an abort, and `GIT_INDEX_FILE` in `discard`, `resolve`, `resolve_deleted` and `finish_merge`, which names the copy of the index that they work on

   Of the variables of the app only `HOME`, `XDG_CONFIG_HOME`, `TMPDIR`, `USER`, `LOGNAME`, `SHELL`, `LANG`, `SSH_AUTH_SOCK`, `GIT_SSH`, `GIT_SSH_COMMAND` and `PATH` go along. An app that the Finder starts does not know what the profile of the shell sets. In a partial clone a write fetches the files that it needs from the remote without asking, as in a terminal, also over plain HTTP. A read never does.
4. Inspection is a snapshot. Git still reads configuration, includes, attributes, object stores and filesystem paths. The scan does not certify the executable, PATH, global configuration, SSH setup or the owner of the folder. Writes can invoke hooks, filters, signing tools and merge drivers. Transfers can invoke SSH, credential helpers, local remote programs and URL rewrites. Confirm the destination and whether plain HTTP is acceptable. Trust a local source before cloning it. `clone`, `add_remote` and `set_remote` refuse an address with a password, because Git would keep it in `.git/config`: show the one that `without_password` returns and point to a credential helper or an SSH key. A remote that has a password already works, and `Remote.kept` says where it is: `InAddress` when `set_remote` takes it away, `Elsewhere` when it is in a push address or in one of several, so that a person has to edit the file. A name alone is allowed although it may be a token, so say where Git keeps it. Use only the redacted display addresses from `remotes`, never as replacement URLs.
5. Serialize writes per worktree and avoid concurrent edits from other programs. Keep the original `Repo` unchanged. A second process can alter a file between a check and a write.

## Editing

- Paths are individual, root-relative UTF-8 names from `Status.files`. Preserve bytes including newlines and leading punctuation. An accent that can be written in two ways comes as Git knows it: composed where `core.precomposeunicode` is on, as after `git init` in a terminal and `clone` on a Mac, else as the file has it, as after `init`. `prefix` includes a trailing slash for nested collections. `outside` counts other records. A rename crossing the boundary appears once. Refresh from `find(repo.root)` for a whole-worktree review.
- XY columns use Git's porcelain v2 single-letter codes. A dot means unchanged, a question mark means untracked. `previous` is the original name. Select the destination of a staged rename. Empty branch names indicate detached HEAD. `unborn` means there is no first commit.
- Commit takes current content of selected files. Files with a separate staged version must be handled separately in Git. Other staged files remain staged. Unstage only changes the index. Switch refuses to overwrite ignored files.
- `discard` takes changes back that a person reviewed. Take the `fingerprint` of a file before reading what the person will see, and pass it in `Change.print`. Everything has to be as in a fresh status, and every file as its fingerprint says, or it fails with `Changed` and does nothing. A file with a separate staged version goes back to that one, any other to the last commit, and an untracked one goes as a whole. Working files go to the Trash first, and it ends at the first one that the Trash refuses: those before it are taken back, the others stay. A save in the instant between the last look at a file and its move is not noticed and goes to the Trash with the file. Git never replaces a file that appeared meanwhile: that fails with `Refused`. It refuses while a merge, rebase or cherry-pick is open.
- `Side.Staged` compares index to HEAD and `Side.Working` compares working files to index. Line numbers start at one. Zero denotes an absent side. Binary files have no text hunks. Log pages are newest first.
- `discard`, `resolve`, `resolve_deleted` and `finish_merge` hold `index.lock` from their first look to their last command, also where nothing was ever staged, and work on that copy of the index. Another program that stages something meanwhile is told by Git that the index is in use. When Git is at work already, they fail with `Refused` and name the file. An app that dies in that time leaves the lock, as Git does. When it had made the commit of a merge by then, that commit is complete and only the lock has to go.
- Read limits are 8 MiB stdout and 128 KiB stderr per child. Status returns up to 100,000 changes, diff up to 100,000 patch rows. Incomplete records are omitted. Check `Status.cut`, `Diff.cut` and `History.cut`. Other operations report `Reason.Cut`. Invalid UTF-8 in structured text fails with `Malformed`. Binary conflicts require an external resolution.

## Transfers and merges

- Use a fresh `Transfer {}` per call, or one for a whole queue: number the transfers upwards, call `t.begin(number)` before each, and `t.end(number)` ends that one and those before it, whether they began or not. `t.far(number)` is 0 before the transfer begins. A worker reads `t.stop` and publishes the latest Git phase percentage to `t.percent`. Call `t.stop.store(true, .Release)` from another task and read progress with `.load(.Acquire)`. Percentage can restart at each phase. Completion comes from the call result. The engine drains both pipes and stops the process group. Clone cleans up only its own new destination, and refuses when `insteadOf` turns an address into `http://` that was typed as something else.
- Branch names from `branches` are full refs. Pass a short branch name when creating or switching. Push and pull use the current branch's upstream. Without one they use the same name on `origin`, or on the first remote when there is no `origin`, and without any remote they fail with `NoRemote`. First push sets the upstream. `destination` says where both go after `insteadOf` and `pushInsteadOf`. Git fetches from the first URL of a remote and pushes to all of them, so `Address.url` joins those of a push with ` + `, and its privacy is `PlainHttp` when one of them is. `Address.sum` tells two addresses apart whose differing part is hidden. Fetch updates remote-tracking branches without pruning.
- Use `Policy.FastForward` by default. Only pass `Policy.Merge` on explicit request. Pull fetches then merges FETCH_HEAD with a clean tree, bypassing pull.rebase. Refresh after `Pull.Updated`. On `Pull.Conflicted(proof)`, retain the proof while displaying conflicts.
- Load `conflict`, edit a copy of `marked`, then pass the original `Sides` to `resolve`. A missing stage is None. Resolution compares the reviewed content before replacing and staging the file. When the reviewed file has a line that neither a side nor the file as Git left it has, and `text` leaves out, a copy named `<file> (before merge)` goes to the Trash first. A merge strategy that does not leave `AUTO_MERGE` gets that copy every time. `resolve_deleted` agrees with the side that deleted the file, whose rest goes to the Trash. Review the entire index before `finish_merge` and pass what `ready` said about it: another index fails with `Changed`. It runs the hook `pre-commit` before Git does, and fails with `Changed` when that stages something: that is in the index then, so show it and call again. The hook therefore runs twice for one merge. One that stages something else every time has to be finished in a terminal, and what one stages only in its second run is committed unseen. `commit` leaves this hook to Git, so what it stages is part of the commit, as in a terminal. Status leaves submodules out, so `finish_merge` refuses a merge that moves one. Abort only accepts an unchanged merge with the proof from this session. Without it the engine refuses to guess whether local work was present. Git itself writes over files with conflicts in `merge --abort`, so a save in the few milliseconds between the last check and this command is not kept.
