#!/bin/sh
# Builds cacafire and cacademo into out/: libcaca with its curses driver (or
# the Windows console driver), static, and only these two programs. No X11,
# OpenGL, Imlib2, zlib, bindings or documentation. The compiler and flags
# come from the environment, so one script serves every target (see
# .github/workflows/release.yml):
#
#   asciiverse/build.sh                                        # Linux
#   STATIC=1 asciiverse/build.sh                               # Alpine, static musl
#   CPPFLAGS=-I$NC/include LDFLAGS=-L$NC/lib asciiverse/build.sh  # macOS, ncurses built static
#   HOST=x86_64-w64-mingw32 EXE=.exe STATIC=1 asciiverse/build.sh  # Windows console
#
# Needs autoconf, automake and libtool (the tree has no generated configure).
set -eu
cd "$(dirname "$0")/.."
top=$(pwd)
EXE="${EXE:-}"
[ -x configure ] || ./bootstrap >/dev/null
rm -rf out && mkdir -p out/obj
cflags="${CFLAGS:--O2}"
if [ -n "${HOST:-}" ]; then
  drivers="--host=$HOST --enable-win32 --disable-ncurses"
  # the programs link the static library, not a DLL's import stubs
  cflags="$cflags -DCACA_STATIC"
  # llvm-mingw (ARM64) has sprintf_s and vsnprintf_s only as inlines in
  # <stdio.h>, which configure's link test does not see; libcaca's own
  # stand-ins would then clash with them
  case "$HOST" in aarch64-*) export ac_cv_func_vsnprintf_s=yes ac_cv_func_sprintf_s=yes ;; esac
else
  drivers="--enable-ncurses --disable-win32"
fi
cd out/obj
"$top/configure" $drivers \
  --disable-shared --enable-static \
  --disable-slang --disable-conio --disable-x11 --disable-gl --disable-cocoa \
  --disable-network --disable-vga --disable-imlib2 --disable-doc \
  --disable-cxx --disable-python --disable-ruby --disable-java --disable-csharp \
  --disable-cppunit --disable-zzuf --disable-plugins \
  ac_cv_header_zlib_h=no ac_cv_lib_z_gzopen=no \
  CFLAGS="$cflags" >configure.log 2>&1 || { tail -40 configure.log; exit 1; }
grep -q 'define USE_NCURSES 1\|define USE_WIN32 1' config.h || { echo "no display driver"; exit 1; }
make -j"$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)" -C caca libcaca.la >make.log 2>&1 || { tail -40 make.log; exit 1; }
# libtool's -all-static links every library statically, the C library too
link=${STATIC:+-all-static}
make -C src cacafire$EXE cacademo$EXE LDFLAGS="${LDFLAGS:-} $link" >>make.log 2>&1 || { tail -40 make.log; exit 1; }
cp "src/cacafire$EXE" "src/cacademo$EXE" "$top/out/"
cd "$top"
${STRIP:-strip} "out/cacafire$EXE" "out/cacademo$EXE" 2>/dev/null || true
echo "built out/cacafire$EXE out/cacademo$EXE"
