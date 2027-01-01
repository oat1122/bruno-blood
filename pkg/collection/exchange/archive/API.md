# collection.exchange.archive

```blood
pub fn list(bytes: [u8]) -> Vec<Entry> fails { Error }
pub fn read(bytes: [u8]) -> Vec<File> fails { Error }
pub fn unpack(bytes: [u8], destination: str)
    needs { std.sys.Fs, std.sys.Random, store.disk.Renames } fails { Error }
pub struct Entry { path: str, folder: bool, size: u64, packed: u64 }
pub struct File { path: str, data: Vec<u8> }
```

Use `list` for a preview. It validates the central directory, local records and payloads independently of extraction. The result is sorted by folded destination path and reports uncompressed and compressed bytes. A directory can be implicit. The list and unpacker omit `__MACOSX`, `.DS_Store` and Git metadata, then remove one common enclosing directory. They check skipped entries too.

`read` gives the files of the same list in memory, for a preview or an import that never leaves the archive on the disk.

Call `unpack` on a worker with the original bytes and a new, canonical absolute path under an existing directory. Provide `std.sys.Host`, `store.disk.LibSystem` and `store.disk.Renames.Mac`. The unpacker creates a random private sibling and uses the macOS no-follow flags in `store.disk.Renames` for every file and folder creation. It publishes with exclusive rename. A failure removes the staging tree without following links inside it. `Cleanup` reports a failure of that removal. Choose an app-controlled parent. A process with the same account can still move or remove files the account owns.

Call [recognise_folder](../source/API.md) on the result before opening anything. A valid ZIP can contain no collection. Keep the contents untrusted. Delete the temporary extraction after the reader finishes.

## Accepted input

- Single-disk ZIP or ZIP64, stored or raw DEFLATE, with or without signed or unsigned data descriptors. Local records must cover the bytes before the central directory without gaps. The archive comment ends at EOF.
- UTF-8 names, Info-ZIP Unicode Path fields with matching CRC, and CP437 for unflagged names that are invalid UTF-8.
- At most 256 MiB input, 16,384 entries, 128 MiB total unpacked, 64 MiB per entry, expansion up to 200 times per entry, 32 path components, 1,024 bytes per path and 255 per component.
- Refuses links, special files, encrypted records, unsafe paths, case and NFC aliases, and file/directory conflicts. An archive in an archive is a file like any other. CRC, declared size and consumed DEFLATE length must match.

Errors are Invalid, Encrypted, Method, Link, Path, Collision, Limit, Size, Checksum, Disk or Cleanup.
