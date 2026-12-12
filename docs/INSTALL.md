# Guia de instalação — AutoMissions

## Pré-requisitos

- [Git](https://git-scm.com/downloads)
- [Node.js](https://nodejs.org/) **18 ou superior**
- [pnpm](https://pnpm.io/installation) (o script instala automaticamente via `corepack`)
- [Vencord](https://github.com/Vendicated/Vencord) instalado (o script clona se não existir)
- Discord com Vencord injetado

---

## Instalação automatizada

### Windows

Abra o PowerShell na pasta do projeto e execute:

```powershell
powershell -ExecutionPolicy Bypass -File setup.ps1
```

### Linux / macOS

Abra o terminal na pasta do projeto e execute:

```bash
bash setup.sh
```

O script irá:

1. Verificar `git`, `node >= 18` e `pnpm` (ativando `corepack` se necessário)
2. Clonar o Vencord em `../Vencord` caso não exista
3. Rodar `pnpm install` no Vencord
4. Copiar `autoMissions/` para `Vencord/src/userplugins/autoMissions`
5. Rodar `pnpm build`
6. Exibir: `✅ Pronto! Inicie o Vencord e ative o plugin AutoMissions.`

Para usar outro caminho do Vencord:

```bash
VENCORD_DIR=/caminho/para/Vencord bash setup.sh
```

```powershell
$env:VENCORD_DIR = "C:\caminho\para\Vencord"
.\setup.ps1
```

---

## Instalação manual

1. Clone este repositório:

   ```bash
   git clone https://github.com/SEU_USUARIO/auto-missions-vencord.git
   cd auto-missions-vencord
   ```

2. Copie a pasta do plugin:

   ```bash
   cp -R autoMissions /caminho/para/Vencord/src/userplugins/autoMissions
   ```

   No Windows:

   ```powershell
   Copy-Item -Recurse autoMissions C:\caminho\para\Vencord\src\userplugins\autoMissions
   ```

3. Compile o Vencord:

   ```bash
   cd /caminho/para/Vencord
   pnpm install
   pnpm build
   ```

4. Reinicie o Discord com o Vencord injetado.

---

## Verificação

1. Abra o Discord.
2. Vá em **Configurações (⚙️) → Vencord → Plugins**.
3. Use a busca e digite `AutoMissions`.
4. Confirme que a entrada **AutoMissions** aparece com a descrição:
   _"Conclui automaticamente missões (Quests) do Discord com dashboard integrado."_
5. Ative o plugin. O console deve mostrar:

   ```
   [AutoMissions] [HH:MM:SS] Plugin carregado.
   ```

6. Abra a página do plugin em Configurações → Vencord → Plugins → AutoMissions e clique em **Abrir Dashboard**.

Se o plugin não aparecer, veja [TROUBLESHOOTING.md](TROUBLESHOOTING.md).
