#!/usr/bin/env bash
set -euo pipefail

package_directory=${1:?Usage: bash publish-aur.sh PACKAGE_DIRECTORY}
: "${AUR_USERNAME:?Set AUR_USERNAME}" "${AUR_EMAIL:?Set AUR_EMAIL}" "${AUR_SSH_PRIVATE_KEY:?Set AUR_SSH_PRIVATE_KEY}"
: "${PACKAGING_COMMIT:?Set PACKAGING_COMMIT}" "${UPSTREAM_COMMIT:?Set UPSTREAM_COMMIT}"

package_directory=$(cd -- "$package_directory" && pwd)

remote=ssh://aur@aur.archlinux.org/flarial-launcher-bin.git
files=(PKGBUILD .SRCINFO flarial-launcher flarial-launcher.desktop flarial-launcher.png install.sh LICENSE LICENSE-NOTES.md)

umask 077
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
# AUR Ed25519 host key, verified against the fingerprint linked in README.md.
printf '%s\n' 'aur.archlinux.org ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEuBKrPzbawxA/k2g6NcyV5jmqwJ2s+zpgZGZ7tpLIcN' > "$work/known_hosts"

printf '%s\n' "$AUR_SSH_PRIVATE_KEY" > "$work/key"
unset AUR_SSH_PRIVATE_KEY
export GIT_SSH_COMMAND="ssh -i '$work/key' -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile='$work/known_hosts' -o GlobalKnownHostsFile=/dev/null -o HostKeyAlgorithms=ssh-ed25519"

git -c init.defaultBranch=master clone "$remote" "$work/package"
cd -- "$work/package"
for file in "${files[@]}"; do
    cp -- "$package_directory/$file" "$file"
done
git add -- "${files[@]}"
if git diff --cached --quiet; then
    echo "The AUR package already contains these files."
    exit 0
fi

git diff --cached --stat
ssh-keygen -y -P '' -f "$work/key" |
    awk '{print "flarial-aur", $1, $2}' > "$work/allowed_signers"

git -c user.name="$AUR_USERNAME" -c user.email="$AUR_EMAIL" \
    -c gpg.format=ssh -c user.signingKey="$work/key" commit -S \
    -m 'Update flarial-launcher-bin' \
    -m "Packaging-Commit: $PACKAGING_COMMIT"$'\n'"Upstream-Commit: $UPSTREAM_COMMIT"
git -c gpg.ssh.allowedSignersFile="$work/allowed_signers" verify-commit HEAD
git push origin HEAD:refs/heads/master

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    {
        printf '\n### AUR commit signature\n\nCommit `%s`\n\n' "$(git rev-parse HEAD)"
        printf '```text\n'
        cat "$work/allowed_signers"
        printf '```\n'
    } >> "$GITHUB_STEP_SUMMARY"
fi
