#!/bin/bash
# Assemble the Windows app from this folder. Needs mingw-w64, nsis, Python 3.12+ and the downloads in $DL.
set -e
cd "$(dirname "$0")/.."; ROOT=$PWD; DL=${DL:-/home/user/dl}; O=$ROOT/build/Afterglow; rm -rf "$O"; mkdir -p "$O/runtime/lib" "$O/app"
CC=x86_64-w64-mingw32-gcc
(cd native && x86_64-w64-mingw32-windres app.rc -O coff -o ../build/app.res)
$CC -O2 -s -municode -mwindows -static native/launch.c build/app.res -o "$O/Afterglow.exe" -lshell32
$CC -O2 -s -shared -static native/glow.c -o "$O/runtime/glow.dll" -lcomctl32 -ldwmapi -lshell32 -luser32 -lole32
# Python
T=$DL/py/tools; cp $T/python312.dll $T/python3.dll $T/vcruntime140.dll $T/vcruntime140_1.dll $T/LICENSE.txt "$O/runtime/"; mv "$O/runtime/LICENSE.txt" "$O/runtime/python-license.txt"
for f in _ctypes.pyd libffi-8.dll _socket.pyd select.pyd _queue.pyd unicodedata.pyd _hashlib.pyd libcrypto-3.dll; do cp $T/DLLs/$f "$O/runtime/lib/" 2>/dev/null || true; done
rm -rf build/std; mkdir build/std; cp -r $T/Lib/. build/std/; (cd build/std; rm -rf test idlelib lib2to3 tkinter turtledemo ensurepip site-packages pydoc_data distutils venv unittest sqlite3 xmlrpc wsgiref dbm curses msilib __pycache__ asyncio multiprocessing email html http xml turtle.py)
# Qt: only what a Quick window with file dialogs needs
rm -rf build/qt; mkdir build/qt; for w in $DL/wheels/pyside6_ess*.whl $DL/wheels/shiboken6*.whl; do unzip -q -o "$w" -d build/qt; done
L="$O/runtime/lib"; mkdir -p "$L/PySide6/plugins" "$L/PySide6/qml/QtQuick"; cp -r build/qt/shiboken6 "$L/"; rm -rf "$L"/shiboken6/*.pyi "$L"/shiboken6/include "$L"/shiboken6/lib
Q=build/qt/PySide6; cp $Q/__init__.py $Q/_config.py $Q/_git_pyside_version.py "$L/PySide6/" 2>/dev/null || true
cp $Q/pyside6*.dll $Q/msvcp140*.dll $Q/vcruntime140*.dll "$L/PySide6/"
for m in QtCore QtGui QtNetwork QtOpenGL QtQml QtQuick; do cp $Q/$m.pyd "$L/PySide6/"; done
for m in Core Gui Network OpenGL Qml QmlMeta QmlModels QmlWorkerScript Quick Svg QuickDialogs2 QuickDialogs2Utils QuickDialogs2QuickImpl QuickTemplates2 QuickControls2 QuickControls2Impl QuickControls2Basic QuickControls2BasicStyleImpl QuickLayouts QuickShapes QuickEffects LabsFolderListModel; do cp $Q/Qt6$m.dll "$L/PySide6/" 2>/dev/null || echo "no Qt6$m"; done
cp $Q/opengl32sw.dll "$L/PySide6/" 2>/dev/null || true
for p in platforms/qwindows.dll imageformats/qjpeg.dll imageformats/qsvg.dll imageformats/qico.dll iconengines/qsvgicon.dll; do mkdir -p "$L/PySide6/plugins/$(dirname $p)"; cp $Q/plugins/$p "$L/PySide6/plugins/$p"; done
cp -r $Q/qml/QtQml "$L/PySide6/qml/"; [ -d $Q/qml/QML ] && cp -r $Q/qml/QML "$L/PySide6/qml/"; cp $Q/qml/QtQuick/{qmldir,*.dll} "$L/PySide6/qml/QtQuick/" 2>/dev/null || true
for d in Window Dialogs Layouts Templates Shapes Effects; do cp -r $Q/qml/QtQuick/$d "$L/PySide6/qml/QtQuick/" 2>/dev/null || echo "no $d"; done
mkdir -p "$L/PySide6/qml/QtQuick/Controls"; cp $Q/qml/QtQuick/Controls/{qmldir,*.dll} "$L/PySide6/qml/QtQuick/Controls/"; cp -r $Q/qml/QtQuick/Controls/{Basic,impl} "$L/PySide6/qml/QtQuick/Controls/"
find "$L/PySide6/qml" \( -name '*.qmltypes' -o -name '*.pdb' \) -delete
unzip -q -o $DL/wheels/mpv-*.whl mpv.py -d "$L"
cp $DL/mpv/libmpv-2.dll "$O/runtime/"
# Bytecode for the same Python that ships
PY312=${PY312:-python3.12}; $PY312 -c 'import sys; assert sys.version_info[:2]==(3,12)'
$PY312 -m compileall -q -b build/std "$L"; find "$L" -name '*.py' -delete; find build/std -name '*.py' -delete; find "$O" build/std -name __pycache__ -prune -exec rm -rf {} +
rm -f "$O/runtime/python312.zip"; (cd build/std; zip -q -0 -r "$O/runtime/python312.zip" . -i '*.pyc')
printf 'python312.zip\nlib\n' > "$O/runtime/python312._pth"
cp -r app/. "$O/app/"; $PY312 -m compileall -q -b "$O/app"; find "$O/app" -name '*.py' -delete; find "$O/app" -name __pycache__ -prune -exec rm -rf {} +; rm -f "$O"/app/shaders/*.frag
cp LICENSES.txt "$O/"
du -sh "$O"
