# First mobile release for PR 9

This manual job supports only the existing Vite bind mount serving /src/App.jsx at bqlabs.in. Confirm the live deployment layout and a working backup before enabling it. Other hosting layouts need a separate review. No backend, migrations, container restart or GitHub merge of PR 9 is performed. The server checkout will show one modified file. Reconcile it before the next release.

1. Configure a GitHub environment named production. Select main as the sole deployment branch, require Raj as reviewer and disable administrator bypass. If Raj launches and approves the same run, leave prevention of self-review off. Protect main and review workflow edits before merging. Never use repository-wide secrets for this job.
2. Using a trusted hosting console, verify the existing non-root deploy account can run sandboxed headless Chromium, read the base commit and write the bind-mounted file. Confirm the HTTPS hostname points at this server. Install the reviewed release/frontend.sh outside the checkout at /usr/local/libexec/bqlabs-frontend with root ownership and mode 755. Review the file before installing.
3. Generate a dedicated Ed25519 key pair securely. Store the private key only in the production environment as RELEASE_KEY. Add only its public key to the deploy account’s authorized_keys on a single line prefixed with the following options and a space.

       restrict,command="/usr/local/libexec/bqlabs-frontend"

4. Set RELEASE_HOST to the verified SSH hostname on port 22. Set RELEASE_KNOWN_HOSTS to that hostname, a space and the server's Ed25519 public host key verified through the provider console. Never paste private keys into issues, logs or chat.
5. Rehearse from a local PR 9 checkout with the release folder available. Export the prior file using git show 3b22b496cdf818e987be5bc9fd7e016b38a34e9c:frontend/src/App.jsx > /tmp/previous-app.jsx then run bash release/rehearse.sh /tmp/previous-app.jsx. It mocks Git, browser and networking. Verify separately on the actual staging layout before production.
6. After the workflow lands on main, open Actions → Release reviewed frontend → Run workflow on main. Review the run, target and fixed SHA 152d190d78fcb78a11400d60706dda3da31f8493 before approving production. Do not approve changed code. Verify sign-in and the four affected screens after release.

If checks fail after replacement the helper attempts automatic restoration. On power loss, forced termination or failed restoration, verify the previous file hash in the relevant private ~/.release-* backup, restore original atomically to frontend/src/App.jsx and recheck the login form. Remove the dedicated key after this one-release pilot.
