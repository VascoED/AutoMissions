# Bypass do `discord_desktop_core` — Auto Missions

Este metodo substitui o `index.js` do modulo `discord_desktop_core` do Discord
por um loader que carrega `anon.js` sem crashar o Discord.

**Creditos pela descoberta:** [Siniatro/discord_index_core_bypass — Bypass.md](https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md)

## Como funciona

O `index.js` original faz apenas:

```js
module.exports = require('./core.asar');
```

O nosso `index.js` exporta o core original **antes** de qualquer patch (por isso
o Discord arranca sem `core.startup is not a function`) e, num `setImmediate`,
carrega `anon.js`. O `anon.js` injeta o `base.js` no renderer do Discord, onde o
webpack roda.

## Instalacao automatica

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma CoreBypass
```

```bash
bash setup.sh CoreBypass
```

O script:

1. Encontra a pasta `discord_desktop_core` do canal escolhido (Stable/PTB/Canary).
2. Copia `index.js` (o loader de 3 linhas) para dentro dela.
3. Copia `anon.js` e `source/base.js` para `%APPDATA%\anon` (Windows) ou `~/anon` (Linux/macOS).
4. Reinicie o Discord.

## Paths

A pasta muda de nome a cada update (`app-1.0.1222`, `app-1.0.1223`, ...).
O loader usa `core.asar` relativo e o `anon.js` fica fora do `app-*`, entao um
update do Discord so exige reescrever o `index.js` (o instalador ja faz isso).

### Windows

```
%LOCALAPPDATA%\Discord\app-1.0.xxxx\modules\discord_desktop_core-1\discord_desktop_core
%LOCALAPPDATA%\DiscordPTB\app-1.0.xxxx\modules\discord_desktop_core-1\discord_desktop_core
%LOCALAPPDATA%\DiscordCanary\app-1.0.xxxx\modules\discord_desktop_core-1\discord_desktop_core
```

### Linux — Flatpak

```
~/.var/app/com.discordapp.Discord/config/discord/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
~/.var/app/com.discordapp.DiscordPTB/config/discordptb/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
~/.var/app/com.discordapp.DiscordCanary/config/discordcanary/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
```

### Linux — Snap

```
~/snap/discord/current/.config/discord/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
~/snap/discordptb/current/.config/discordptb/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
~/snap/discordcanary/current/.config/discordcanary/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
```

### macOS

```
~/Library/Application Support/discord/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
~/Library/Application Support/discordptb/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
~/Library/Application Support/discordcanary/app-1.0.xxxx/modules/discord_desktop_core-1/discord_desktop_core
```

## Desinstalar

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma CoreBypass -Uninstall
```

Restaura o `index.js` original (`module.exports = require('./core.asar');`) e
remove `%APPDATA%\anon` / `~/anon`.
