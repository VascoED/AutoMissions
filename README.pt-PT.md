# AutoMissions

[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](LICENSE)

**Idiomas:** [English](README.md) | [Português (PT)](README.pt-PT.md) | [Português (BR)](README.pt-BR.md) | [中文](README.zh-CN.md) | [Русский](README.ru.md)

O AutoMissions automatiza o progresso das missões (Quests) do Discord através de um plugin para Vencord/BetterCord, um script para a consola do navegador e um carregador opcional para o `discord_desktop_core`.

> [!WARNING]
> Esta automação pode infringir os Termos de Serviço do Discord. O projeto destina-se apenas a fins educacionais e experimentais. Utilize por sua conta e risco.

## Instalação rápida

### Windows

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

### Linux/macOS

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

O instalador permite Instalar, Atualizar e Desinstalar e suporta Vencord, BetterCord e CoreBypass.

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

## Utilização

1. Feche completamente o Discord.
2. Volte a iniciar o Discord.
3. Abra **Definições > Vencord > Plugins**.
4. Active o **AutoMissions**.
5. Abra o painel do plugin e selecione **Iniciar** ou **Abrir Dashboard**.

O plugin suporta `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP` e `PLAY_ACTIVITY`. As tarefas exclusivamente para desktop não funcionam no navegador.

## Desinstalação

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
```

```bash
bash setup.sh uninstall
```

Consulte o [guia completo de instalação](docs/INSTALL.md), a [resolução de problemas](docs/TROUBLESHOOTING.md) e as [plataformas suportadas](platforms/README.md).
