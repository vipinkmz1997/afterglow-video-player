# Afterglow

A video and music player for Windows that takes its colour from whatever you are watching.

![Afterglow](docs/media/share.jpg)

- **[See the page](https://vipinkmz1997.github.io/afterglow-video-player/)**
- **[Download the newest installer](https://github.com/vipinkmz1997/afterglow-video-player/releases/latest/download/Afterglow-Setup.exe)** for 64-bit Windows 10 and 11

Windows may say it protected your PC, because the installer isn't signed. Choose **More info**, then **Run anyway**.

## What is here

- `app/` the application: the interface is Qt Quick (`app/qml`), playback is libmpv (`app/engine.py`), and thumbnails are drawn by a separate low-priority process (`app/worker.py`)
- `native/` launcher and window helper in C
- `tools/build.sh` assembles `build/Afterglow`; `tools/installer.nsi` makes the installer
- `tools/demo.frag`, `tools/demo.py` and `tools/audio.py` draw the demo film and its music
- `docs/` the download page, served by GitHub Pages

Building needs Linux with mingw-w64, nsis and Python 3.12, plus these unpacked under `$DL`: the libmpv dev package (`mpv/`), the NuGet `python` 3.12 package (`py/`) and the Windows wheels for PySide6-Essentials, shiboken6 and mpv (`wheels/`).

## Publishing a new version

1. Create a GitHub release tagged with the version, such as `v1.2.0`, and mark it as the latest.
2. Attach the installer, named exactly `Afterglow-Setup.exe`.

The download page needs no edit. Its button links to the latest release's `Afterglow-Setup.exe`, and it reads the version number and size from GitHub.

## Licence

GPL, version 3 or later. See [LICENSE](LICENSE), and [LICENSES.txt](LICENSES.txt) for the projects Afterglow is built on.
