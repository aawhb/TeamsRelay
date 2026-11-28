# TeamsRelay

[![Quality](https://github.com/aawhb/TeamsRelay/actions/workflows/quality.yml/badge.svg)](https://github.com/aawhb/TeamsRelay/actions/workflows/quality.yml)
[![CodeQL](https://github.com/aawhb/TeamsRelay/actions/workflows/codeql.yml/badge.svg)](https://github.com/aawhb/TeamsRelay/actions/workflows/codeql.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Platform: Windows](https://img.shields.io/badge/Platform-Windows-0078D6.svg)](https://github.com/aawhb/TeamsRelay/releases)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/aawhb/TeamsRelay/badge)](https://scorecard.dev/viewer/?uri=github.com/aawhb/TeamsRelay)

**Get Microsoft Teams notifications on one or more mobile devices without installing Teams on them.**

```
Teams (on your PC)  →  TeamsRelay  →  KDE Connect  →  phone/tablet
```

## Why TeamsRelay?

Many companies require you to install a management profile (MDM) on any device that runs company apps like Teams. Once that profile is on your phone, IT can enforce policies, track the device, or even remotely wipe it. Your personal device effectively becomes a company phone.

TeamsRelay sidesteps all of that. It reads notification banners directly from the Teams desktop app on your Windows PC and forwards them to your mobile device through [KDE Connect](https://kdeconnect.kde.org/). No Teams app on the phone, no company profile, no MDM.

## How It Works

TeamsRelay runs in the background on your Windows PC. When a Teams notification banner appears, it uses [Windows UI Automation](https://learn.microsoft.com/en-us/windows/win32/winauto/entry-uiauto-win32) to read the text, deduplicates and normalizes it, then sends it as a ping through KDE Connect to your paired device(s). Android shows the full message text; iOS shows a generic ping alert (see [Known Limitations](#known-limitations)).

![TeamsRelay demo](TeamsRelay.gif)

## Prerequisites

- **Windows PC** running the Microsoft Teams desktop app
- **[KDE Connect](https://kdeconnect.kde.org/)** installed and paired on both PC and phone (same network)

GitHub Releases include two Windows ZIP variants:

- `TeamsRelay-win-x64-self-contained-<version>.zip` bundles the runtime and is the recommended download.
- `TeamsRelay-win-x64-<version>.zip` is smaller and requires the matching x64 .NET Desktop Runtime.
  The published [0.1.1 release](https://github.com/aawhb/TeamsRelay/releases/tag/0.1.1) uses .NET 9.
  Builds from this branch use the [.NET 10 Desktop Runtime](https://dotnet.microsoft.com/en-us/download/dotnet/10.0).

Extract either ZIP before running it. Each includes a default `config.json` beside `TeamsRelay.exe`.

## Quick Start

> Using a source checkout? Replace `TeamsRelay.exe` with `just` or `.\tr.cmd`. See [Development](#development).

```powershell
TeamsRelay.exe doctor          # 1. verify KDE Connect + device pairing
TeamsRelay.exe devices         # 2. list paired devices
TeamsRelay.exe start           # 3. start relaying in the background
```

Edit the `config.json` next to `TeamsRelay.exe` for your setup.

Every Teams notification banner now forwards to your paired device(s). If `deviceIds` is empty in your config, TeamsRelay prompts you to pick a device on first start.

```powershell
TeamsRelay.exe status          # is the relay running?
TeamsRelay.exe logs --follow   # watch notifications live
TeamsRelay.exe stop            # stop the relay
```

Use `run` instead of `start` for foreground mode (Ctrl+C to stop).

## Configuration

Release ZIPs include `config.json` beside `TeamsRelay.exe`; it is the default configuration location. Source checkouts use the tracked root `config.json`. Use `--config <path>` to select another file.

Unknown settings are rejected so misspellings and removed options fail early. To keep local source-checkout edits out of `git status`, run once after cloning:

```powershell
git update-index --skip-worktree config.json
```

<details>
<summary>Default config</summary>

```json
{
  "target": {
    "kdeCliPath": "kdeconnect-cli",
    "deviceIds": []
  },
  "delivery": {
    "mode": "full_text",
    "genericPingText": "New Teams activity",
    "maxMessageLength": 220,
    "filter": {
      "directMessages": true,
      "conversationMessages": true,
      "unknownTypes": true
    },
    "format": {
      "directMessageTemplate": "{sender} | {message}",
      "conversationMessageTemplate": "{sender}: {message} | {conversationTitle}"
    }
  },
  "runtime": {
    "logLevel": "info"
  }
}
```

</details>

| Setting | Default | Notes |
| ------- | ------- | ----- |
| `target.kdeCliPath` | `kdeconnect-cli` | Change only if the CLI isn't on your PATH. |
| `target.deviceIds` | `[]` | Empty = prompt at startup. Add device IDs from `devices` output to skip the prompt. |
| `delivery.mode` | `full_text` | `generic_ping` sends a fixed alert instead of message text (for privacy). |
| `delivery.genericPingText` | `New Teams activity` | Alert text used in `generic_ping` mode. |
| `delivery.maxMessageLength` | `220` | Messages longer than this are trimmed. Range: 20-2000. |
| `delivery.filter.directMessages` | `true` | Forward one-to-one chat notifications. |
| `delivery.filter.conversationMessages` | `true` | Forward group/channel notifications. |
| `delivery.filter.unknownTypes` | `true` | Forward app notifications (Viva Insights, Updates, etc.) and anything the parser can't classify. |
| `delivery.format.directMessageTemplate` | `{sender} \| {message}` | Variables: `{sender}`, `{message}`, `{conversationTitle}`, `{text}`. Set to `null` to send raw text. |
| `delivery.format.conversationMessageTemplate` | `{sender}: {message} \| {conversationTitle}` | Set to `null` to send raw text. |
| `runtime.logLevel` | `info` | `debug` for troubleshooting. |

If a type-specific template references a missing variable, TeamsRelay falls back to the raw cleaned text rather than rendering broken output.

## CLI Reference

| Command | Description |
| ------- | ----------- |
| `run` | Foreground relay (Ctrl+C to stop) |
| `start` | Background relay |
| `stop` | Stop relay and clean up processes |
| `status` | Check if relay is running |
| `devices` | List paired KDE Connect devices |
| `logs [--follow]` | View or tail the notification log |
| `doctor` | Health check |

<details>
<summary>Full syntax</summary>

```
teamsrelay run [--device-name <name>]... [--device-id <id>]... [--config <path>]
teamsrelay start [--device-name <name>]... [--device-id <id>]... [--config <path>]
teamsrelay stop [--timeout-seconds <n>] [--force]
teamsrelay status
teamsrelay devices [--config <path>]
teamsrelay logs [--follow]
teamsrelay doctor [--config <path>]
```

</details>

## Known Limitations

| Limitation | Details |
| ---------- | ------- |
| **iOS: generic ping only** | KDE Connect iOS shows "Ping received" instead of message text. This is a [KDE Connect iOS limitation](https://apps.apple.com/app/kde-connect/id1580245991). Android shows full content. |
| **Windows only** | Uses Windows UI Automation APIs. No macOS/Linux support. |
| **Desktop app only** | Teams in a browser won't trigger captures. |

## Troubleshooting

**No devices found** — Open KDE Connect on both PC and phone. Ensure same Wi-Fi and paired. Try `kdeconnect-cli -l` to verify the CLI works.

**Notifications not appearing on phone** — Check Teams *Settings > Notifications* shows desktop banners (not just badges). Verify KDE Connect has notification permissions on the phone.

**"kdeconnect-cli" not recognized** — Find your KDE Connect install directory and either add it to PATH or set `target.kdeCliPath` in config.

**Relay stops on its own** — Check `logs`. Common causes: Teams closed, KDE Connect disconnected, PC went to sleep.

**Repeated text in forwarded notifications** — TeamsRelay normalizes duplicated segments. If you still see odd text, set `runtime.logLevel` to `debug`, reproduce, and check the raw payload in the logs.

## Runtime Files

Working files under `runtime\` are managed automatically.

| File | Purpose |
| ---- | ------- |
| `runtime\logs\relay-*.log` | Notification log (JSON lines) |
| `runtime\state\relay.pid` | Running relay PID |
| `runtime\state\relay.meta.json` | Session metadata |
| `runtime\state\relay.stop` | Graceful shutdown signal |

## Development

### Requirements

- [.NET 10 SDK](https://dotnet.microsoft.com/en-us/download/dotnet/10.0) at the version in [`global.json`](global.json) or a later stable .NET 10 version
- Optional: [`just`](https://github.com/casey/just) command runner (or use `.\tr.cmd`)

### Build, test, run

```powershell
just build                  # or: dotnet build TeamsRelay.sln
just test                   # or: dotnet test
just start                  # start relay from source
just stop                   # stop it
just doctor                 # health check
just devices                # list devices
just logs                   # view logs
```

### Publishing

```powershell
just publish-self-contained   # recommended: artifacts\publish-self-contained\TeamsRelay.exe
just publish                  # framework-dependent: artifacts\publish\TeamsRelay.exe
```

To build and verify both Windows ZIPs locally, run `pwsh -File .\scripts\package-release.ps1`
with PowerShell 7.3 or later. The script writes the archives to `artifacts\`.

### Project structure

```
src/
  TeamsRelay.App/                          CLI, commands, device selection
  TeamsRelay.Core/                         Config, contracts, pipeline, logging, runtime paths
  TeamsRelay.Lifecycle/                    Relay loop, background lifecycle, state tracking
  TeamsRelay.Source.TeamsUiAutomation/      Teams notification capture via UI Automation
  TeamsRelay.Target.KdeConnect/            KDE Connect discovery and delivery
tests/
  TeamsRelay.Tests/                        Unit tests (xUnit)
```

## Contributing

- **Bug?** [Open an issue](../../issues) with repro steps.
- **Feature idea?** Open an issue first to discuss.
- **Code?** Fork, change, run `just ci`, then open a PR.

## License

[GPL-3.0-only](LICENSE)
