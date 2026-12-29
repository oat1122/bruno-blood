S6 is finished except for one part of item 3 (menu bar) that I could not confirm. The code is in `/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s6/spikes/macos/` (package `spike_macos`, no deps, no C or ObjC file). Nothing is committed. `workspace.blood` and `package.lock` are unchanged.

## Side effect you need to act on
I ran a PAC script with an endless loop. macOS runs PAC scripts in the shared root daemon `CFNetworkAgent`, and mine kept using about 45-77% of a core after my process was killed. It ran outside the queue.
- It started about 15:32:41, was last seen at 15:34:04 and was gone by 15:35:29. It ended by itself; I did not kill it.
- `bench/oha/batch.sh http capacity` was running then. **Rerun any benchmark taken in that window.** I sent you this earlier as well.

## Results
| # | Item | Works | Notes |
|---|---|---|---|
| 1 | Signed `.app` with icon | yes | `script/make-app.sh`; ad-hoc signature verified; opened with `open`. I did not double-click it in Finder. |
| 2 | `bruno-test://` link | yes | Works when the app is running and when the link starts it. |
| 3 | Menu, item, shortcut | partly | The item, Cmd-Shift-B and Cmd-Q work, using key events posted to the app's own queue. `ownsMenuBar` was `false`: a process started from the shell was not brought to the front. **Nobody has seen the menu on screen.** |
| 4 | Trash and new place | yes | Tested on the home disk and on SSD1TB; both files put back. |
| 5 | Keychain | yes | Store, replace, read and delete; no dialog. |
| 6 | Crypto | yes | All of it, MD4 included (`CC_MD4`, deprecated but present), so no pure-Blood MD4 is needed. PKCS#8 and PKCS#1 PEM keys both work; encrypted PEM not tried. |
| 7 | System proxy and PAC | partly | Both work, but PAC has two serious limits (below). This Mac has no proxy set, so manual settings were tested with a made-up dictionary. |
| 8 | Open-file limit | yes | 256 to 10240, also inside the app started by `open`. |

**With `ui.app`:** links and an extra menu also work beside it. This was a throwaway trial in `/private/tmp/claude-501/s/018080665777/scratchpad/s6/uiws/app/main.blood`, kept out of the repo because it needs `ui` in `package.lock`. The link there was an Apple event the process sent to itself, not one from macOS.

## Final output
```
ok: check
ok listed=0 picked=8 executed=8 passed=8 failed=0 skipped=0 refused=0
ok: 0 lint findings
PRIVATE KEY (PKCS#8): 8 values equal to OpenSSL 4.1.0
RSA PRIVATE KEY (PKCS#1): 8 values equal to OpenSSL 4.1.0
```
Item 2, running app, then started by the link:
```
open files: 256 -> 10240
ready
link bruno-test://import?url=http%3A%2F%2F127.0.0.1%2Fa&name=%E0%B8%97
bye
open files: 256 -> 10240
ready
link bruno-test://cold/start
bye
```
Item 3, `build/spike app probe`:
```
open files: 1048576 -> 1048576
ready
picking New Request by index
menu 2
pressing Command-Shift-B
menu 2
owns the menu bar: false
pressing Command-Q
menu 1
bye
```
Items 4, 5, 7 and 8:
```
trashed to /Volumes/SSD1TB/.Trashes/501/bruno-blood-s6-a1c1e5ab.txt, gone from old place true, put back true
read 6d6164652d75702d31, after replace 6d6164652d75702d32, deleted true, left behind false
kCFProxyTypeNone
[PROXY 127.0.0.1:1; DIRECT] -> kCFProxyTypeHTTP 127.0.0.1 1|kCFProxyTypeNone
[SOCKS5 127.0.0.1:2; DIRECT] -> kCFProxyTypeNone
open files: 256 -> 10240
```
`ui.app` trial:
```
message in update: menu 7
link bruno-test://self
woke 1 times
```

## PAC limits (B16)
- **No time limit.** An endless script never returned (I stopped waiting after 40 s) and loads a root daemon we cannot stop. A timeout on our side frees our thread, not the daemon.
- **Entries vanish without an error.** Only `PROXY`, `SOCKS` and `DIRECT` come back; `HTTP`, `HTTPS`, `SOCKS4` and `SOCKS5` are dropped. `SOCKS5 h:1; DIRECT` therefore becomes a **direct connection**.
- Adding a few lines of JavaScript after the user's script that rename these entries got around the drop. That puts JavaScript in our code, so it needs the user's decision.

