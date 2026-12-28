<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Apple Account compatibility for Carryseed

This is the Carryseed fork of [tiann/iauth](https://github.com/tiann/iauth), based on upstream 0.4.3. It builds separate rootless (`iphoneos-arm64`) and RootHide (`iphoneos-arm64e`) packages for Carryseed. No-account tests have run on the iPhone 14 (`iPhone14,7`, iOS 27.2.1 / `24B156`) and iPhone Duo (`iPhone19,4`, iOS 27.2.1 / `24B91034`). A real account login and App Store transaction remain unverified on both.

The package contains two local services (`idroid-anisetted` and `idroid-nacd`) and a process-scoped compatibility library. It contains no Apple binaries. The NAC service fetches and verifies the macOS `AppleAccount` component on the user's device when needed. Account credentials and tokens must not enter logs. Inspect diagnostic logs locally before sharing; logs from versions before `0.4.3+carryseed3` may contain raw account or device identifiers.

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
# The same rootless package also works on the iPhone 14:
SCHEME=rootless DEVICE='iPhone' ./deploy.sh --build
# Or, on a device with RootHide packages:
SCHEME=roothide DEVICE='iPhone Duo' ./deploy.sh --build
```

`deploy.sh` uses `carryseed tweak install` and restarts that device. The package's daemons and system-process compatibility code become active on the next iOS boot. To uninstall, remove `dev.carryseed.appleauth` with the device's package manager and restart iOS; the launchd jobs return to Carryseed's usual pruned state.

Rootless files live under `/var/jb`. RootHide files live under its random jbroot; the library locates that root from its own image. Both schemes use a separate `usr/lib/carryseed-auth` directory and never claim ElleKit's `TweakInject.dylib`. Carryseed expands `@JBROOT@` in the package's LaunchDaemon jobs before loading them.

## Validation status

Both `0.4.3+carryseed5` package formats build on macOS. On an iPhone Duo, the earlier rootless and RootHide packages installed, survived cold boots, started both local daemons, and loaded compatibility hooks in account and store processes. With either scheme, the on-device self-test returned HTTP 200 for anisette, Store, KBSYNC, and Mescal signing, and AuthKit returned anisette data without error. A synthetic NAC signing request returned HTTP 200 on both schemes. The `carryseed5` RootHide package was installed and passed the same no-account tests after a cold boot. During a real account attempt, `carryseed4` bounded repeated GSA Anisette rejections; the flow then reached the password step but ended with "Verification Failed — An unknown error occurred" before two-factor authentication or NAC. `carryseed5` adds numeric-only diagnostics for GSA response and protocol status to identify the rejection. A successful Apple Account login, iCloud sync, and App Store transaction remain unverified. Use a test Apple Account for early validation; request and response bodies and dialog text are excluded from diagnostic logs. Encrypted App Store apps remain unsupported by Carryseed.

On a separate Carryseed iPhone 14, the `carryseed3` rootless package installed and both services restarted on a cold boot. The same self-test returned HTTP 200 for anisette, Store, KBSYNC, and Mescal signing, and AuthKit returned data without error. The earlier package reached the manual Apple Account email entry page, with no `akd` or Preferences crash reports. A `Before Apple Account login carryseed3` snapshot was saved. Other iPhone and iPad models have not been tested with this package yet.

tvOS is not supported by these packages. Carryseed currently disables packages and auth jobs on Apple TV, and this build targets the iOS SDK and Mach-O platform. Enabling tvOS requires a tvOS package/runtime path, a tvOS build, and a separate no-account and real-account validation; changing a device name in `deploy.sh` is insufficient.

For the inherited implementation and its iDroid results, read [architecture](docs/architecture.md), [compatibility](docs/compatibility.md), and [runtime diagnostics](docs/daemons-and-runtime.md). The fork preserves upstream copyright and GPL-3.0-or-later licensing.

For a real account test on iPhone Duo, follow the [manual validation checklist](docs/duo-validation.md). On the iPhone 14, select **iPhone** and use its `Before Apple Account login` snapshot; the account checks are the same.
