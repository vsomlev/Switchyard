<p align="center">
  <img src="docs/icon.png" width="160" alt="Switchyard app icon">
</p>

# Switchyard

A macOS Finder toolbar button that opens the **current folder** in the app you pick —
VS Code, a terminal, an IDE, whatever you configure. Inspired by the Linux app
[Junction](https://github.com/sonnyp/Junction).

<p align="center">
  <img src="docs/picker.png" width="720" alt="Switchyard picker">
</p>

<p align="center">
  <img src="docs/settings.png" width="620" alt="Switchyard Settings window">
</p>

## Install

1. Download `Switchyard.dmg` from the [latest release](../../releases/latest).
2. Open it and drag **Switchyard** to **Applications**.
3. It's not signed, so clear the quarantine flag once:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Switchyard.app
   ```
4. Open a Finder window, hold **⌘** and **drag `Switchyard.app` onto the toolbar**.
5. Click it once and approve the *"control Finder"* prompt.

## Use

Click the toolbar button → pick an app → it opens the current Finder folder there
(or the selected items, if any). Keys: **1–9** pick directly, **← →** / type a name to
highlight, **Return** opens, **Esc** cancels. Below the apps: **Copy Path** (**C**) and
**Open in Terminal** (**T**). Apps are ordered by how often you pick them (toggle in Settings); pinned
apps always come first.

Also available from Finder's right-click menu → **Services → Open in Switchyard…**
(assign it a shortcut in System Settings → Keyboard → Keyboard Shortcuts → Services).

Click the **gear** (or **⌥-click** the toolbar button) to open **Settings**, where you
can add/remove/reorder apps, enable/disable them, or **Add installed…** to auto-detect
supported apps.

## Build from source

Built with Xcode 27; needs Xcode 16 or newer for the project format. 
Needs the Xcode Command Line Tools (`xcode-select --install`) to compile the code.

```bash
./build.sh        # -> build/Switchyard.app
./package.sh      # -> dist/Switchyard.dmg and dist/Switchyard.zip
```

## License

[MIT](LICENSE). Do what you like with it.
