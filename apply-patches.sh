#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
git -C "${1:-$root/linux}" apply "$root"/patches/[0-9][0-9]-*.patch
