# Plataformas suportadas — Auto Missions (PyTao)

O mesmo motor de automação (`autoMissions/index.tsx`) é distribuído em três plataformas.
Todas usam a **mesma lógica** da source original `source/base.js`.

| Plataforma | Pasta | Como instalar | Observações |
| --- | --- | --- | --- |
| **Vencord** | `autoMissions/` | `setup.ps1` / `setup.sh` (padrão) | Plugin nativo com `definePlugin`, dashboard e persistência via `DataStore` |
| **BetterCord** | `autoMissions/` | `setup.ps1 -Plataforma BetterCord` / `bash setup.sh BetterCord` | Mesmo código; BetterCord usa o mesmo `src/userplugins` do Vencord |
| **Injeção no console** | `source/base.js` | Colar no console do Discord (`Ctrl+Shift+I`) | Sem Vencord; usa `webpackChunkdiscord_app` (não disponível dentro do Vencord) |

## Por que separar?

- **Vencord / BetterCord**: usam as APIs oficiais `@webpack`, `@utils/modal`, `@api/index`.
  Não é permitido usar `webpackChunkdiscord_app` dentro de um userplugin — por isso o
  `index.tsx` usa `findStoreLazy` / `findByPropsLazy`.
- **Console**: não há Vencord, então a source original precisa acessar o webpack
  diretamente via `webpackChunkdiscord_app.push`. Esse código **não** vai dentro do plugin.

## Estrutura

```
autoMissions/index.tsx        # plugin Vencord / BetterCord
source/base.js                # source original injetada no console
setup.ps1 / setup.sh          # instalação automatizada com -Plataforma
docs/INSTALL.md               # guias por plataforma
docs/TROUBLESHOOTING.md       # solução de problemas
```

Repositório: https://github.com/VascoED/AutoMissions
