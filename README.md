# MarkdownEditor

MarkdownEditor is a simple and user-friendly macOS app for editing (and previewing) Markdown files. It provides (a live preview,) image support, and table editing features to make working with Markdown documents efficient.

![screenshot](./screenshot.png)

## Features
- Edit (and preview) Markdown files in real time
- Side-by-side view scrolls editor and preview together, line by line (can be switched off in the toolbar)
- Insert and manage images; local images next to the document show up in the preview (`![](image.png)` or `<img src="image.png">`)
- Table editing support
- Mermaid diagrams in the preview (fenced `mermaid` code blocks), rendered offline
- Find and replace (⌘F, ⌥⌘F)
- Updates itself: a new release is downloaded, checked and installed on restart (also via “Check for Updates…”)
- Reloads files that other applications have changed (can be turned off in Settings); asks first if you have unsaved changes
- Clean and intuitive interface

## Installation

### Prebuilt DMG
A ready-to-run build is available on the [Releases](https://github.com/dirkclemens/MarkdownEditor/releases/latest) page as `MarkdownEditor.dmg` (ad-hoc signed, Universal: Apple Silicon and Intel). Since it isn't notarized by Apple, macOS blocks it on first launch. Remove the quarantine flag before opening:

```bash
xattr -dr com.apple.quarantine /Applications/MarkdownEditor.app
```

### Build from source
1. Clone the repository:
   ```bash
   git clone https://github.com/dirkclemens/MarkdownEditor.git
   ```
2. Open `MarkdownEditor.xcodeproj` in Xcode.
3. Build and run the app on your Mac.

## Requirements
- macOS 15.0 or later (the toolbar uses the macOS 26 design where available)
- Xcode 26 or later

## Folder Structure
- `MarkdownEditor/` – Main app source code

The editor component, themes and the Markdown-to-HTML converter live in the
Swift package [MarkdownEditorKit](https://github.com/dirkclemens/MarkdownEditorKit),
which is shared with [xNotes](https://github.com/dirkclemens/xNotes).

## License

The preview bundles [Mermaid](https://github.com/mermaid-js/mermaid) (MIT License, see `MarkdownEditor/Mermaid/mermaid-LICENSE.txt`). The libraries contained in it keep their own licenses, see [mermaid-THIRD-PARTY-NOTICES.txt](MarkdownEditor/Mermaid/mermaid-THIRD-PARTY-NOTICES.txt).

This project is licensed under the [PolyForm Noncommercial License 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0) — see [LICENSE](LICENSE) for details. Free for noncommercial use; commercial use requires a separate license from the author.

---

Feel free to contribute or open issues for suggestions and bug reports!
