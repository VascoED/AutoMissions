# AutoMissions

[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](LICENSE)

**语言：** [English](README.md) | [Português (PT)](README.pt-PT.md) | [Português (BR)](README.pt-BR.md) | [中文](README.zh-CN.md) | [Русский](README.ru.md)

AutoMissions 可以自动推进 Discord 任务（Quest），支持 Vencord/BetterCord 插件、浏览器控制台脚本，以及可选的 `discord_desktop_core` 注入加载器。

> [!WARNING]
> 自动化操作可能违反 Discord 服务条款。本项目仅用于教育和实验用途。使用风险由您自行承担。

## 快速安装

### Windows

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

### Linux/macOS

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

安装器可以执行安装、更新和卸载，并选择 Vencord、BetterCord 或 CoreBypass 平台。

## 本地安装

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

BetterCord：

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
```

```bash
bash setup.sh BetterCord
```

## 使用方法

1. 完全退出 Discord。
2. 重新启动 Discord。
3. 打开 **设置 > Vencord > 插件**。
4. 启用 **AutoMissions**。
5. 打开插件面板并点击 **开始** 或 **打开仪表板**。

插件支持 `WATCH_VIDEO`、`WATCH_VIDEO_ON_MOBILE`、`PLAY_ON_DESKTOP`、`STREAM_ON_DESKTOP` 和 `PLAY_ACTIVITY`。桌面专属任务不能在浏览器中运行。

## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
```

```bash
bash setup.sh uninstall
```

完整说明：[安装指南](docs/INSTALL.md)、[故障排除](docs/TROUBLESHOOTING.md)、[支持的平台](platforms/README.md)。
