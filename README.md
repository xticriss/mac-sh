# Silent Hill 1 — macOS (Apple Silicon) Port

Native **macOS / Apple Silicon (arm64)** build of the AI-assisted Silent Hill 1
PC port, which is itself built on the PSX decompilation + the **PsyCross** HAL
(PSY-Q compatibility layer).

This repo does **not** contain the game, the engine source, or any assets. It is
a thin **patch overlay**: a set of macOS-specific fixes applied on top of the
upstream repos, plus a build script that wires it all together.

https://github.com/SlickAmogus/silent-hill-decomp builds on Windows; these
patches make the same sources build and run natively on macOS.

---

## What you need

- A Mac with **Apple Silicon** (M1 or later), macOS 11+
- **Xcode Command Line Tools**: `xcode-select --install`
- **Homebrew** packages: `brew install sdl2 openal-soft cmake ninja git`
- A **legal copy of Silent Hill (USA)** as a `.bin` + `.cue` disc image
  (dump your own disc). No game data is included or distributed here.

## Build it yourself

There is **no prebuilt binary**. A compiled app would embed the decompiled game
code, so — as is standard for decompilation projects — only the macOS patches
and build script are distributed. You build from source and supply your own disc
image.

```sh
git clone <this-repo> sh1-mac-port
cd sh1-mac-port
./build_mac.sh "/path/to/Silent Hill (USA)"   # dir containing the .bin and .cue
```

The script clones the upstream repos at known-good commits, applies the patches
in `patches/`, builds with clang/Ninja, and packages `dist/Silent Hill.app`.

Launch it:

```sh
open "dist/Silent Hill.app"
```

## Controls (keyboard)

| Key | Action |
|-----|--------|
| Arrows | Move |
| Return | Start / Confirm |
| C | Cross — Action / Shoot |
| V | Circle — Flashlight |
| Z | Triangle — Map |
| X / Shift | Square — Run |
| Space | Select — open inventory |
| Esc | Pause |

---

## What the patches fix (macOS / 64-bit)

The upstream port targets Windows (MinGW64, GCC). macOS differs in two ways that
break the build and runtime: it's **LP64** (vs Windows LLP64) and uses **clang**
(stricter than GCC). The patches address:

- **64-bit pointer detection** for the PSX GPU primitives on arm64 (`__aarch64__`
  / `__LP64__`, not just `_M_X64` / `__amd64__`).
- **clang strictness**: tolerate the decomp's K&R-era implicit declarations;
  hoist GCC nested functions (clang has no such extension) to file scope; add
  missing forward declarations.
- **Platform glue**: POSIX crash handler, `<malloc.h>` guard, Win32 console
  guarded behind `_WIN32`, `.app`-bundle path resolution via `SDL_GetBasePath`.
- **OpenAL / SDL2 linking** for Homebrew's keg-only `openal-soft`.
- **SPU audio crash (SIGBUS):** a failed SPU malloc returns `-1`; PSX hardware
  masks transfer addresses to its 512 KB RAM, but the HAL did unmasked 64-bit
  pointer math (`base + 0xFFFFFFFF` → 4 GB out of bounds). Now masked to match
  hardware.
- **Retina/HiDPI viewport:** the GL viewport now uses `SDL_GL_GetDrawableSize`
  (pixels) instead of window points, so content fills the whole framebuffer
  instead of a corner.

Default config ships **pillarbox** (4:3, PSX-faithful) rendering.

## Known issues

- **Widescreen (Hor+)** is not clean on this port: it either shows clipped
  geometry at the edges or empty fog beyond the 4:3 frustum. Pillarbox is the
  recommended mode. Set `widescreen_mode = 1` in `config.cfg` to experiment.
- **Cheryl falls through the floor** in the intro cutscene. The fixed-point math
  is platform-independent (s64 intermediates), so this is **not** a 64-bit issue
  — likely an upstream work-in-progress glitch present on Windows too.
- Other maps beyond `map0_s00` rely on stub headers unless built with
  `-DSH_BUILD_MAP_DLLS=ON` (not covered by the default build).

## Credits & upstream

- AI-assisted PC port + decomp: **SlickAmogus** —
  https://github.com/SlickAmogus/silent-hill-decomp
- PsyCross fork used by the port: https://github.com/SlickAmogus/PsyCross
- Original decompilation: **Vatuu** — https://github.com/Vatuu/silent-hill-decomp
- PsyCross HAL: **OpenDriver2** — https://github.com/OpenDriver2/PsyCross

All engine/game code belongs to those projects and their authors. *Silent Hill*
is © Konami; this is a fan/preservation effort and ships no copyrighted assets.
Bring your own legally-dumped disc image.
