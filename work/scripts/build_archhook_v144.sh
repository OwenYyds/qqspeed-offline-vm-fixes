#!/bin/bash
set -e
cd "$(dirname "$0")/.."
mkdir -p tests/obj_v144
x86_64-w64-mingw32-gcc -O2 -c -I tests/minhook/include tests/archhook.c -o tests/obj_v144/archhook.o
x86_64-w64-mingw32-gcc -O2 -c tests/dbg/dbglog.c -o tests/obj_v144/dbglog.o
x86_64-w64-mingw32-g++ -O2 -shared -o tests/archhook_new_v144.dll tests/obj_v144/archhook.o tests/obj_v144/dbglog.o tests/renderdiag_full.o tests/snap_full.o tests/minhook/libminhook.a tests/archhook_full.def -static -lpsapi -lws2_32 -luser32 -ladvapi32
ls -l tests/archhook_new_v144.dll
shasum -a 256 tests/archhook_new_v144.dll
