<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# iPhone Duo account validation

The package has passed no-account smoke tests on both rootless and RootHide iPhone Duo devices. A real Apple Account sign-in, iCloud sync, and App Store transaction have not been validated. Use an account reserved for testing and enter its credentials and two-factor code only in the device window.

## Before signing in

1. Open a Carryseed build containing the companion changes in [everettjf/carryseed#34](https://github.com/everettjf/carryseed/pull/34). The Mac app installed for this test is `/Applications/Carryseed.app` (0.16.6).
2. Choose **iPhone Duo RootHide Test** to test RootHide, or **iPhone Duo** to test rootless. The former is a separate copy of the latter. Both have a snapshot named `Before Apple Account login carryseed3` with package version `0.4.3+carryseed3` installed. The ordinary **iPhone** has the same snapshot for rootless testing. Start the device; take another snapshot if you change its setup before signing in.
3. Check that the package and its two daemons are running:

   ```sh
   carryseed tweak list device='iPhone Duo RootHide Test'
   carryseed exec device='iPhone Duo RootHide Test' user=root sh='dpkg-query -W dev.carryseed.appleauth; ps -e | grep -E "(idroid-anisetted|idroid-nacd)"'
   ```

   `scheme` should be `roothide`; on the original Duo and ordinary iPhone it should be `rootless`. The package version should be `0.4.3+carryseed3`, and both daemon names should appear. If either is missing, stop before entering credentials.

4. The package self-test can be run without an account. On RootHide:

   ```sh
   carryseed exec device='iPhone Duo RootHide Test' user=root sh='/usr/libexec/idroid-auth-selftest >/dev/null 2>&1; tail -n 6 /tmp/auth-selftest.log'
   ```

   On rootless use `/var/jb/usr/libexec/idroid-auth-selftest` and `/var/jb/tmp/auth-selftest.log`. Expect HTTP 200 on anisette, Store, KBSYNC, and Mescal signing, followed by `AKAnisetteProvisioningController -> data=1 error=0`. The self-test does not try an Apple Account login.

## Manual sign-in checks

1. In the iPhone window, open **Settings > Apple Account** and sign in directly there. Complete any two-factor prompt yourself. Never put credentials or codes in a CLI command, issue, screenshot, chat, or shared log.
2. Record whether Settings shows the account as signed in after returning to the main Settings page and after a cold restart. Check whether the iCloud page opens and reports a signed-in state. Do not infer that sync works from the page alone.
3. Open the App Store and check whether its account page recognizes the same account. Before sign-in, the RootHide test device completed App Store first-run prompts but its Today page displayed `Cannot Connect`; there were no App Store crash reports, and DNS lookup for `init.itunes.apple.com` succeeded. Carryseed already lists this no-account state in `KNOWN-ISSUES.md`, so check again after sign-in rather than treating the pre-login page as a new package failure. Downloading or purchasing an app is a separate test; Carryseed does not yet support encrypted App Store apps.
4. If sign-in fails, record the visible error text and the stage (initial password, two-factor, Settings account page, iCloud, or App Store). Check `carryseed crash list name=akd device='iPhone Duo RootHide Test'` and the equivalent `accountsd` and `appleaccountd` names. Review raw daemon and compatibility logs locally before sharing them. Older log files from versions before `0.4.3+carryseed3` may contain account or device identifiers; upgrading does not erase them.

Each test device can be reset to its `Before Apple Account login carryseed3` snapshot if needed. The original rootless Duo and the RootHide copy are independent.
