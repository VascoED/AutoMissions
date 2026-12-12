#!/usr/bin/env bash
set -euo pipefail

# AutoMissions - script de instalacao/desinstalacao automatica (Linux/macOS)
# Feito por PyTao - GPL-3.0
#
# Uso:
#   bash setup.sh
#   bash setup.sh BetterCord
#   bash setup.sh uninstall
#   bash setup.sh BetterCord uninstall

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLATAFORMA="${1:-Vencord}"
DESINSTALAR=0
if [ "${2:-}" = "uninstall" ]; then DESINSTALAR=1; fi
if [ "$PLATAFORMA" = "uninstall" ]; then PLATAFORMA="Vencord"; DESINSTALAR=1; fi

VERDE='\033[0;32m'
AMARELO='\033[1;33m'
VERMELHO='\033[0;31m'
SEM_COR='\033[0m'

say()   { printf '%b\n' "${AMARELO}$1${SEM_COR}"; }
ok()    { printf '%b\n' "${VERDE}$1${SEM_COR}"; }
warn()  { printf '%b\n' "${AMARELO}AVISO: $1${SEM_COR}"; }
fail()  { printf '%b\n' "${VERMELHO}ERRO: $1${SEM_COR}" >&2; exit 1; }

case "$PLATAFORMA" in
    Vencord)
        BASE_DIR="${VENCORD_DIR:-../Vencord}"
        REPO_URL="https://github.com/Vendicated/Vencord.git"
        ;;
    BetterCord)
        BASE_DIR="${BETTERCORD_DIR:-../BetterCord}"
        REPO_URL="https://github.com/BetterCord/BetterCord.git"
        ;;
    *)
        fail "Plataforma desconhecida: $PLATAFORMA (use Vencord ou BetterCord)."
        ;;
esac

PASTA_PLUGIN="src/userplugins/autoMissions"
DESTINO="$BASE_DIR/$PASTA_PLUGIN"

say "Plataforma selecionada: $PLATAFORMA"

# --- Verificacao de espaco em disco -----------------------------------------
testar_espaco() {
    local caminho="$1"
    local minimo="$2"
    if [ ! -d "$caminho" ]; then
        caminho="$(dirname "$caminho")"
    fi
    local livre_kb
    livre_kb="$(df -Pk "$caminho" 2>/dev/null | awk 'NR==2 {print $4}')" || return 0
    if [ -z "$livre_kb" ]; then
        warn "nao foi possivel medir o espaco em disco."
        return 0
    fi
    local livre_gb=$((livre_kb / 1024 / 1024))
    say "Espaco livre: ${livre_gb} GB"
    if [ "$livre_gb" -lt "$minimo" ]; then
        warn "espaco abaixo do recomendado (${minimo} GB). O build pode falhar."
    fi
    if [ "$livre_gb" -lt 1 ]; then
        fail "espaco insuficiente (menos de 1 GB). Libere espaco e tente novamente."
    fi
}
testar_espaco "$SCRIPT_DIR" 2

# --- Desinstalacao -----------------------------------------------------------
if [ "$DESINSTALAR" -eq 1 ]; then
    say "Modo DESINSTALACAO"
    if [ ! -d "$BASE_DIR" ]; then
        warn "$Plataforma nao existe em $BASE_DIR. Nada a desinstalar."
        exit 0
    fi
    if [ ! -d "$DESTINO" ]; then
        warn "Plugin nao encontrado em $DESTINO. Nada a remover."
        exit 0
    fi
    say "Removendo $DESTINO ..."
    rm -rf "$DESTINO"
    ok "Plugin removido."
    say "Recompilando $Plataforma para aplicar a remocao..."
    (cd "$BASE_DIR" && pnpm build) || warn "pnpm build falhou apos a remocao. Verifique manualmente."
    ok "Desinstalacao concluida. Reinicie o Discord."
    exit 0
fi

# --- Avisos ------------------------------------------------------------------
warn "Auto-missões podem violar os Termos de Serviço do Discord. Use por sua conta e risco."
warn "Necessario Node.js >= 18 e pnpm. App desktop e necessario para PLAY_ON_DESKTOP/STREAM."

say "Verificando pre-requisitos..."

command -v git >/dev/null 2>&1 || fail "git nao encontrado. Instale o git e tente novamente."
ok "git encontrado."

if ! command -v node >/dev/null 2>&1; then
    fail "node nao encontrado. Instale o Node.js 18 ou superior."
fi

NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
if [ "$NODE_MAJOR" -lt 18 ]; then
    fail "Node.js $NODE_MAJOR detectado. E necessario Node.js >= 18."
fi
ok "Node.js $(node --version) encontrado."

if ! command -v pnpm >/dev/null 2>&1; then
    say "pnpm nao encontrado - ativando via corepack..."
    if command -v corepack >/dev/null 2>&1; then
        corepack enable || fail "Nao foi possivel ativar o corepack."
        corepack prepare pnpm@latest --activate || true
    else
        fail "corepack nao encontrado. Instale o pnpm: npm i -g pnpm"
    fi
fi
PNPM_VERSAO="$(pnpm --version)"
ok "pnpm $PNPM_VERSAO encontrado."

if [ -f "$BASE_DIR/package.json" ] && command -v jq >/dev/null 2>&1; then
    ESPERADO="$(jq -r '.packageManager // empty' "$BASE_DIR/package.json")"
    if [ -n "$ESPERADO" ] && [[ "$ESPERADO" != *"$PNPM_VERSAO"* ]]; then
        warn "pnpm $PNPM_VERSAO instalado, mas o projeto pede $ESPERADO."
    fi
fi

if [ ! -d "$BASE_DIR" ]; then
    say "Clonando $PLATAFORMA em $BASE_DIR..."
    git clone --depth 1 "$REPO_URL" "$BASE_DIR" || fail "Falha ao clonar $PLATAFORMA."
else
    ok "$PLATAFORMA ja existe em $BASE_DIR."
    testar_espaco "$BASE_DIR" 2
fi

if [ -d "$DESTINO" ]; then
    warn "Plugin ja instalado em $DESTINO - sera SUBSTITUIDO."
fi

say "Instalando dependencias de $PLATAFORMA..."
(cd "$BASE_DIR" && pnpm install) || fail "pnpm install falhou."

say "Copiando plugin para $DESTINO..."
rm -rf "$DESTINO"
mkdir -p "$BASE_DIR/src/userplugins"
cp -R "$SCRIPT_DIR/autoMissions" "$DESTINO" || fail "Falha ao copiar o plugin."

if [ "$PLATAFORMA" = "BetterCord" ]; then
    say "Copiando adaptador de console..."
    cp -f "$SCRIPT_DIR/source/base.js" "$BASE_DIR/base.js"
fi

say "Compilando $PLATAFORMA ..."
(cd "$BASE_DIR" && pnpm build) || fail "pnpm build falhou. Veja docs/TROUBLESHOOTING.md."

ok "Pronto! Inicie $PLATAFORMA e ative o plugin AutoMissions."
warn "Abra o console (Ctrl+Shift+I) e procure por [AutoMissions] para diagnosticar."
