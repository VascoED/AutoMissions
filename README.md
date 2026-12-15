# AutoMissions

[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-informational.svg)](#installation)
[![Discord](https://img.shields.io/badge/Discord-Desktop%20%7C%20Web-5865F2.svg)](#supported-quest-types)

**Languages:** [English](README.md) | [Português (PT)](README.pt-PT.md) | [Português (BR)](README.pt-BR.md) | [中文](README.zh-CN.md) | [Русский](README.ru.md)

AutoMissions is an open-source tool for automatically progressing Discord Quests. It includes a plugin for Vencord/BetterCord, a browser-console script, and an optional `discord_desktop_core` bypass loader.

> [!WARNING]
> Using automation against Discord Quests may violate Discord's Terms of Service. This project is for educational and experimental use only. You are solely responsible for how you use it. Use it at your own risk and stop immediately if your account receives a warning or restriction.

## Features

- Automatically processes available Discord Quests.
- Supports the five known quest task types: `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP`, and `PLAY_ACTIVITY`.
- Processes one quest at a time and retries an empty queue every 30 seconds.
- Adds an integrated Discord dashboard with:
  - Current quest and task
  - Progress and target values
  - Start/stop controls
  - Last 100 completed quests
  - Live timestamped logs
- Persists the completed-quest count and history with `DataStore`.
- Automatically restores patches after each job and on stop.
- Detects the real Vencord bundle location used by Discord and enables the plugin after installation.
- Supports Windows, Linux, and macOS installation scripts.

## Supported platforms

| Platform | Method | Recommended for |
| --- | --- | --- |
| **Vencord** | Native `autoMissions` user plugin | Desktop Discord users who want dashboard and settings integration |
| **BetterCord** | Native user plugin using the Vencord-compatible structure | BetterCord installations |
| **Browser console** | Paste `source/base.js` into the Discord console | Temporary testing without modifying a Discord mod |
| **Core bypass** | Install `index.js`, `anon.js`, and `base.js` into `discord_desktop_core` | Advanced/injected setups only |

See [Platforms](platforms/README.md) and [Core bypass details](core-bypass/README.md).

## Supported quest types

| Type | Behavior | Requirement |
| --- | --- | --- |
| `WATCH_VIDEO` | Advances by launching an in-app video heartbeat | Discord client |
| `WATCH_VIDEO_ON_MOBILE` | Runs the mobile quest logic through the Discord API | Mobile-related quest configuration |
| `PLAY_ON_DESKTOP` | Reports game activity using Discord's desktop runtime | Discord desktop app |
| `STREAM_ON_DESKTOP` | Sends stream activity heartbeats | Discord desktop app and another participant in voice |
| `PLAY_ACTIVITY` | Sends activity progress heartbeats | Compatible activity application |

Browser and web-client versions cannot provide all desktop-only APIs. If a desktop-only quest is found outside the Discord desktop app, AutoMissions skips it and writes a warning to the console/logs.

## Installation

### Requirements

- Git
- Node.js 18 or newer
- pnpm (the scripts try to enable it through Corepack)
- Vencord or BetterCord
- Discord desktop app recommended

### Fastest: online installer

The online installer downloads the latest project, shows an action menu, and then asks for the target platform.

**Windows (PowerShell):**

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

**Linux/macOS:**

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

Menu actions:

1. Install
2. Update
3. Uninstall
4. Exit

Platforms:

1. Vencord
2. BetterCord
3. `discord_desktop_core` bypass

If Node.js is missing or older than version 18, the installer offers to install it using the package manager available on the system.

### Install from this repository

**Windows:**

```powershell
git clone https://github.com/VascoED/AutoMissions.git
cd AutoMissions
powershell -ExecutionPolicy Bypass -File setup.ps1
```

**Linux/macOS:**

```bash
git clone https://github.com/VascoED/AutoMissions.git
cd AutoMissions
bash setup.sh
```

Choose another platform explicitly:

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma CoreBypass
```

```bash
# Linux/macOS
bash setup.sh BetterCord
bash setup.sh CoreBypass
```

Custom source directories:

```powershell
$env:VENCORD_DIR = "C:\path\to\Vencord"
powershell -ExecutionPolicy Bypass -File setup.ps1

$env:BETTERCORD_DIR = "C:\path\to\BetterCord"
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
```

```bash
VENCORD_DIR=/path/to/Vencord bash setup.sh
BETTERCORD_DIR=/path/to/BetterCord bash setup.sh BetterCord
```

### What the installer does

1. Checks Git, Node.js, disk space, pnpm, and Corepack.
2. Clones Vencord or BetterCord when the configured source directory does not exist.
3. Runs `pnpm install` in the mod repository.
4. Copies `autoMissions/` to `src/userplugins/autoMissions/`.
5. Runs `pnpm build`.
6. Finds the Discord installation, synchronizes the generated bundle, and enables `AutoMissions` in the Vencord settings file.
7. Prints the Discord restart instructions.

The script requires at least 1 GB of free disk space and recommends at least 2 GB. It warns about pnpm version differences, existing plugin files, and Discord Terms of Service.

### Manual installation

1. Clone this repository:

   ```bash
   git clone https://github.com/VascoED/AutoMissions.git
   cd AutoMissions
   ```

2. Copy the plugin to Vencord or a compatible mod:

   ```bash
   cp -R autoMissions /path/to/Vencord/src/userplugins/autoMissions
   ```

3. Build the mod:

   ```bash
   cd /path/to/Vencord
   pnpm install
   pnpm build
   ```

4. Fully close Discord, start it again, and verify that the plugin is enabled.

### Browser-console mode

1. Open Discord in your browser or desktop app.
2. Press `Ctrl+Shift+I` to open Developer Tools.
3. Open the **Console** tab.
4. Copy the contents of [source/base.js](source/base.js).
5. Paste the code and press Enter.

Console mode uses `webpackChunkdiscord_app` and is intentionally not a Vencord user plugin. Do not copy this implementation into `src/userplugins`; Vencord plugins must use APIs from `@webpack`, `@webpack/common`, and the Vencord utilities.

## Usage

1. Fully exit Discord, including background processes.
2. Start Discord again.
3. Open **Settings > Vencord > Plugins**.
4. Find **AutoMissions** and enable it.
5. Open the plugin settings panel.
6. Click **Start** or **Open Dashboard**.

The plugin starts automatically three seconds after load. Open the dashboard during the run to see the current quest, progress, history, and timestamped logs. Use **Stop** to stop the cooperative heartbeat loop.

In the Developer Tools console, filter output with `[AutoMissions]`.

## Uninstallation

**Windows:**

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord -Uninstall
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma CoreBypass -Uninstall
```

**Linux/macOS:**

```bash
bash setup.sh uninstall
bash setup.sh BetterCord uninstall
bash setup.sh CoreBypass uninstall
```

Uninstallation removes the plugin or core-bypass files and rebuilds the mod when applicable. Fully close and reopen Discord afterward.

## Updating

```bash
git pull
bash setup.sh
```

For Windows:

```powershell
git pull
powershell -ExecutionPolicy Bypass -File setup.ps1
```

You can also use the [online installer](#fastest-online-installer), select **Update**, and choose the platform again.

## Troubleshooting

| Problem | Quick solution |
| --- | --- |
| Plugin is missing from the Discord plugin list | Verify `Vencord/src/userplugins/autoMissions/index.tsx`, run `pnpm install && pnpm build`, then restart every Discord process |
| Plugin builds but the Discord bundle is old | Run the setup script again; it detects the active `app.asar` and syncs the generated `dist` files |
| Plugin is present but disabled | Enable `AutoMissions` in **Settings > Vencord > Plugins**; the installer also adds `enabled: true` to `settings.json` |
| No quests appear | Wait for Discord to populate the quest store; the queue retries every 30 seconds |
| Desktop quest makes no progress | Use the Discord desktop app rather than a browser |
| Stream quest makes no progress | Join a voice call that contains at least one other participant |
| React/import build error | Update Vencord and use React hooks from `@webpack/common`; do not import directly from `react` |
| `settings.json` is not updated | Close Discord before running installation/uninstallation scripts |
| Node or pnpm is too old | Install Node.js 18+ and run `corepack enable` |

Full guide: [Troubleshooting](docs/TROUBLESHOOTING.md) and [Installation](docs/INSTALL.md).

## Project structure

```text
autoMissions/             Vencord/BetterCord plugin
source/base.js            Console webpack source
core-bypass/              discord_desktop_core loader files
setup.ps1 / setup.sh      Local install, update, and uninstall scripts
install.ps1 / install.sh  Online menu installers
docs/                     Installation and troubleshooting guides
platforms/                Platform-specific documentation
Vencord/                  Local Vencord source checkout
```

## Development

From a Vencord source checkout:

```bash
pnpm install
pnpm build
```

After editing `autoMissions/index.tsx`, rebuild Vencord and fully restart Discord. Keep Vencord imports and APIs isolated to the plugin implementation; only the console script should use direct webpack chunk access.

Useful validation:

```bash
pnpm build
grep -R "SEU_USUARIO" -n --exclude-dir=.git --exclude-dir=Vencord .
```

## Security and responsible use

- Never share Discord tokens or session cookies.
- Never commit credentials, settings files, or account data.
- Review third-party Discord modifications before using them.
- Discord updates can change internal stores and endpoints at any time.
- Core-bypass modifications can break Discord or require reinstallation after updates.
- This project does not guarantee that an account or installation will remain compliant or safe.

## Contributing

Bug reports and contributions are welcome. Before submitting changes:

1. Describe the problem and expected behavior.
2. Include OS, Node.js, pnpm, Discord, Vencord, and plugin versions.
3. Include the relevant `[AutoMissions]` console logs.
4. Do not include access tokens or private data.

Open an issue: https://github.com/VascoED/AutoMissions/issues

## License

Licensed under GPL-3.0. See [LICENSE](LICENSE).

## Credits

- **PyTao** — [VascoED/AutoMissions](https://github.com/VascoED/AutoMissions)
- **Xenoura** — Linux installation contribution
- **Siniatro** — original `discord_index_core_bypass` discovery
