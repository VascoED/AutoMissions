#!/usr/bin/env bash
set -euo pipefail

# AutoMissions — script de instalação automática (Linux/macOS)
# Feito por PyTao — GPL-3.0

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VENCORD_DIR="${VENCORD_DIR:-../Vencord}"

VERDE='\033[0;32m'
AMARELO='\033[1;33m'
VERMELHO='\033[0;31m'
SEM_COR='\033[0m'

say()   { printf '%b\n' "${AMARELO}$1${SEM_COR}"; }
ok()    { printf '%b\n' "${VERDE}$1${SEM_COR}"; }
fail()  { printf '%b\n' "${VERMELHO}❌ Erro: $1${SEM_COR}" >&2; exit 1; }

say "🔍 Verificando pré-requisitos..."

command -v git >/dev/null 2>&1 || fail "git não encontrado. Instale o git e tente novamente."
say "✅ git encontrado."

if ! command -v node >/dev/null 2>&1; then
    fail "node não encontrado. Instale o Node.js 18 ou superior."
fi

NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
if [ "$NODE_MAJOR" -lt 18 ]; then
    fail "Node.js $NODE_MAJOR detectado. É necessário Node.js >= 18."
fi
say "✅ Node.js $(node --version) encontrado."

if ! command -v pnpm >/dev/null 2>&1; then
    say "📦 pnpm não encontrado — ativando via corepack..."
    if command -v corepack >/dev/null 2>&1; then
        corepack enable || fail "Não foi possível ativar o corepack."
        corepack prepare pnpm@latest --activate || true
    else
        fail "corepack não encontrado. Instale o pnpm: npm i -g pnpm"
    fi
fi
say "✅ pnpm $(pnpm --version) encontrado."

if [ ! -d "$VENCORD_DIR" ]; then
    say "⬇️  Clonando Vencord em $VENCORD_DIR..."
    git clone --depth 1 https://github.com/Vendicated/Vencord.git "$VENCORD_DIR" \
        || fail "Falha ao clonar o Vencord."
else
    say "📁 Vencord já existe em $VENCORD_DIR."
fi

say "📦 Instalando dependências do Vencord..."
(cd "$VENCORD_DIR" && pnpm install) || fail "pnpm install falhou."

DESTINO="$VENCORD_DIR/src/userplugins/autoMissions"
say "📋 Copiando plugin para $DESTINO..."
rm -rf "$DESTINO"
mkdir -p "$VENCORD_DIR/src/userplugins"
cp -R "$SCRIPT_DIR/autoMissions" "$DESTINO" || fail "Falha ao copiar o plugin."

say "🔨 Compilando Vencord..."
(cd "$VENCORD_DIR" && pnpm build) || fail "pnpm build falhou. Veja docs/TROUBLESHOOTING.md."

ok "✅ Pronto! Inicie o Vencord e ative o plugin AutoMissions."
