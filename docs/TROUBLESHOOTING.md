# Solução de problemas — AutoMissions

| Problema | Causa provável | Solução |
| --- | --- | --- |
| `findStoreLazy` retorna `undefined` | Versão antiga do Vencord ou mudança interna no Discord | Atualize o Vencord (`git pull` na raiz dele) e rode `pnpm build` novamente |
| `PLAY_ON_DESKTOP` não progride | Plugin rodando no navegador em vez do app desktop | Use o aplicativo desktop do Discord; no navegador a quest é pulada com aviso no log |
| Build falha com erro de tipo | Dependências do Vencord desatualizadas ou cache sujo | Rode `pnpm install && pnpm build` na raiz do Vencord |
| Plugin não aparece na lista | Caminho errado ou build não executado | Verifique se existe `src/userplugins/autoMissions/index.tsx` no Vencord e rode `pnpm build` |
| Dashboard não atualiza | Modal montou com estado antigo | Feche e reabra o modal; o store emite mudanças para subscribers ativos |
| Erro `DiscordNative is not defined` | Execução fora do app desktop | Rode o plugin dentro do aplicativo desktop do Discord |
| `STREAM_ON_DESKTOP` não recebe heartbeat | Nenhuma pessoa na chamada de voz | Entre em uma call com outro usuário e reative o plugin |
| Contador volta a zero ao reiniciar | `DataStore` não persistiu ou chaves divergentes | Confira se as chaves `autoMissions.completedCount` e `autoMissions.history` estão intactas |
| Logs pararam de aparecer | Loop interrompido por `abort` | Clique em **Iniciar** no dashboard ou no painel de configurações |

## Dicas gerais

- Abra o console do Discord (`Ctrl+Shift+I`) e filtre por `[AutoMissions]` para acompanhar os logs.
- O plugin usa `abort` cooperativo: ao clicar em **Parar**, os loops terminam no próximo ciclo.
- Sempre que alterar `index.tsx`, rode `pnpm build` na raiz do Vencord e reinicie o Discord.
- Para reportar bugs, abra uma issue em: https://github.com/SEU_USUARIO/auto-missions-vencord/issues
