# Multiplex

A spatial SSH terminal for remote **tmux** — visionOS first, with iPadOS and iPhone alongside. Its deck is a fleet-wide monitor wall: hosts probe concurrently, sessions appear as live `capture-pane` tiles, and each attach opens in its own window. [herdr](https://herdr.dev) and [Rex](https://superlogical.com/rex) are also available per host.

[App Store](https://apps.apple.com/us/app/multiplex-ssh-tmux-terminal/id6790074057)
· [multiplexterm.dev](https://multiplexterm.dev) ·
[Design rationale](DESIGN.md) · [Contributing](CONTRIBUTING.md) · [Contributor guide](AGENTS.md)

![The deck: a live monitor wall of tmux and herdr sessions](docs/visionos-deck.png)

## What it does

- **Fleet-wide deck:** live tmux, herdr, and Rex sessions across every host, with password, OpenSSH-key, or `mpx bind` setup and iCloud Keychain sync.
- **Real terminal windows:** spatial scenes on visionOS, Stage Manager on iPad, and an adaptive iPhone shell. Tabs can move or merge without reconnecting; Rex tabs draw each window's panes natively in its split layout.
- **Agent awareness:** detects Claude Code, Codex, Pi, Grok Build, Antigravity CLI, and Hermes; surfaces questions, permissions, and completed turns on the wall and through notifications.
- **Purpose-built input:** keyboard-focus arbitration, key rail with hold-CTRL Key Commands (saved chords and text macros) and a drag-to-arrange key order, IME, dictation, remote scrolling, tmux Copy Mode, and text selection.
- **More than a shell:** confirmed web links and remote paths open in a floating side panel beside the live terminal on iPad and Vision Pro (or move into a tab), alongside SFTP uploads, optional clean-room mosh, widgets, Shortcuts, deep links, and custom themes. An opt-in, experimental Agent browser (needs `mpx` 0.2+) lets coding agents on a host open and drive web pages in docked viewport tabs beside the terminal.

Some features require Multiplex Pro; see [`docs/store-metadata.md`](docs/store-metadata.md). This repository contains the complete app.

## Demo

| Vision Pro | iPad |
| :-: | :-: |
| <video src="https://github.com/user-attachments/assets/90e6e0f2-cdab-4e8f-993a-e6fc5359d7c6" alt="Multiplex AVP demo" width="200" /> | <video src="https://github.com/user-attachments/assets/b6cd31c8-17d8-4fd2-b742-ffcaa30451b4" alt="Multiplex iPad demo" width="200" /> | 

> Vision Pro: Run Claude Code in herdr, open the File Viewer and inline browser (using [serve-sim](https://github.com/EvanBacon/serve-sim)), then send a "create PR" message by pressing an Agent Bar key.

> iPad: Run Claude Code in tmux, use tmux shortcuts to split and resize panes, see diff in the File Viewer, then send a "commit in current branch" message by pressing an Agent Bar key.

## Screenshots

<table>
  <tr>
    <th width="25%" align="center">Bind</th>
    <th width="25%" align="center">Deck</th>
    <th width="25%" align="center">Terminal</th>
    <th width="25%" align="center">Shortcuts</th>
  </tr>
  <tr>
    <td width="25%" align="center"><img width="100%" alt="Bind Host screen" src="https://github.com/user-attachments/assets/060cf789-8060-4ee4-82c6-87129c7992d5" /></td>
    <td width="25%" align="center"><img width="100%" alt="Deck screen" src="https://github.com/user-attachments/assets/86bb4789-24b6-434c-8295-bc5def0e9959" /></td>
    <td width="25%" align="center"><img width="100%" alt="Terminal screen" src="https://github.com/user-attachments/assets/f1c4c2ed-3479-482f-a579-76dd2876feba" /></td>
    <td width="25%" align="center"><img width="100%" alt="Shortcut editor" src="https://github.com/user-attachments/assets/fbdd4920-ad86-4734-b79f-146311c9f763" /></td>
  </tr>
</table>

> Bind a host with [mpx-cli](https://multiplexterm.dev/mpx/) or manually. Host settings sync to all your devices through iCloud Keychain.

> Deck: See every tmux and herdr session.

> Terminal: Use the Agent Bar with supported CLI agents. Long-press CTRL to access commands. Tap the chat button to open the composer.

> Shortcuts: Set up Multiplex shortcuts to quickly open a session or agent from a widget or the Action Button.

## Building

Requires Xcode 27.1 or later (the iPhone Duo simulator and the reserved-region SDK the shell builds against) with the visionOS SDK, and [XcodeGen](https://github.com/yonaskolb/XcodeGen). Install the command-line prerequisites with [Homebrew](https://brew.sh/):

```sh
brew install xcodegen swiftlint
```

The Xcode project is generated, so edit `project.yml`, not the `.xcodeproj`. Regenerate it after project configuration changes:

```sh
xcodegen generate
xcodebuild -project Multiplex.xcodeproj -scheme Multiplex \
  -destination 'platform=visionOS Simulator,name=Apple Vision Pro' \
  -derivedDataPath DerivedData build
```

Use the `MultiplexTests` scheme for unit tests and `./Tools/build.sh lint` for linting. Keep `-derivedDataPath DerivedData`, and do not build visionOS and iOS against it concurrently. Minimum visionOS 1.0 / iOS 17. See [`AGENTS.md`](AGENTS.md) for the contributor workflow and architecture.

## End-to-end without a remote server

The local harness runs a user-mode sshd on `127.0.0.1:2222` without touching `~/.ssh`:

```sh
./Tools/dev-sshd/harness.sh start   # keys + sshd + writes state/seed.json
./Tools/dev-sshd/harness.sh demo    # tmux sessions: main, scratch, deploy, agent
./Tools/dev-sshd/harness.sh herdr   # herdr sessions with deterministic states
./Tools/dev-sshd/harness.sh stop
```

Point `MULTIPLEX_SEED_HOST` at `Tools/dev-sshd/state/seed.json` to seed a DEBUG build. See [`docs/agents/e2e-headless.md`](docs/agents/e2e-headless.md) for the full headless workflow.

## mpx CLI

[`mpx`](https://github.com/multiplex-term/mpx-cli) is the companion CLI for binding a machine. Run `mpx bind` on the remote host and it appears on the deck with the app's SSH key enrolled and the host key fingerprints pinned from the first connection — nothing typed. The offer reaches the app by QR, local-network announcement with a PIN, or `--copy` to the clipboard; the default handshake never moves a private key.

Since 0.2, `mpx` also carries the experimental Agent browser: `mpx browser` lets coding agents on the host open and drive web pages beside your terminal, and `mpx skill install` installs the `multiplex` skill that teaches them the commands.

Install and usage: [multiplex-term/mpx-cli](https://github.com/multiplex-term/mpx-cli).

## Third-party code

| Library | Version | Role |
| --- | --- | --- |
| [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) | 1.99.5, vendored | Terminal emulator |
| [Citadel](https://github.com/orlandos-nl/Citadel) | 0.12.0, exact | SSH, exec, SFTP, and key parsing |
| [swift-nio-ssh](https://github.com/apple/swift-nio-ssh) | 0.3.5, vendored | SSH transport dependency |
| [RNNoise](https://github.com/xiph/rnnoise) | 0.2 (rev 70f1d25), vendored | Dictation noise suppression |

Citadel 0.12.0 is pinned because 0.12.1 changed its `swift-nio-ssh` source to an unaudited fork. RNNoise is vendored as its C library only; the app downloads its model from xiph.org on request (Settings → Voice input) and verifies it by SHA-256 — see `Vendor/rnnoise/README.md`. The mosh client is a clean-room implementation. The complete audited inventory and license texts live in `Multiplex/Models/LicenseCatalog.swift`.

## Credits

- Built largely with GPT 5.6 Sol and Claude Fable / Opus.
- Design guidance: [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill) and [emilkowalski/skills](https://github.com/emilkowalski/skills).
- [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) and [Citadel](https://github.com/orlandos-nl/Citadel): the terminal emulator and SSH stack this app stands on (see [Third-party code](#third-party-code)).

## License

Apache License 2.0 — see [LICENSE](LICENSE) and [NOTICE](NOTICE).
