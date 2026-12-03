# NotchList

A priority list that lives in your MacBook's notch. Hover the notch, click, and your list drops down: one-liners, the links that go with them, and shortcuts into your Claude Code sessions.

Website: https://notchlist.pradyumnagarg.com/

## What it does

- **One click away.** Click the notch, or press ⌃⌥N from anywhere. Esc or a click outside closes it.
- **One-liners with links.** Type a line and paste a link with it. Links become chips: Jira keys, GitHub `repo#123`, Slack, Google Docs, Figma, or the hostname.
- **Claude Code sessions.** Pick a recent Claude desktop Code session from the sparkle menu; its chip jumps straight back into that session.
- **Ranked.** Rows are numbered by priority. Drag to reorder, tick to mark done.
- **Local.** The list is a JSON file in `~/Library/Application Support/NotchList/`. No account, no network calls.

## Install

1. Download [NotchList.dmg](https://github.com/PradyumnaGarg/NotchList/releases/latest/download/NotchList.dmg) and open it.
2. Drag NotchList onto the Applications folder and open it from there.
3. NotchList is not notarized, so the first time go to System Settings → Privacy & Security and click **Open Anyway**.

Works on macOS 14 or later, Apple silicon and Intel.

## Build

Requires the Xcode Command Line Tools (full Xcode is not needed).

```bash
git clone https://github.com/PradyumnaGarg/NotchList.git
cd NotchList
./build.sh
open dist/NotchList.app
```

The app is ad-hoc signed and has no Dock or menu bar icon. Quit it from the `…` menu in the panel footer, where "Launch at login" also lives.

`./Scripts/make-dmg.sh` builds a universal app and packages `dist/NotchList.dmg`. The version comes from `VERSION`.

## Release

Set the new number in `VERSION`, commit, then push a matching tag:

```bash
git tag v0.2.0 && git push origin main v0.2.0
```

The Release workflow builds the DMG on GitHub and publishes it. The website's download button always points at the latest release.

## Test

```bash
./test.sh
```

Plain `swift test` fails without Xcode because Swift Testing is not on the default search path; the script adds it.

## Notes

- On a Mac without a notch, NotchList shows a small black pill at the top centre of the main screen.
- The Claude session picker reads the Claude desktop app's local session files and uses its `claude://code/continue?session=…` link. Both are undocumented and may change with a Claude update.
- The hand cursor on hover uses a private WindowServer switch (`SetsCursorInBackground`).
- Toggle from a script: post the distributed notification `local.notchlist.toggle`.

NotchList is an independent project and is not affiliated with Apple or Anthropic.

## License

MIT
