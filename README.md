<div align="center">
  <img src="screenshots/AppIcon1024.png" width="180" alt="KyakContainer icon">
  <h1>KyakContainer</h1>
  <p><b>Run iOS apps without installing them, plus your own little programs.</b></p>
  <p>Version 4.0 · iOS / iPadOS 15+ · <code>com.VsakTech.KyakContainer</code></p>
</div>

KyakContainer is VsakTech's fork of [LiveContainer](https://github.com/LiveContainer/LiveContainer).

## What's in it

| Tab | What you get |
|---|---|
| **Sources** | 10 recommended sources with one-tap Add, plus any AltStore source you like |
| **Apps** | Install IPA files (from Files or a URL) and launch them inside the container |
| **Runner** | Write or import HTML, JavaScript or Python, keep it in named slots, run it full screen |

**Settings** (gear button on the Apps tab): accent colour presets and custom picker, icon-based dynamic colours,
light / dark / system appearance, tinted background, card roundness, and which tab opens on launch.
Grid or list for Apps and Runner (separate switches), rain / snow / thunder effects, and English or phone language (French included for the new text).
There may also be something at the very bottom.

### Runner notes
- Slots save as you type. Swipe a slot right to run it, left to delete it.
- Full screen hides the status bar; the faded ✕ in the corner closes it.
- *Run in window* opens floating windows you can drag, resize and minimise, several at once.
- Python runs through [Pyodide](https://pyodide.org) and needs an internet connection.
- Only run code you trust.

### Recommended sources
LiveContainer, SideStore Community, Feather, StikDebug, UTM, DolphiniOS, Provenance, Flycast, PojavLauncher, Aidoku.
These are third-party sources; VsakTech does not control what they ship.

## Install
1. Open the [latest nightly release](../../releases/tag/nightly) and download the `.ipa`.
2. Sideload it with AltStore 2.0+ or SideStore 0.6.0+.
3. Keep app extensions if you want multitasking (iOS 16+).

For certificates, JIT, tweaks and multiple containers, the
[LiveContainer docs](https://livecontainer.github.io/docs/intro) apply.

**File picker not opening inside a guest app?** Long-press the app → Settings → turn on *Fix File Picker*.

## Build
Clone with submodules (`git clone --recursive`), open `LiveContainer.xcodeproj`, set your team in
`xcconfigs/Global.xcconfig`, and build. Every push is also built by GitHub Actions.

## Credits and licence
Built on [LiveContainer](https://github.com/LiveContainer/LiveContainer) by khanhduytran0, hugeBlack and contributors.
Licensed under [AGPL-3.0](LICENSE).

<div align="center"><sub>made by VsakTech with ❤️</sub></div>
