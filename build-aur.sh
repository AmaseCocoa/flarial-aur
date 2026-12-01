#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
output=${1:?Usage: bash build-aur.sh NEW_OUTPUT_DIRECTORY}
image=docker.io/library/archlinux:base-devel@sha256:25f10772416c8021a1a6bbdc2598c76b71645cc405335b52c02d13bdf37059a3

upstream=$(git -C "$root/linux" rev-parse HEAD)
pinned=$(git -C "$root" rev-parse :linux)
if [[ "$upstream" != "$pinned" ]]; then
    echo "Expected linux at $pinned, found $upstream." >&2
    exit 1
fi
source_date_epoch=$(git -C "$root/linux" show -s --format=%ct "$upstream")

mkdir -- "$output"
output=$(cd -- "$output" && pwd)
source=$(mktemp -d)
trap 'rm -rf -- "$source"' EXIT
git -C "$root/linux" archive "$upstream" -- LICENSE packaging assets/flarial-launcher.png |
    tar -xf - -C "$source"
bash "$root/apply-patches.sh" "$source"

mkdir -- "$output/aur" "$output/build"
cp -- "$source"/packaging/aur/flarial-launcher-bin/{PKGBUILD,flarial-launcher,flarial-launcher.desktop,LICENSE-NOTES.md} "$output/aur/"
cp -- "$source"/{LICENSE,packaging/install.sh,assets/flarial-launcher.png} "$output/aur/"

docker run --rm --interactive --platform linux/amd64 --network none \
    --user "$(id -u):$(id -g)" --env HOME=/tmp \
    --env "SOURCE_DATE_EPOCH=$source_date_epoch" --env LC_ALL=C \
    --mount "type=bind,source=$output,target=/out" --workdir /out/aur \
    "$image" bash -euo pipefail -s <<'BUILD'
# Generate checksums from the staged sources and validate them with makepkg.
sed -i '/^sha256sums=/d' PKGBUILD
makepkg --geninteg >> PKGBUILD.tmp
cat PKGBUILD.tmp >> PKGBUILD
rm PKGBUILD.tmp
makepkg --printsrcinfo > .SRCINFO

# The bootstrap only copies local files. Runtime dependencies belong in the package metadata.
BUILDDIR=/tmp PKGDEST=/out/build makepkg --nodeps --noconfirm
pacman -Qlp /out/build/*.pkg.tar.zst
BUILD

{
    printf 'Packaging commit: %s\n' "$(git -C "$root" rev-parse HEAD)"
    printf 'Upstream commit: %s\n' "$upstream"
    printf 'Build image: %s\n' "$image"
} | tee "$output/provenance.txt"
