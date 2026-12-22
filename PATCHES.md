# Changes from upstream

This is the Asciiverse packaging of two programs from
[libcaca](https://github.com/cacalabs/libcaca), Sam Hocevar's colour ASCII
art library: **cacafire**, the burning fire from AAlib's aafire (Jan
Hubicka) ported to libcaca in 2003, and **cacademo**, its effects reel
(plasma, metaballs, moire, Matrix rain, rotozoom; 2006, from Michele Bini's,
Jean-Yves Lamoureux's and Sam Hocevar's earlier demos). Upstream is the
`upstream` remote; the `asciiverse` branch carries the changes below. Two
catalog titles come from this one repository: `cacafire` and `cacademo`.

Built from upstream `master` at `de48e1a` (2026-08-14, "Fix build
warning"), 18 commits after the last release, v0.99.beta20 (2021-10-19),
so the version here is 0.99.beta20+20260814. Those commits fix img2txt, the
Ruby binding and an overflow check, and touch nothing these two programs
use. Only libcaca itself (with its curses driver, or its Windows console
driver) and these two programs are built.

Licences as upstream: libcaca and cacademo are WTFPL (`COPYING`); cacafire
(`src/aafire.c`), coming from AAlib, is LGPL-2.1-or-later
(`COPYING.LGPL`). `src/av-quit.h` is ours, under the terms of the program
that includes it.

## Both programs

- **Any key quits.** Upstream quit only on Esc, Ctrl+C and Ctrl+Z; q did
  nothing. Now Space still pauses, cacademo's Enter still moves on to the
  next effect, and every other key quits.
- **SIGTERM, SIGHUP, SIGQUIT and an outside SIGINT put the terminal back.**
  `src/av-quit.h` sets a flag the main loop checks, so the program leaves
  through `caca_free_display()` (which ends curses) and exits 0. Upstream,
  ncurses' own handlers already restored the terminal on SIGTERM and SIGINT
  (exit 1), but SIGHUP killed the program outright (exit 129) with its
  picture left on screen.
- **A terminal that goes away ends the program.** The loop also polls
  stdin for a hang-up, so a closed window or a killed tmux server ends it
  even without SIGHUP. Upstream died of SIGHUP there, which works too;
  tested with `tmux kill-server`, both versions.

## cacafire (`src/aafire.c`)

- **Started in a small terminal, it no longer crashes.** The fire buffer
  was `2 * width` by `2 * height - 4` pixels, which is zero or negative
  below three rows: upstream segfaulted (exit 139) when started at 2x2 or
  10x2. The buffer now has a floor of 8x8 pixels and is scaled down to the
  canvas; started at 1x1 and 2x1, it runs and quits cleanly.
- **A resize makes the fire again for the new size.** Upstream sized the
  fire once at start and stretched that picture over any later window;
  now the buffer, its dither
  and the heat table are rebuilt whenever the canvas changes size. The
  buffer is allocated as `XSIZ * (YSIZ + 4)` bytes, the same as upstream's
  `4 * width * height` for a full-size canvas, and freed on exit with the
  dither.

## cacademo (`src/cacademo.c`)

- **Matrix read outside its drops.** Each falling column picks its
  characters with `str[(y - j) % len]`; above the top row `y - j` is
  negative, C's `%` keeps the sign, and the index went before the string
  (AddressSanitizer: global-buffer-overflow in `matrix`, every time the
  effect ran). The index is now kept in the string. Those characters are
  above the screen and never drawn, so the picture is the same.
- **The effects are dealt like a shuffled deck.** Upstream picked each
  next effect at random, only never the one just shown, so the reel often
  went Matrix, plasma, Matrix and left others out for minutes (three
  recorded takes each repeated one effect within 40 seconds). Now each of
  the five plays once before any plays again, in a new random order every
  round, and a round never opens with the effect that closed the last.
- **n and Tab move on to the next effect** as well as Enter (and Enter as
  `\n` too), since every other key now quits.

## Checks

Run in tmux at 100x30 and resized through 40x12, 1x1, 2x1, 3x2, 1x30,
100x1, 200x60 and 5x5, plus 30 random sizes with an effect change after
each (cacademo), under AddressSanitizer and UndefinedBehaviorSanitizer:
clean. SIGTERM, SIGHUP, SIGINT and SIGQUIT each leave the shell with echo
and canonical mode back. Tests and recordings ran under
`systemd-run --user --scope -p MemoryMax=4G`.

## Build (`asciiverse/`)

- `build.sh` runs upstream's `bootstrap` and `configure` with every driver
  but curses (or the Windows console) off, no zlib, no bindings and no
  documentation, builds the static library and the two programs into
  `out/`. Linux builds in Alpine fully static (libtool's `-all-static`);
  macOS links ncurses 6.5 built static in the workflow, reading the
  system's terminfo; Windows is cross-built with MinGW (`-DCACA_STATIC`, as
  the programs link the static library) and its console driver, built in a
  container here, not run. Windows ARM64 (since v0.99.beta20+20260814-av.2)
  is cross-built the same way with llvm-mingw 20261202; its `<stdio.h>`
  has `sprintf_s` and `vsnprintf_s` only as inlines, which configure's
  link test misses, so `build.sh` tells configure they exist and
  libcaca's own stand-ins (`caca/string.c`, `caca/figfont.c`) stay out.
- `package.sh` makes one archive per title and target,
  `cacafire-<target>` and `cacademo-<target>`, as the catalog expects.
- `record-preview.sh` records each 100x30 preview through tmux and
  asciinema, re-encoded by `cast-cap-fps.py` (from Asciiverse's other
  demos) at 15 fps for cacafire and 12 for cacademo, whose every cell
  changes every frame.
- `.github/workflows/release.yml` builds static musl Linux (x86_64,
  aarch64), macOS (Intel and Apple silicon) and Windows on a pushed
  `*-av.*` tag and attaches the archives and `SHA256SUMS` to a release.
  Upstream's Travis files are left as they are.

- **macOS archives carried over.** The macOS archives in v0.99.beta20+20260814-av.2 are the ones
  from v0.99.beta20+20260814-av.1, unchanged: that release changed only Windows, and GitHub's
  Mac runners were oversubscribed. The workflow's `macos` job is off
  (`if: ${{ false }}`) and `macos-carry` downloads them instead; remove the
  `if` to build them again.