## Symbols and frameworks
The full list is in `package.blood`. All of this should go through `pkg/mac`.
- **`native/` (Foundation, CoreFoundation, libobjc):** `CFStringCreateWithBytes`, `CFRelease`, `objc_autorelease`, `objc_autoreleasePoolPush/Pop`, `memcpy`; `NSData`, `NSMutableDictionary`, `NSURL`, array selectors.
- **`link/`, `menu/` (AppKit):** `objc_allocateClassPair`, `objc_registerClassPair`, `class_addIvar`, `class_addMethod`, `object_set/getInstanceVariable`, `sel_registerName`, `pipe`; `NSAppleEventManager setEventHandler:andSelector:forEventClass:andEventID:`, `paramDescriptorForKeyword:`, `stringValue`; `NSMenu`, `NSMenuItem`. Beside `ui.app` also `_dispatch_main_q`, `dispatch_async_f`, `mainMenu`.
- **`trash/` (Foundation):** `NSFileManager trashItemAtURL:resultingItemURL:error:`, `moveItemAtURL:toURL:error:`.
- **`keychain/` (Security):** `SecItemAdd/Update/CopyMatching/Delete`, `SecKeychainSetUserInteractionAllowed`, `kSecClass`, `kSecClassGenericPassword`, `kSecAttrService`, `kSecAttrAccount`, `kSecValueData`, `kSecReturnData`, `kCFBooleanTrue`.
- **`crypto/`:** libSystem, no framework: `CC_MD4`, `CC_MD5`, `CC_SHA256`, `CCHmac`, `CCCrypt`. Security: `SecItemImport`, `SecKeyCreateSignature`, `kSecKeyAlgorithmRSASignatureMessagePKCS1v15SHA256/SHA1`.
- **`proxy/` (CFNetwork; SystemConfiguration not needed):** `CFNetworkCopySystemProxySettings`, `CFNetworkCopyProxiesForURL`, `CFNetworkCopyProxiesForAutoConfigurationScript`, `kCFProxyTypeKey`, `kCFProxyHostNameKey`, `kCFProxyPortNumberKey`, `kCFProxyAutoConfigurationURLKey`.
- **Limits (libSystem):** `getrlimit`, `setrlimit`. Blood's own binding is private.

**Design for U23:** AppKit callbacks write a line to a pipe, and the screen reads it with `Shell.fd`, which wakes `update`. Install the link handler before `ui.app` starts. Add menus through `dispatch_async_f` on the main queue, because `ui` builds its own menu bar first.

## Lessons (symptom, cause, fix)
- **`bare str ... cannot cross C ABI`:** `str` parameters are refused. Use `[u8]` with `CFStringCreateWithBytes`, or `c"..."` for fixed names.
- **`std.Unsafe` is limited to the `entry` main, tests and needs-free exports:** `objc.add_method` needs it. Declaring `class_addMethod` ourselves with a typed `CFn` does not. Read C constants with `@c_symbol` plus `memcpy` into `mut u64`.
- **`unsupported construct: provide`:** went away when I replaced `std.sys.Stdio` with `std.sys.Host` in `main`'s `provide`. I did not isolate the cause further.
- **`leading-dot call .Some has no expected type`:** inside `try { }`, write `Option.Some(...)`.
- **`No application knows how to open URL`, although the scheme is listed:** the app was under `/private/tmp` (flag `in-temp-dir`). Put it elsewhere.
- **Cut-off AES ciphertext accepted:** `CCCrypt` does not report it. Our code now checks length and padding.
- **Menu test hung for 30 s:** it passed after I created `NSApplication` first and made the read non-blocking.
- **`LSMinimumSystemVersion` must be 15.0:** Blood's binary has that minimum.

## Clean-up
- **Launch Services:** two test apps (`test.bruno-blood.s6.acfaca44` and `.b4505eb6`) were unregistered and deleted. A search for the scheme and both ids finds 0.
- **Keychain and Trash:** nothing left; I checked the exact names and paths.
- **Dock and preferences:** the Dock file is unchanged and I found no new preference files. The bundles were `LSUIElement` to stay out of the Dock's recent apps, which is why the menu bar was not tested from a normal bundle.
- **Still on disk:** `build/spike` (git-ignored) and the scratchpad trial.
- **Slip:** one of my wildcard reads matched other agents' transcript files in the shared `tasks` folder. I did not use that content.

## Open
1. To finish item 3, someone should open a bundle made without `AGENT=1` and look at the menu bar. It may add an entry to the Dock's recent apps, so I did not do it.
2. Not tested: whether a rebuilt ad-hoc app can read a Keychain item saved by an older build without macOS asking. Check this in A8.
