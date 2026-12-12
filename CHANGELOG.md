# Changelog

Todas as mudanças notáveis neste projeto serão documentadas neste arquivo.
O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

## [1.0.0] - 2025-XX-XX

### Added

- Dashboard modal integrado ao Discord com status, missão atual, barra de progresso, histórico e logs
- Contador persistente de missões concluídas via `DataStore`
- Histórico das últimas 100 missões concluídas (10 exibidos no dashboard)
- Logs com timestamp `[HH:MM:SS]` e prefixo `[AutoMissions]`
- Suporte aos 5 tipos de quest: `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP`, `PLAY_ACTIVITY`
- Painel de configurações (`settingsAboutComponent`) com Iniciar/Parar e Abrir Dashboard
- Scripts de instalação automática para Windows (`setup.ps1`) e Linux/macOS (`setup.sh`)
- Documentação de instalação e solução de problemas em `docs/`
