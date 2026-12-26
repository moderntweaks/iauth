<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Apple Account compatibility for Carryseed

This is the Carryseed fork of [tiann/iauth](https://github.com/tiann/iauth), based on upstream 0.4.3. It builds separate rootless (`iphoneos-arm64`) and RootHide (`iphoneos-arm64e`) packages for Carryseed. The first target is the iPhone Duo (`iPhone19,4`, iOS 27.2.1 / `24B91034`). Upstream's iDroid results on `iPhone14,7` do not establish that account login or App Store transactions work on the Duo; those require live validation.

The package contains two local services (`idroid-anisetted` and `idroid-nacd`) and a process-scoped compatibility library. It contains no Apple binaries. The NAC service fetches and verifies the macOS `AppleAccount` component on the user's device when needed. Account credentials and tokens must not enter logs.

## Build

Requires macOS, the iOS 27 SDK, `cmake`, `ninja`, `git`, `curl`, and Python 3. The build pins third-party sources in `fetch_deps.sh`; keep their notices and licenses.

```sh
SCHEME=rootless ./build.sh
SCHEME=roothide ./build.sh
```

The packages are written under `out/rootless/` and `out/roothide/`. RootHide's NAC executable remains pure `arm64` for Unicorn; its other executables and dylibs are `arm64e`. Package architecture denotes the bootstrap scheme, not every Mach-O slice.

## Install on Carryseed

Use a Carryseed build containing the matching authentication job and injection support. Turn on rootless or RootHide packages for the device and **Develop on this device**. For RootHide, the ordinary tweak app selection does not govern the authentication services. Then run:

```sh
SCHEME=rootless DEVICE='iPhone Duo' ./deploy.sh --build
# Or, on a device with RootHide packages:
SCHEME=roothide DEVICE='iPhone Duo' ./deploy.sh --build
```

`deploy.sh` uses `carryseed tweak install` and restarts that device. The package's daemons and system-process compatibility code become active on the next iOS boot. To uninstall, remove `dev.carryseed.appleauth` with the device's package manager and restart iOS; the launchd jobs return to Carryseed's usual pruned state.

Rootless files live under `/var/jb`. RootHide files live under its random jbroot; the library locates that root from its own image. Both schemes use a separate `usr/lib/carryseed-auth` directory and never claim ElleKit's `TweakInject.dylib`. Carryseed expands `@JBROOT@` in the package's LaunchDaemon jobs before loading them.

## Validation status

Both package formats, Mach-O signatures and architectures have been checked on macOS. On an iPhone Duo, both rootless and RootHide packages installed, survived cold boots, started both local daemons, and loaded compatibility hooks in account and store processes. With either scheme, the on-device self-test returned HTTP 200 for anisette, Store, KBSYNC, and Mescal signing, and AuthKit returned anisette data without error. A synthetic NAC signing request returned HTTP 200, established a session, and produced a signature. Apple Account login, iCloud, and App Store transactions remain unverified. Use a test Apple Account for early validation; response bodies and dialog text are excluded from diagnostic logs. Encrypted App Store apps remain unsupported by Carryseed.

For the inherited implementation and its iDroid results, read [architecture](docs/architecture.md), [compatibility](docs/compatibility.md), and [runtime diagnostics](docs/daemons-and-runtime.md). The fork preserves upstream copyright and GPL-3.0-or-later licensing.

For a real account test on iPhone Duo, follow the [manual validation checklist](docs/duo-validation.md).
