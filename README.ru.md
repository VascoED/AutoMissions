# AutoMissions

[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](LICENSE)

**Языки:** [English](README.md) | [Português (PT)](README.pt-PT.md) | [Português (BR)](README.pt-BR.md) | [中文](README.zh-CN.md) | [Русский](README.ru.md)

AutoMissions автоматически выполняет задания (Quests) Discord с поддержкой плагина Vencord/BetterCord, скрипта для консоли браузера и необязательного загрузчика для `discord_desktop_core`.

> [!WARNING]
> Автоматизация может нарушать Условия использования Discord. Проект предназначен только для обучения и экспериментов. Используйте на свой риск.

## Быстрая установка

### Windows

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

### Linux/macOS

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

Установщик предлагает установку, обновление и удаление, а также платформы Vencord, BetterCord и CoreBypass.

## Локальная установка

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

## Использование

1. Полностью закройте Discord.
2. Снова запустите Discord.
3. Откройте **Настройки > Vencord > Плагины**.
4. Включите **AutoMissions**.
5. Откройте панель плагина и нажмите **Запустить** или **Открыть панель**.

Плагин поддерживает `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP` и `PLAY_ACTIVITY`. Задания для настольного клиента не выполняются в браузере.

## Удаление

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
```

```bash
bash setup.sh uninstall
```

Полная документация: [руководство по установке](docs/INSTALL.md), [решение проблем](docs/TROUBLESHOOTING.md), [поддерживаемые платформы](platforms/README.md).
