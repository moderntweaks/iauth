<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# iPhone Duo account validation

The package has passed no-account smoke tests on both rootless and RootHide iPhone Duo devices. The current RootHide Duo has `0.4.3+carryseed5`; a real Apple Account sign-in, iCloud sync, and App Store transaction have not been validated. Use an account reserved for testing and enter its credentials and two-factor code only in the device window.

## Before signing in

1. Open a Carryseed build containing the companion changes in [everettjf/carryseed#34](https://github.com/everettjf/carryseed/pull/34). The local build used for this test is `build/mac-panel/Carryseed.app` (0.16.6).
2. Choose **iPhone Duo**, currently the fresh RootHide test device. It has a `Before Apple Account login` snapshot from before the first account attempt. The snapshot contains `carryseed3`; the running device has `carryseed5`. Start the device and check the installed package version before signing in.
3. Check that the package and its two daemons are running:

   ```sh
   carryseed tweak list device='iPhone Duo'
   carryseed exec device='iPhone Duo' user=root sh='dpkg-query -W dev.carryseed.appleauth; ps -e | grep -E "(idroid-anisetted|idroid-nacd)"'
   ```

   `scheme` should be `roothide`, the package version should be `0.4.3+carryseed5`, and both daemon names should appear. If either is missing, stop before entering credentials.

4. The package self-test can be run without an account. On RootHide:

   ```sh
   carryseed exec device='iPhone Duo' user=root sh='/usr/libexec/idroid-auth-selftest >/dev/null 2>&1; tail -n 6 /tmp/auth-selftest.log'
   ```

   On rootless use `/var/jb/usr/libexec/idroid-auth-selftest` and `/var/jb/tmp/auth-selftest.log`. Expect HTTP 200 on anisette, Store, KBSYNC, and Mescal signing, followed by `AKAnisetteProvisioningController -> data=1 error=0`. The self-test does not try an Apple Account login.

## Manual sign-in checks

1. In the iPhone window, open **Settings > Apple Account** and sign in directly there. Complete any two-factor prompt yourself. Never put credentials or codes in a CLI command, issue, screenshot, chat, or shared log.
2. Record whether Settings shows the account as signed in after returning to the main Settings page and after a cold restart. Check whether the iCloud page opens and reports a signed-in state. Do not infer that sync works from the page alone.
3. Open the App Store and check whether its account page recognizes the same account. Before sign-in, the RootHide test device completed App Store first-run prompts but its Today page displayed `Cannot Connect`; there were no App Store crash reports, and DNS lookup for `init.itunes.apple.com` succeeded. Carryseed already lists this no-account state in `KNOWN-ISSUES.md`, so check again after sign-in rather than treating the pre-login page as a new package failure. Downloading or purchasing an app is a separate test; Carryseed does not yet support encrypted App Store apps.
4. If sign-in fails, record the visible error text and the stage (email, initial password, two-factor, Settings account page, iCloud, or App Store). On `carryseed3`, submitting the email looped indefinitely while GSA repeatedly requested Anisette reprovisioning; `carryseed4` bounded those retries and reached the password step, then showed "Verification Failed — An unknown error occurred" when GSA still refused the identity. `carryseed5` records only numeric HTTP and GrandSlam status codes in `/tmp/auth-compat.log` to narrow the cause. Check `carryseed crash list name=akd device='iPhone Duo'` and the equivalent `accountsd` and `appleaccountd` names. Review raw daemon and compatibility logs locally before sharing them. Older log files from versions before `0.4.3+carryseed3` may contain account or device identifiers; upgrading does not erase them.

The current Duo can be reset to its `Before Apple Account login` snapshot if needed. Reinstall `carryseed5` after restoring it, because the snapshot contains `carryseed3`.
