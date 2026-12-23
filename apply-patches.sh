#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
for patch in "$root"/patches/[0-9][0-9]-*.patch; do
    options=(--whitespace=warn)
    # Only match the three metadata lines, independent of release and dependency changes.
    if [[ ${patch##*/} == 01-unofficial-pkgbuild.patch ]]; then
        options+=(--unidiff-zero)
    fi
    git -C "${1:-$root/linux}" apply "${options[@]}" "$patch"
done
