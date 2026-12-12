[![GPL-3.0 License](https://img.shields.io/badge/License-GPL%203.0-blue.svg)](https://www.gnu.org/licenses/gpl-3.0.txt)

# auto-missions-vencord

Plugin Vencord que completa automaticamente as missões (Quests) do Discord com dashboard integrado.

![Dashboard (placeholder)](docs/dashboard-placeholder.png)

## ✨ Funcionalidades

- Conclui automaticamente os 5 tipos de Quest: `WATCH_VIDEO`, `WATCH_VIDEO_ON_MOBILE`, `PLAY_ON_DESKTOP`, `STREAM_ON_DESKTOP`, `PLAY_ACTIVITY`
- Fila: processa uma missão por vez e parte para a próxima ao terminar
- Dashboard em tempo real dentro do próprio Discord (missão atual, barra de progresso, histórico e logs)
- Contador persistente de missões concluídas + histórico das últimas 100
- Painel de configurações com Iniciar/Parar e botão "Abrir Dashboard"
- Funciona no Vencord, BetterCord e via injeção de JavaScript no console (mesma lógica Auto Missions do PyTao)

## 📦 Instalação

### Windows (automático)

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1
```

### Linux / macOS (automático)

```bash
bash setup.sh
```

### Manual

1. Clone este repositório.
2. Copie `autoMissions/` para `Vencord/src/userplugins/autoMissions/`.
3. Rode `pnpm build` na raiz do Vencord.
4. Reinicie o Discord com Vencord.

## 🎮 Uso

1. Vá em **Configurações → Vencord → Plugins** e ative **AutoMissions**.
2. O plugin inicia automaticamente 3 segundos após o carregamento.
3. Clique em **Abrir Dashboard** no painel do plugin para acompanhar.
4. Use **Iniciar** / **Parar** para controlar a automação.

## ⚠️ Avisos

- **Auto-missões podem violar os Termos de Serviço do Discord.** Use por sua conta e risco.
- `PLAY_ON_DESKTOP` e `STREAM_ON_DESKTOP` **requerem o aplicativo desktop** (`DiscordNative`); no navegador, a quest é pulada com aviso no log.
- `STREAM_ON_DESKTOP` precisa de **alguém na call** para que o heartbeat seja enviado.
- Sempre restaure os patches (o plugin já faz isso em `finally`).

## 🛠️ Desenvolvimento

```bash
# na raiz do Vencord
pnpm install
pnpm build
```

Estrutura:

```
autoMissions/
└── index.tsx     # plugin completo (store, tasks, UI, persistência)
docs/
├── INSTALL.md
└── TROUBLESHOOTING.md
```

## 📄 Licença

GPL-3.0 — veja [LICENSE](LICENSE).

## 🙏 Créditos

Feito por **PyTao** — https://github.com/SEU_USUARIO/auto-missions-vencord
