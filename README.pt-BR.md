# AutoMissions

[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](LICENSE)

**Idiomas:** [English](README.md) | [Português (PT)](README.pt-PT.md) | [Português (BR)](README.pt-BR.md) | [中文](README.zh-CN.md) | [Русский](README.ru.md)

O AutoMissions automatiza o progresso das missões (Quests) do Discord com integração para Vencord/BetterCord, console do navegador e bypass opcional do `discord_desktop_core`.

> [!WARNING]
> O uso de automação pode violar os Termos de Serviço do Discord. O projeto é apenas para fins educacionais e experimentais. Use por sua conta e risco.

## Instalação rápida

### Windows

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

### Linux/macOS

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

O instalador oferece Instalar, Atualizar e Desinstalar, além de Vencord, BetterCord e CoreBypass.

## Instalação local

```powershell
# Windows
git clone https://github.com/VascoED/AutoMissions.git
cd AutoMissions
powershell -ExecutionPolicy Bypass -File setup.ps1
```

```bash
# Linux/macOS
git clone https://github.com/VascoED/AutoMissions.git
cd AutoMissions
bash setup.sh
```

BetterCord:

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
```

```bash
bash setup.sh BetterCord
```

## Como usar

1. Feche completamente o Discord.
2. Abra o Discord novamente.
3. Vá em **Configurações > Vencord > Plugins**.
4. Ative **AutoMissions**.
5. Abra o painel do plugin e clique em **Iniciar** ou **Abrir Dashboard**.

O plugin suporta `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP` e `PLAY_ACTIVITY`. Missões de desktop não avançam no navegador.

## Desinstalar

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
```

```bash
bash setup.sh uninstall
```

Consulte o [guia completo de instalação](docs/INSTALL.md), a [solução de problemas](docs/TROUBLESHOOTING.md) e as [plataformas suportadas](platforms/README.md).
