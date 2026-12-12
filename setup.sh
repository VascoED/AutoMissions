#!/usr/bin/env bash
set -euo pipefail

# AutoMissions - script de instalacao automatica (Linux/macOS)
# Feito por PyTao - GPL-3.0
# Uso: bash setup.sh [Vencord|BetterCord]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLATAFORMA="${1:-Vencord}"

VERDE='\033[0;32m'
AMARELO='\033[1;33m'
VERMELHO='\033[0;31m'
SEM_COR='\033[0m'

say()   { printf '%b\n' "${AMARELO}$1${SEM_COR}"; }
ok()    { printf '%b\n' "${VERDE}$1${SEM_COR}"; }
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

say "Plataforma selecionada: $PLATAFORMA"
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
ok "pnpm $(pnpm --version) encontrado."

if [ ! -d "$BASE_DIR" ]; then
    say "Clonando $PLATAFORMA em $BASE_DIR..."
    git clone --depth 1 "$REPO_URL" "$BASE_DIR" || fail "Falha ao clonar $PLATAFORMA."
else
    say "$PLATAFORMA ja existe em $BASE_DIR."
fi

say "Instalando dependencias de $PLATAFORMA..."
(cd "$BASE_DIR" && pnpm install) || fail "pnpm install falhou."

DESTINO="$BASE_DIR/$PASTA_PLUGIN"
say "Copiando plugin para $DESTINO..."
rm -rf "$DESTINO"
mkdir -p "$BASE_DIR/src/userplugins"
cp -R "$SCRIPT_DIR/autoMissions" "$DESTINO" || fail "Falha ao copiar o plugin."

if [ "$PLATAFORMA" = "BetterCord" ]; then
    say "Copiando adaptador de console..."
    cp -f "$SCRIPT_DIR/source/base.js" "$BASE_DIR/base.js"
fi

say "Compilando $PLATAFORMA..."
(cd "$BASE_DIR" && pnpm build) || fail "pnpm build falhou. Veja docs/TROUBLESHOOTING.md."

ok "Pronto! Inicie $PLATAFORMA e ative o plugin AutoMissions."
