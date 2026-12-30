# collection.exchange.source

```blood
pub fn recognise(bytes: [u8], name: str) -> Kind
pub fn recognise_folder(path: str) -> Kind needs { model.contract.Files }
pub fn several(paths: [str]) -> Batch needs { model.contract.Files }
pub fn address(text: str) -> Address fails { Refusal }
pub fn redirect(previous: Fetch, location: str) -> Fetch fails { Refusal }
```

## Choosing the reader

For a folder chosen by the user, call `model.contract.Files.enter` and then `recognise_folder`. For a file, pasted text or a downloaded body, pass the original bytes and display name to `recognise`. Keep the path and bytes for the reader. A marker can survive a syntax error. Only the reader can confirm that the document is valid.

| Kind | Window action |
| --- | --- |
| Bruno | Choose its folder and call `collection.exchange.bruno.read`. A standalone marker needs the parent folder. |
| Workspace | Choose its folder and call `collection.exchange.workspace.bring`. Review referenced paths before bringing an untrusted workspace. |
| OwnWorkspace, Collection | Open the native folder. A marker file identifies its parent. |
| OpenCollection, BrunoJson | Call `collection.exchange.bundle.read`. |
| Postman | Call `collection.exchange.postman.read`. |
| Insomnia4, Insomnia5 | Call `collection.exchange.insomnia.read`. |
| OpenApi3, Swagger2 | Call `collection.exchange.openapi.read`. Keep the original for sync on OpenAPI 3 only. |
| Wsdl | Requires a WSDL reader. |
| BrunoEnvironment, PostmanEnvironment, Environment | Use `convert.bundle.read_environments`, `collection.exchange.postman.read_environment` or the native format reader. |
| PostmanDump | Ask for individual collection exports. |
| Zip | Use [archive](../archive/API.md) and classify the new directory. |
| Unknown(looks) | Report the hint and the path. Do not pass it to a default importer. |

`several` returns `Batch { collections, environments, others }`. Each field is a `Vec<Pick>` in selection order, each pick holds `path: str` and `kind: Kind`. As in bulk import, each selected collection can receive a copy of every selected environment. The exports do not declare an owner. Keep the choices visible before applying them. Workspaces, ZIPs, dumps, standalone folder markers and failures are in `others`. The Files service reads a whole file at a time, so bulk selection skips files over 128 MiB.

## Addresses

`Address.Git(Repository { url, branch, folder })` gives the URL for `collection.git.clone`. Follow the [Git trust checks](../../git/API.md) before `switch_branch` if branch is nonempty. A hosted tree uses the first segment as the branch. Encode slashes in the branch as `%2F`. Open the relative folder below the clone without following links. Empty folder means the clone itself.

`Address.File(Fetch { url, headers, limit, remaining })` is a plan for an anonymous GET. Show the destination before sending. Use these headers without cookies or ambient credentials. Stop at 10 MiB of decoded bytes. For 301, 302, 303, 307 and 308 call `redirect` with the last plan and Location. It returns a new plan for up to five same-origin hops. Stop on refusal. A cross-origin address needs separate review. No function here performs network I/O.

`Refusal` is Invalid, Credentials or Redirect. Avoid echoing rejected inputs.
