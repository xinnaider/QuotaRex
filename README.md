<p align="center">
  <img src="assets/icon.svg" width="84" height="84" alt="QuotaRex icon" />
</p>

<h1 align="center">QuotaRex</h1>

<p align="center">
  Minimal dark macOS menu bar quota monitor for AI coding tools.<br/>
  Paper Mono typography, native borderless popover, zero clutter.
</p>

---

## Features

- **Two display modes** — switchable inside Settings:
  - **01 List:** compact provider rows with remaining %, 2px bar, and reset countdown.
  - **02 Capsules:** tactile dot-matrix capsules with segmented window meters (`5h`, `7d`, and grouped model pools such as Gemini / Claude in Antigravity).
- **Menu bar styles** — `Icon`, `Selected` (icon + % of the active provider), `All` (side-by-side), or `Bars`, rendered optically centered at native `22pt` height.
- **Native macOS panel** — `NSStatusItem` + borderless top-pinned `NSPanel` with `16pt` continuous corners, `⌘R` refresh, `⌘,` settings, and Launch at Login (`SMAppService`).
- **Real provider icons** — official monochrome vector SVGs for 100+ providers.

## Credits

Powered by [**CodexBar**](https://github.com/steipete/CodexBar) (`CodexBarCLI`) for provider quota fetching and official provider icon assets.

## Requirements

- macOS 14+ (Sonoma or newer)
- Swift 6 toolchain (`xcode-select --install`)
- [`CodexBarCLI`](https://github.com/steipete/CodexBar) installed via Homebrew (`brew install steipete/tap/codexbar`) or placed in `Vendor/Helpers/CodexBarCLI`
- Optional: [Paper Mono](https://github.com/paper-mono) font (falls back to system monospace)

## Build & Install

```bash
./scripts/build-app.sh
open /Applications/QuotaRex.app
```

## License

MIT
