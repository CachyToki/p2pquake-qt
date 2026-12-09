# Third-party notices

このソフトウェアには、以下の第三者の著作物が含まれています。

## epsp-area.csv

- 対象ファイル: `resources/epsp-area.csv` (実行ファイルにリソースとして埋め込まれています)
- 入手元: [p2pquake/epsp-specifications](https://github.com/p2pquake/epsp-specifications)
- ライセンス: MIT License

```
MIT License

Copyright (c) 2018 takuya (P2PQuake)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## AppImage 版に同梱しているライブラリ

AppImage 版 (`p2pquake-qt-<version>-x86_64.AppImage`) には、実行に必要な次のライブラリをそのまま同梱しています。
いずれも改変していません。tar.xz 版と Flatpak 版には含まれません (システムまたは Flatpak ランタイムのものを使います)。

- [Qt 6](https://www.qt.io/) (Qt Base, Qt WebSockets, Qt Multimedia, Qt Wayland など): GNU LGPL v3。
  ソースコードは <https://download.qt.io/official_releases/qt/> から入手できます。
- [FFmpeg](https://ffmpeg.org/) (Qt Multimedia が使用): GNU LGPL v2.1 以降。
  ソースコードは <https://ffmpeg.org/download.html> から入手できます。
- その他、ビルド環境 (Ubuntu) の共有ライブラリ (libxcb、libxkbcommon、libpulse など)。
  それぞれのライセンスに従います。

LGPL の条件により、AppImage を展開 (`--appimage-extract`) して同梱のライブラリを差し替えることができます。
