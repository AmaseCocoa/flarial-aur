# flarial-aur
[[Official Website]](https://flarial.xyz) [[Official GitHub Repository]](https://github.com/flarialmc/linux) [[AUR]](https://aur.archlinux.org/packages/flarial-launcher-bin)

Unofficial AUR Package for Protect namespace highjack.

GitHub Actions builds and verifies the AUR bootstrap package from the pinned
[`linux` submodule](https://github.com/flarialmc/linux) and the patches in
[`patches/`](patches/). The package downloads the signed launcher from Flarial's
CDN on first launch. Flarial's release pipeline builds and signs that launcher.

## Build and inspect

Each successful workflow run uploads an archive with the AUR files, the test
package, and the packaging and upstream commit IDs. The build generates
SHA-256 checksums and `.SRCINFO` with `makepkg` in an Arch Linux container
pinned by digest.

To run the same build locally with Docker, use a clean checkout and a new output
directory.

```sh
git submodule update --init
bash build-aur.sh "$(mktemp -d)/aur-dist"
```

## Verify an AUR commit

Open the summary of a trusted [GitHub Actions run](https://github.com/AmaseCocoa/flarial-aur/actions).
Under **AUR commit signature**, copy the public `allowed_signers` line and
note the commit ID. Clone the AUR repository and save the copied line
as `allowed_signers` in the clone.

```sh
git clone https://aur.archlinux.org/flarial-launcher-bin.git
cd flarial-launcher-bin
```

Replace `COMMIT_ID` with the commit ID from the summary. A successful check
reports a good SSH signature for `flarial-aur`.

```sh
git -c gpg.ssh.allowedSignersFile="$PWD/allowed_signers" verify-commit COMMIT_ID
```

## for Flarial Devs

I have already contacted the developers at Flarial via email regarding this package. If requested, I would be happy to transfer the namespace to the developers.
