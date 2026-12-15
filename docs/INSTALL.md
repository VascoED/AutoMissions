# Guia de instalação — Auto Missions (PyTao)

Repositório: https://github.com/VascoED/AutoMissions

## Pré-requisitos

- [Git](https://git-scm.com/downloads)
- [Node.js](https://nodejs.org/) **18 ou superior**
- [pnpm](https://pnpm.io/installation) (o script instala automaticamente via `corepack`)
- Vencord ou BetterCord (o script clona se não existir)

---

## Instalação online (um comando, com menu)

```powershell
powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
```

```bash
curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
```

Antes do menu, o instalador verifica o Node.js. Se ele estiver ausente ou abaixo da v18,
pergunta: `Deseja instalar o Node.js agora? [S/n]`. No Windows tenta `winget`, depois
`chocolatey` e por fim o MSI oficial; no Linux/macOS usa `apt` (NodeSource), `dnf` ou `brew`.

O instalador baixa o repositório e mostra:

```
1) Instalar   2) Atualizar   3) Desinstalar   0) Sair
1) Vencord   2) BetterCord   3) Bypass no discord_desktop_core
```

## Instalação automatizada

### Windows — Vencord (padrão)

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1
```

### Windows — BetterCord

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
```

### Linux / macOS — Vencord (padrão)

```bash
bash setup.sh
```

### Linux / macOS — BetterCord

```bash
bash setup.sh BetterCord
```

### Desinstalar

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord -Uninstall
```

```bash
bash setup.sh uninstall
bash setup.sh BetterCord uninstall
```

A desinstalação remove `src/userplugins/autoMissions` e recompila o mod para aplicar a mudança.

### Bypass no `discord_desktop_core` (injeção)

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma CoreBypass
powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma CoreBypass -Uninstall
```

```bash
bash setup.sh CoreBypass
bash setup.sh CoreBypass uninstall
```

Instala o loader `index.js`, o `anon.js` e o `base.js` em `%APPDATA%\anon` / `~/anon`.
Funciona em Stable, PTB e Canary. Créditos pela descoberta:
[Siniatro/discord_index_core_bypass — Bypass.md](https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md).

> O script **verifica o espaço livre em disco** antes de clonar/compilar. Abaixo de 1 GB ele aborta; entre 1 e 2 GB ele avisa. Também avisa se a versão do `pnpm` diferir da pedida pelo projeto, se o plugin já estiver instalado (será substituído) e sobre os Termos de Serviço do Discord.

O script irá:

1. Verificar `git`, `node >= 18` e `pnpm` (ativando `corepack` se necessário)
2. Clonar Vencord/BetterCord caso não exista
3. Rodar `pnpm install`
4. Copiar `autoMissions/` para `src/userplugins/autoMissions`
5. Rodar `pnpm build`
6. Sincronizar o bundle com o caminho indicado pelo `app.asar`, habilitar o plugin e exibir o aviso de reinício.

Para usar outro caminho:

```bash
VENCORD_DIR=/caminho/para/Vencord bash setup.sh
BETTERCORD_DIR=/caminho/para/BetterCord bash setup.sh BetterCord
```

```powershell
$env:VENCORD_DIR = "C:\caminho\para\Vencord"
.\setup.ps1
$env:BETTERCORD_DIR = "C:\caminho\para\BetterCord"
.\setup.ps1 -Plataforma BetterCord
```

---

## Instalação manual

1. Clone:

   ```bash
   git clone https://github.com/VascoED/AutoMissions.git
   cd AutoMissions
   ```

2. Copie o plugin:

   ```bash
   cp -R autoMissions /caminho/para/Vencord/src/userplugins/autoMissions
   ```

3. Compile:

   ```bash
   cd /caminho/para/Vencord
   pnpm install
   pnpm build
   ```

4. Reinicie o Discord com o mod injetado.

---

## Console (sem Vencord/BetterCord)

1. Abra o Discord (app desktop de preferência).
2. Pressione `Ctrl+Shift+I` para abrir o console.
3. Cole o conteúdo de `source/base.js` e pressione Enter.
4. Os logs aparecerão no próprio console com mensagens em português.

> Atenção: `source/base.js` usa `webpackChunkdiscord_app` — isso é válido apenas no console,
> jamais dentro de um userplugin do Vencord/BetterCord.

---

## Verificação

1. Abra o Discord após reiniciar todos os processos.
2. Vá em **Configurações → Vencord → Plugins**.
3. Busque por `AutoMissions`.
4. Confirme que o plugin está habilitado e que a descrição é _"Conclui automaticamente missões (Quests) do Discord com dashboard integrado."_
5. O console deve mostrar:

   ```
   [AutoMissions] [HH:MM:SS] Plugin carregado.
   ```

6. Clique em **Abrir Dashboard** no painel do plugin.

Se algo falhar, veja [TROUBLESHOOTING.md](TROUBLESHOOTING.md).
