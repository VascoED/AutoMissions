# Solução de problemas — AutoMissions

| Problema | Causa provável | Solução |
| --- | --- | --- |
| Plugin compila mas não aparece no Discord | O `pnpm build` escreve em `<repo>/dist`, mas o Discord carrega o Vencord de outro diretório indicado pelo `app.asar` | Rode o `setup.ps1`/`setup.sh` atualizado: ele lê o `app.asar`, detecta o caminho real e sincroniza o bundle. No Linux também verifica `~/.config`, Flatpak e Snap. Depois reinicie **todos** os processos do Discord |
| Plugin sincronizado mas ainda não aparece | Nesta versão do Vencord, plugins novos vêm com `enabled: false` no `settings.json` | O script agora cria/força `plugins.AutoMissions.enabled = true`. Confira em Settings → Vencord → Plugins |
| Log `Reflect.get called on non-object` | `findStoreLazy("QuestsStore")` não resolve nesta versão do Discord | O plugin usa o fallback `findByPropsLazy("getQuest")` (mesmo da source original). Os dois outros stores falham de forma isolada e não travam o plugin |
| Log "Você não tem nenhuma missão incompleta!" e nada acontece | O `QuestsStore` é populado pelo Discord **depois** do startup (por isso a fila via vazia) | Corrigido: a fila tenta de novo a cada 30 s. O log `getQuest: tipo=Map, entradas=50` confirma quando as quests chegaram |
| `findStoreLazy` retorna `undefined` | Versão antiga do Vencord ou mudança interna no Discord | Atualize o Vencord (`git pull` na raiz dele) e rode `pnpm build` novamente. Use também o fallback `getQuest` e o diagnóstico no console |
| `PLAY_ON_DESKTOP` não progride | Plugin rodando no navegador em vez do app desktop | Use o aplicativo desktop do Discord; no navegador a quest é pulada com aviso no log |
| Build falha com erro de tipo | Dependências do Vencord desatualizadas ou cache sujo | Rode `pnpm install && pnpm build` na raiz do Vencord |
| Plugin não aparece na lista | Caminho errado ou build não executado | Verifique se existe `src/userplugins/autoMissions/index.tsx` no Vencord e rode `pnpm build` |
| Dashboard não atualiza | Modal montou com estado antigo | Feche e reabra o modal; o store emite mudanças para subscribers ativos |
| Erro `DiscordNative is not defined` | Execução fora do app desktop | Rode o plugin dentro do aplicativo desktop do Discord |
| `Cannot import from react` no build | Vencord moderno proíbe `import from "react"` | Use `React, useEffect, useState` de `@webpack/common` |
| `No matching export ... Forms` | `Forms` não existe mais em `@webpack/common` | Use os componentes locais `FormTitle`/`FormText`/`FormSection` do `index.tsx` |
| `Unexpected token '}'` no `setup.ps1` | Emojis/literais UTF-8 sem BOM no Windows PowerShell 5.1 | Use o `setup.ps1` atualizado (sem emojis e com `[Console]::OutputEncoding = UTF8`) |
| `STREAM_ON_DESKTOP` não recebe heartbeat | Nenhuma pessoa na chamada de voz | Entre em uma call com outro usuário e reative o plugin |
| Contador volta a zero ao reiniciar | `DataStore` não persistiu ou chaves divergentes | Confira se as chaves `autoMissions.completedCount` e `autoMissions.history` estão intactas |
| Logs pararam de aparecer | Loop interrompido por `abort` | Clique em **Iniciar** no dashboard ou no painel de configurações |

## Dicas gerais

- Abra o console do Discord (`Ctrl+Shift+I`) e filtre por `[AutoMissions]` para acompanhar os logs.
- O plugin usa `abort` cooperativo: ao clicar em **Parar**, os loops terminam no próximo ciclo.
- Sempre que alterar `index.tsx`, rode `pnpm build` na raiz do Vencord e reinicie o Discord.
- Para reportar bugs, abra uma issue em: https://github.com/SEU_USUARIO/auto-missions-vencord/issues
