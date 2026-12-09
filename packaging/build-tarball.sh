#!/usr/bin/env bash
# ビルド済みの tar.xz を作る。Qt は同梱しないので、実行にはシステムの Qt 6 が必要。
#
#   packaging/build-tarball.sh [出力先ディレクトリ (既定: dist)]
#
# 出力: p2pquake-qt-<version>-linux-<arch>.tar.xz
#   p2pquake-qt-<version>-linux-<arch>/
#     bin/p2pquake-qt
#     share/applications, share/icons, share/metainfo, share/doc
#     INSTALL.txt
set -euo pipefail

src=$(cd "$(dirname "$0")/.." && pwd)
out=$(mkdir -p "${1:-$src/dist}" && cd "${1:-$src/dist}" && pwd)
version=$(sed -n 's/^project(p2pquake-qt VERSION \([0-9.]*\).*/\1/p' "$src/CMakeLists.txt")
name="p2pquake-qt-$version-linux-$(uname -m)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cmake -S "$src" -B "$work/build" -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build "$work/build"
ctest --test-dir "$work/build" --output-on-failure
cmake --install "$work/build" --prefix "$work/$name" --strip
install -m 644 "$src/packaging/tarball/INSTALL.txt" "$work/$name/INSTALL.txt"

# 中身の順序と所有者を固定して、同じソースからは同じアーカイブになるようにする。
mtime=${SOURCE_DATE_EPOCH:-$(git -C "$src" log -1 --format=%ct 2>/dev/null || date +%s)}
tar -C "$work" --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$mtime" \
    -cf - "$name" | xz -9e -T0 > "$out/$name.tar.xz"
echo "$out/$name.tar.xz"
