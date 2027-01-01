#!/bin/bash
set -e
cd /Users/owen/Downloads/PJs/TXtrash/work
mkdir -p tests/obj_v77
x86_64-w64-mingw32-gcc -O2 -c -I tests/minhook/include tests/archhook.c -o tests/obj_v77/archhook.o
x86_64-w64-mingw32-gcc -O2 -c tests/dbg/dbglog.c -o tests/obj_v77/dbglog.o
x86_64-w64-mingw32-gcc -O2 -c -I tests -I tests/minhook/include tests/renderdiag.c -o tests/renderdiag_full.o
if [ ! -f tests/snap_full.o ]; then x86_64-w64-mingw32-gcc -O2 -c tests/snapthreads.c -o tests/snap_full.o; fi
x86_64-w64-mingw32-g++ -O2 -shared -o tests/archhook_new_v77.dll tests/obj_v77/archhook.o tests/obj_v77/dbglog.o tests/renderdiag_full.o tests/snap_full.o tests/minhook/libminhook.a tests/archhook_full.def -static -lpsapi -lws2_32 -luser32 -ladvapi32
ls -la tests/archhook_new_v77.dll
