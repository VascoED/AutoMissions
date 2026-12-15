[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](https://www.gnu.org/licenses/gpl-3.0.txt)

# Auto Missions — Vencord / BetterCord / Console

Plugin que completa automaticamente as missões (Quests) do Discord, com dashboard integrado.
Feito por **PyTao** — https://github.com/VascoED/AutoMissions

![Dashboard (placeholder)](docs/dashboard-placeholder.png)

## ✨ Funcionalidades

- Conclui automaticamente os 5 tipos de Quest: `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP`, `PLAY_ACTIVITY`
- Fila: processa uma missão por vez e chama `doJob()` de novo ao terminar
- Dashboard em tempo real dentro do próprio Discord (missão atual, barra de progresso, histórico e logs)
- Contador persistente de missões concluídas + histórico das últimas 100
- Painel de configurações com Iniciar/Parar e botão "Abrir Dashboard"
- Mesma lógica da source injetada no console (`source/base.js`), adaptada às APIs do Vencord

## 🧩 Plataformas

| Plataforma | Como usar |
| --- | --- |
| **Vencord** | `powershell -ExecutionPolicy Bypass -File setup.ps1` ou `bash setup.sh` |
| **BetterCord** | `powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord` ou `bash setup.sh BetterCord` |
| **Bypass no `discord_desktop_core`** | `setup.ps1 -Plataforma CoreBypass` / `bash setup.sh CoreBypass` | Injeta `source/base.js` via `anon.js` no core do Discord. Créditos: [Siniatro](https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md) |
| **Console (sem mod)** | Cole `source/base.js` no console do Discord (`Ctrl+Shift+I`) |

Detalhes em [platforms/README.md](platforms/README.md).

## 📦 Instalação

### ⚡ Um comando (online, com menu)

Baixa tudo e pergunta **Instalar / Atualizar / Desinstalar** e depois a plataforma
(**Vencord / BetterCord / Bypass no core do Discord**):

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

### Windows

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1
```

### Linux / macOS

```bash
bash setup.sh
```

### Desinstalar

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
```

```bash
bash setup.sh uninstall
```

O script verifica espaço em disco, emite avisos (ToS, versão do pnpm, plugin já instalado) e oferece desinstalação com recompilação do mod.

### Manual

1. Clone https://github.com/VascoED/AutoMissions.git
2. Copie `autoMissions/` para `Vencord/src/userplugins/autoMissions/`
3. Rode `pnpm build` na raiz do Vencord
4. Reinicie o Discord com Vencord

## 🎮 Uso

1. Vá em **Configurações → Vencord → Plugins** e confirme que **AutoMissions** está habilitado (o instalador faz isso automaticamente).
2. O plugin inicia automaticamente 3 segundos após o carregamento.
3. Clique em **Abrir Dashboard** no painel do plugin para acompanhar.
4. Use **Iniciar** / **Parar** para controlar a automação.

## ⚠️ Avisos

- **Auto-missões podem violar os Termos de Serviço do Discord.** Use por sua conta e risco.
- `PLAY_ON_DESKTOP` e `STREAM_ON_DESKTOP` **requerem o app desktop** (`DiscordNative`); no navegador, a quest é pulada com aviso no log.
- `STREAM_ON_DESKTOP` precisa de **alguém na call** para que o heartbeat seja enviado.
- Sempre restaure os patches (o plugin já faz isso em `finally`).
- Dentro do Vencord/BetterCord **não** use `webpackChunkdiscord_app` — use apenas `findStoreLazy`/`findByPropsLazy`.

## 🛠️ Desenvolvimento

```bash
# na raiz do Vencord
pnpm install
pnpm build
```

## 📄 Licença

GPL-3.0 — veja [LICENSE](LICENSE).

## 🙏 Créditos

Feito por **PyTao** — https://github.com/VascoED/AutoMissions

Contribuição para instalação Linux por **Xenoura** — https://github.com/xenoura
