#!/usr/bin/env bash
set -euo pipefail

# Auto Missions - instalador ONLINE (Linux/macOS)
# Feito por PyTao - https://github.com/VascoED/AutoMissions
#
# UM COMANDO:
#   curl -fsSL https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.sh | bash
#
# Baixa o repositorio, mostra o menu (Instalar / Atualizar / Desinstalar),
# pede a plataforma e delega para o setup.sh correspondente.

REPO_URL="https://github.com/VascoED/AutoMissions.git"
PASTA="${TMPDIR:-/tmp}/AutoMissions-online"

VERDE='\033[0;32m'
AMARELO='\033[1;33m'
VERMELHO='\033[0;31m'
CIANO='\033[0;36m'
SEM_COR='\033[0m'

say()  { printf '%b\n' "${AMARELO}$1${SEM_COR}"; }
ok()   { printf '%b\n' "${VERDE}$1${SEM_COR}"; }
warn() { printf '%b\n' "${AMARELO}AVISO: $1${SEM_COR}"; }
fail() { printf '%b\n' "${VERMELHO}ERRO: $1${SEM_COR}" >&2; exit 1; }

perguntar() {
    local prompt="$1"
    local resposta

    if [ ! -r /dev/tty ]; then
        fail "Nao foi possivel acessar o terminal interativo."
    fi
    IFS= read -r -p "$prompt" resposta < /dev/tty || fail "Leitura da resposta interrompida."
    printf '%s' "$resposta"
}

testar_node() {
    if ! command -v node >/dev/null 2>&1; then return 1; fi
    # `node --version` e mais robusto que `node -p` (escape de aspas).
    local versao
    versao="$(node --version 2>/dev/null)" || return 1
    local major="${versao#v}"
    major="${major%%.*}"
    [ "$major" -ge 18 ] 2>/dev/null
}

instalar_node() {
    say "Node.js nao encontrado (ou versao < 18)."
    resposta="$(perguntar "Deseja instalar o Node.js agora? [S/n] ")"
    case "$resposta" in
        [nN]*) warn "Instalacao do Node.js pulada. O setup pode falhar sem Node >= 18."; return 0 ;;
    esac

    if command -v apt-get >/dev/null 2>&1; then
        say "Instalando Node.js via apt + NodeSource..."
        curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash - || fail "Falha ao configurar NodeSource."
        sudo apt-get install -y nodejs || fail "Falha ao instalar nodejs."
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y nodejs || fail "Falha ao instalar nodejs."
    elif command -v brew >/dev/null 2>&1; then
        brew install node || fail "Falha ao instalar nodejs."
    else
        fail "Gestor de pacotes nao reconhecido. Instale o Node.js >= 18 manualmente: https://nodejs.org/"
    fi
    ok "Node.js instalado. Versao: $(node --version 2>/dev/null || echo 'reinicie o terminal')"
}

baixar_repo() {
    say "Baixando Auto Missions..."
    rm -rf "$PASTA"
    if command -v git >/dev/null 2>&1; then
        git clone --depth 1 "$REPO_URL" "$PASTA" || fail "git clone falhou."
    else
        warn "git ausente - e necessario para baixar o repositorio."
        fail "Instale o git e tente novamente."
    fi
    [ -f "$PASTA/setup.sh" ] || fail "setup.sh nao encontrado no download."
    ok "Repositorio pronto em $PASTA"
}

atualizar_repo() {
    if [ -d "$PASTA/.git" ]; then
        say "Atualizando repositorio..."
        if ! git -C "$PASTA" pull --ff-only; then
            warn "git pull falhou - baixando novamente."
            baixar_repo
        fi
    else
        baixar_repo
    fi
}

printf '%b\n' "${CIANO}=== Auto Missions - instalador online ===${SEM_COR}"
say "  1) Instalar"
say "  2) Atualizar"
say "  3) Desinstalar"
say "  0) Sair"
acao="$(perguntar "Escolha uma opcao: ")"

[ "$acao" = "0" ] && { say "Saindo."; exit 0; }
case "$acao" in
    1|2|3) ;;
    *) fail "Opcao invalida: $acao" ;;
esac

printf '%b\n' "${CIANO}=== Plataforma ===${SEM_COR}"
say "  1) Vencord"
say "  2) BetterCord"
say "  3) Bypass no discord_desktop_core (injecao)"
platOp="$(perguntar "Escolha uma opcao: ")"

case "$platOp" in
    1) plataforma="Vencord" ;;
    2) plataforma="BetterCord" ;;
    3) plataforma="CoreBypass" ;;
    *) fail "Opcao invalida: $platOp" ;;
esac

# Node so e necessario para Vencord/BetterCord (CoreBypass e puro JS do core).
if [ "$plataforma" != "CoreBypass" ] && ! testar_node; then instalar_node; fi

case "$acao" in
    1) baixar_repo ;;
    2) atualizar_repo ;;
    3) [ -f "$PASTA/setup.sh" ] || baixar_repo ;;
esac

setup="$PASTA/setup.sh"
if [ "$acao" = "3" ]; then
    bash "$setup" "$plataforma" uninstall
else
    bash "$setup" "$plataforma"
fi
