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
- Scripts de instalação automática para Windows (`setup.ps1`) e Linux/macOS (`setup.sh`), com opção `-Plataforma` para Vencord/BetterCord
- Documentação de instalação e solução de problemas em `docs/`
- Separação explícita das três plataformas: Vencord, BetterCord e injeção via console (`source/base.js`)

### Added

- Avatar do autor (PyTao) e link do GitHub no painel de configurações e no dashboard
- Instalador online com menu (`install.ps1` / `install.sh`): Instalar, Atualizar ou Desinstalar e escolha da plataforma
- Instalador online pergunta se deseja instalar o Node.js caso ele esteja ausente ou abaixo da v18 (winget/choco/MSI no Windows; apt/dnf/brew no Linux/macOS)
- Plataforma `CoreBypass`: injeção via `discord_desktop_core` com `index.js`, `anon.js` e `base.js` persistentes (créditos: Siniatro)
- Verificação de espaço livre em disco nos scripts (aborta abaixo de 1 GB, avisa abaixo de 2 GB)
- Avisos reforçados: ToS do Discord, versão do pnpm divergente, plugin já instalado e diagnóstico via console
- Opção de desinstalação: `-Uninstall` (Windows) / `uninstall` (Linux/macOS), remove o plugin e recompila o mod
- Diagnóstico no `start()` mostrando no console quais stores do Discord foram resolvidos
- Fallback do `QuestsStore` via `getQuest` (igual à source original) caso o `displayName` mude

### Fixed

- Causa raiz de "plugin não aparece no Discord" corrigida: o script agora detecta o caminho real do Vencord lendo o `app.asar` do Discord (ex.: `%APPDATA%\Vencord\dist`) e copia o bundle compilado para lá
- Plugin novo vinha desabilitado: o script agora força `plugins.AutoMissions.enabled = true` no `settings.json` do Vencord
- `findStoreLazy("QuestsStore")` falha nesta versão do Discord (`Reflect.get called on non-object`): fallbacks isolados por store via `getQuest` / `getQuests`, com diagnóstico no console
- `QuestsStore` é populado após o startup: a fila agora tenta novamente a cada 30 s em vez de parar para sempre
- Aviso para reiniciar **todos** os processos do Discord após instalar/desinstalar

- `setup.ps1`: corrigido erro de parsing causado por emojis em UTF-8 sem BOM no Windows PowerShell 5.1
- `setup.ps1`/`setup.sh`: correção da leitura da versão do Node.js no Windows
- Build do Vencord: imports de React/hooks migrados de `react` para `@webpack/common` (ban-imports)
- Build do Vencord: `Forms` substituído por componentes locais (não é mais exportado)
- Variante de botão `danger` trocada por `dangerPrimary` (variant válido no Vencord atual)
