#!/usr/bin/env bash
# Qt を同梱した AppImage を作る。linuxdeploy と linuxdeploy-plugin-qt を使う。
#
#   packaging/build-appimage.sh [出力先ディレクトリ (既定: dist)]
#
# 必要なもの: cmake, ninja, curl, rsvg-convert (librsvg)
#
# 環境変数:
#   QMAKE           同梱する Qt の qmake (既定: PATH 上の qmake6 または qmake)
#   LINUXDEPLOY_DIR linuxdeploy を置くディレクトリ (既定: build-tools)。無ければダウンロードする。
#
# 出力: p2pquake-qt-<version>-<arch>.AppImage
set -euo pipefail

src=$(cd "$(dirname "$0")/.." && pwd)
out=$(mkdir -p "${1:-$src/dist}" && cd "${1:-$src/dist}" && pwd)
version=$(sed -n 's/^project(p2pquake-qt VERSION \([0-9.]*\).*/\1/p' "$src/CMakeLists.txt")
arch=$(uname -m)
app_id=io.github.CachyToki.P2PQuakeQt

tools=${LINUXDEPLOY_DIR:-$src/build-tools}
mkdir -p "$tools"
fetch() { # fetch <ファイル名> <URL>
    if [[ ! -x "$tools/$1" ]]; then
        curl -fL --retry 3 -o "$tools/$1" "$2"
        chmod +x "$tools/$1"
    fi
}
fetch "linuxdeploy-$arch.AppImage" \
    "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-$arch.AppImage"
fetch "linuxdeploy-plugin-qt-$arch.AppImage" \
    "https://github.com/linuxdeploy/linuxdeploy-plugin-qt/releases/download/continuous/linuxdeploy-plugin-qt-$arch.AppImage"

export QMAKE=${QMAKE:-$(command -v qmake6 || command -v qmake)}
qt_libs=$("$QMAKE" -query QT_INSTALL_LIBS)
qt_plugins=$("$QMAKE" -query QT_INSTALL_PLUGINS)
echo "Qt: $("$QMAKE" -query QT_VERSION) ($QMAKE)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
appdir="$work/AppDir"

cmake -S "$src" -B "$work/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DP2PQUAKE_BUILD_TESTS=OFF -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_PREFIX_PATH="$("$QMAKE" -query QT_INSTALL_PREFIX)"
cmake --build "$work/build"
DESTDIR="$appdir" cmake --install "$work/build" --strip

# appimagetool は AppImage のアイコン (.DirIcon) に PNG を求めるので、SVG から 256px の PNG を作る。
png_dir="$appdir/usr/share/icons/hicolor/256x256/apps"
mkdir -p "$png_dir"
rsvg-convert -w 256 -h 256 -o "$png_dir/$app_id.png" "$src/resources/p2pquake-qt.svg"

# FUSE が無い環境 (CI のコンテナなど) でも linuxdeploy を動かせるようにする。
export APPIMAGE_EXTRACT_AND_RUN=1
# linuxdeploy 同梱の古い strip は新しいディストリビューションのライブラリ (.relr.dyn) を扱えず失敗する。
# アプリ本体は cmake --install --strip で済んでいるので、linuxdeploy では strip しない。
export NO_STRIP=1
export PATH="$tools:$PATH"
export LD_LIBRARY_PATH="$qt_libs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# Wayland のプラグイン名は Qt の版で違う (6.10 以降は qtbase の libqwayland.so 1 つ、
# それより前は qtwayland の libqwayland-egl.so / libqwayland-generic.so)。
wayland_platforms=()
for plugin in libqwayland.so libqwayland-egl.so libqwayland-generic.so; do
    [[ -e "$qt_plugins/platforms/$plugin" ]] && wayland_platforms+=("$plugin")
done
if ((${#wayland_platforms[@]} == 0)); then
    echo "error: Qt に Wayland のプラットフォームプラグインがありません ($qt_plugins/platforms)" >&2
    exit 1
fi
EXTRA_PLATFORM_PLUGINS=$(IFS=';'; echo "${wayland_platforms[*]}")
export EXTRA_PLATFORM_PLUGINS
if compgen -G "$qt_libs/libQt6WaylandCompositor.so*" > /dev/null; then
    export EXTRA_QT_MODULES="waylandcompositor"
fi

linuxdeploy=("$tools/linuxdeploy-$arch.AppImage" --appdir "$appdir"
    --desktop-file "$appdir/usr/share/applications/$app_id.desktop"
    --icon-file "$png_dir/$app_id.png")

"${linuxdeploy[@]}" --plugin qt

# linuxdeploy-plugin-qt が入れなかったプラグインを自分で入れる。
#   tls: wss:// の接続に使う TLS バックエンド
#   wayland-*: Wayland でウィンドウを出すのに要るシェル統合など
for dir in tls wayland-shell-integration wayland-decoration-client wayland-graphics-integration-client; do
    if [[ -d "$qt_plugins/$dir" && ! -d "$appdir/usr/plugins/$dir" ]]; then
        echo "linuxdeploy-plugin-qt が入れなかったので追加: plugins/$dir"
        mkdir -p "$appdir/usr/plugins/$dir"
        cp "$qt_plugins/$dir"/*.so "$appdir/usr/plugins/$dir/"
        "${linuxdeploy[@]}" --deploy-deps-only "$appdir/usr/plugins/$dir"
    fi
done

# 必要なプラグインが揃っているか確かめる。足りなければ AppImage を作らずに失敗させる。
missing=0
for plugin in platforms/libqxcb.so "platforms/${wayland_platforms[0]}" tls/libqopensslbackend.so         wayland-shell-integration/libxdg-shell.so; do
    if [[ ! -e "$appdir/usr/plugins/$plugin" ]]; then
        echo "error: AppDir に $plugin がありません" >&2
        missing=1
    fi
done
if ! compgen -G "$appdir/usr/plugins/multimedia/*.so" > /dev/null; then
    echo "error: AppDir に Qt Multimedia のバックエンドプラグインがありません" >&2
    missing=1
fi
((missing == 0))

# AppImage のアイコン (.DirIcon) は PNG にする。
rm -f "$appdir/$app_id.svg"
cp "$png_dir/$app_id.png" "$appdir/$app_id.png"
ln -sf "$app_id.png" "$appdir/.DirIcon"

export LDAI_OUTPUT="$out/p2pquake-qt-$version-$arch.AppImage"
export OUTPUT="$LDAI_OUTPUT" # 古い linuxdeploy-plugin-appimage 向け
export LINUXDEPLOY_OUTPUT_VERSION="$version"
"${linuxdeploy[@]}" --output appimage
echo "$LDAI_OUTPUT"
