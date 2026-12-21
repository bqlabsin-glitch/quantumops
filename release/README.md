# PR 9 static deployment pilot

This release replaces only the Nginx-served frontend. No server checkout edits, Docker changes, migrations or Chromium installation. The workflow builds 152d190d78fcb78a11400d60706dda3da31f8493 with the release lockfile, tests offline, then streams the three pinned files over SSH. The server checks their exact lengths and hashes. No archive extraction. Old HTML can still load its previous script.

## One-time prerequisites

1. Confirm both active Nginx roots for bqlabs.in point to /var/www/bqlabs/releases/recovery-20261213-3b22b49. Verify ownership, access through symlinks, current asset paths, available space and any additional public files before switching. Preserve the entire old directory. Stop for other layouts or unexpected files.
2. In a trusted server console, create a new deploy-account-owned /var/www/bqlabs/live directory with mode 755. Its current symlink must initially point to the absolute old directory. Back up the active site configuration outside Nginx include paths. Change only those two roots to /var/www/bqlabs/live/current. Validate with sudo nginx -t before reloading Nginx. Verify the existing HTML and both assets remain byte-identical over HTTPS. On failure restore the config backup, validate and reload. No Docker restart.
3. Install the reviewed release/frontend.sh as root-owned /usr/local/libexec/bqlabs-frontend with mode 755. The SSH account must be unprivileged with write access to live, read access to the old release and access to python3, curl, timeout, flock and standard Ubuntu utilities. No sudo inside the helper.
4. Use a new dedicated Ed25519 key. Add its public key to the deploy account's authorized_keys prefixed by the following options and a space.

       restrict,command="/usr/local/libexec/bqlabs-frontend"

5. Configure production environment secrets RELEASE_HOST (verified port 22 hostname), RELEASE_KNOWN_HOSTS (hostname plus verified server public key from console), RELEASE_KEY (complete encrypted OpenSSH private key) and RELEASE_KEY_PASSPHRASE (its passphrase). Require Raj's approval, restrict to main, disable admin bypass. Never share credentials in chat, issues or logs. Review changes to main and confirm the target before approving.
6. Test the layout on staging first. Run bash release/rehearse.sh /path/to/frontend/dist for a synthetic switch test. After the workflow reaches main use Actions → Release reviewed frontend → Run workflow on main. Confirm the fixed candidate and target before approval.

## Recovery

The server compares HTTPS login HTML, JS and CSS with the tested files. Rendering is tested offline only. On failed checks it attempts to restore the original symlink. If interrupted, verify the active link and switch it back manually with a temporary link in live and mv -Tf. Verify login and the original assets. Preserve the old directory. Check real sign-in and affected screens after approval. Revoke the pilot key after use. Later releases need new pinned digests and separate approval.

The offline job generates a disposable key to test signing before approval. Both production secrets are available together to the approved step. Review the exact workflow and unlock helper before approval. The temporary agent expires its key after 120 seconds and is stopped on exit.
