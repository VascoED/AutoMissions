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
    CoreBypass)
        BASE_DIR=""
        REPO_URL=""
        ;;
    *)
        fail "Plataforma desconhecida: $PLATAFORMA (use Vencord, BetterCord ou CoreBypass)."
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

# --- Descobre onde o Discord realmente carrega o Vencord ---------------------
descobrir_instalacoes_discord() {
    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
    local raizes=(
        "$config_dir/discord"
        "$config_dir/discordptb"
        "$config_dir/discordcanary"
        "$HOME/.var/app/com.discordapp.Discord/config/discord"
        "$HOME/.var/app/com.discordapp.DiscordPTB/config/discordptb"
        "$HOME/.var/app/com.discordapp.DiscordCanary/config/discordcanary"
        "$HOME/snap/discord/current/.config/discord"
        "$HOME/snap/discordptb/current/.config/discordptb"
        "$HOME/snap/discordcanary/current/.config/discordcanary"
        "$HOME/Library/Application Support/discord"
        "$HOME/Library/Application Support/discordptb"
        "$HOME/Library/Application Support/discordcanary"
    )

    local raiz app asar patcher dist user_data
    for raiz in "${raizes[@]}"; do
        [ -d "$raiz" ] || continue
        for app in "$raiz"/app-*; do
            [ -d "$app" ] || continue
            asar="$app/resources/app.asar"
            [ -f "$asar" ] || continue
            patcher="$(grep -aEo 'require\("[^"]*patcher\.js"\)' "$asar" 2>/dev/null | head -n 1 | sed -E 's/^require\("([^"]+)"\)$/\1/' || true)"
            [ -n "$patcher" ] || continue
            dist="$(dirname "$patcher")"
            user_data="$(dirname "$dist")"
            printf '%s\t%s\t%s\t%s\t%s\n' \
                "$patcher" "$dist" "$user_data" "$(basename "$app")" "$(basename "$raiz")"
        done
    done
}

# Plugins novos vem desabilitados nesta versao do Vencord.
configurar_plugin() {
    local user_data="$1"
    local habilitado="$2"
    local settings="$user_data/settings/settings.json"
    local resultado

    if [ ! -f "$settings" ]; then
        warn "settings.json nao encontrado em $settings - habilite o plugin manualmente."
        return
    fi

    if ! resultado="$(node - "$settings" "$habilitado" <<'NODE'
const fs = require("fs");

const settingsPath = process.argv[2];
const enabled = process.argv[3] === "true";
const settings = JSON.parse(fs.readFileSync(settingsPath, "utf8"));

if (!settings.plugins || typeof settings.plugins !== "object" || Array.isArray(settings.plugins)) {
    settings.plugins = {};
}

const plugin = settings.plugins.AutoMissions;
if (plugin && plugin.enabled === enabled) {
    console.log("already");
} else {
    settings.plugins.AutoMissions = { ...(plugin || {}), enabled };
    fs.writeFileSync(settingsPath, `${JSON.stringify(settings, null, 4)}\n`);
    console.log("updated");
}
NODE
    )"; then
        fail "Nao foi possivel atualizar $settings."
    fi

    if [ "$resultado" = "already" ]; then
        if [ "$habilitado" = "true" ]; then
            ok "AutoMissions ja estava habilitado."
        else
            ok "AutoMissions ja estava desabilitado."
        fi
    elif [ "$resultado" = "updated" ]; then
        if [ "$habilitado" = "true" ]; then
            ok "AutoMissions habilitado nas configuracoes do Vencord."
        else
            ok "AutoMissions desabilitado nas configuracoes do Vencord."
        fi
    else
        fail "Resposta inesperada ao atualizar $settings: $resultado"
    fi
}

caminho_real() {
    (cd "$1" && pwd -P)
}

sincronizar_instalacao() {
    local repo_dist="$1"
    local instalacoes patcher dist user_data app base
    local destino_dist renderer arquivo origem destino
    local arquivos=(
        patcher.js patcher.js.LEGAL.txt patcher.js.map
        preload.js preload.js.map
        renderer.js renderer.css renderer.js.LEGAL.txt renderer.js.map renderer.css.map
        vencordDesktopMain.js vencordDesktopMain.js.LEGAL.txt vencordDesktopMain.js.map
        vencordDesktopPreload.js vencordDesktopPreload.js.map
        vencordDesktopRenderer.js vencordDesktopRenderer.css vencordDesktopRenderer.js.LEGAL.txt
        vencordDesktopRenderer.js.map vencordDesktopRenderer.css.map
    )

    instalacoes="$(descobrir_instalacoes_discord)"
    if [ -z "$instalacoes" ]; then
        warn "nenhuma instalacao do Discord com Vencord foi encontrada - pulando sincronizacao."
        return
    fi

    while IFS=$'\t' read -r patcher dist user_data app base; do
        [ -n "$dist" ] || continue
        say "Discord detectado: $base / $app"
        say "Destino do Vencord: $dist"
        if [ ! -d "$dist" ]; then
            warn "diretorio nao existe: $dist"
            continue
        fi
        if [ "$(caminho_real "$dist")" = "$(caminho_real "$repo_dist")" ]; then
            ok "Destino ja e o proprio repo (dev install) - nada a copiar."
        else
            for arquivo in "${arquivos[@]}"; do
                origem="$repo_dist/$arquivo"
                destino="$dist/$arquivo"
                [ -f "$origem" ] && cp -f "$origem" "$destino"
            done
            ok "Bundle sincronizado em $dist"
        fi

        configurar_plugin "$user_data" "true"
        renderer="$dist/renderer.js"
        if [ -f "$renderer" ] && grep -aq "AutoMissions" "$renderer"; then
            ok "Confirmado: AutoMissions esta no renderer.js do Discord."
        else
            warn "AutoMissions NAO apareceu no renderer.js - verifique o build."
        fi
    done <<< "$instalacoes"
}

# --- Bypass do discord_desktop_core ------------------------------------------
# Creditos: https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md
descobrir_core_dirs() {
    local raizes
    if [ "$(uname)" = "Darwin" ]; then
        raizes=("$HOME/Library/Application Support/discord" "$HOME/Library/Application Support/discordptb" "$HOME/Library/Application Support/discordcanary")
    else
        raizes=("$HOME/.var/app/com.discordapp.Discord/config/discord" "$HOME/.var/app/com.discordapp.DiscordPTB/config/discordptb" "$HOME/.var/app/com.discordapp.DiscordCanary/config/discordcanary")
        raizes+=("$HOME/snap/discord/current/.config/discord" "$HOME/snap/discordptb/current/.config/discordptb" "$HOME/snap/discordcanary/current/.config/discordcanary")
    fi
    for raiz in "${raizes[@]}"; do
        [ -d "$raiz" ] || continue
        for app in "$raiz"/app-*; do
            [ -d "$app/modules" ] || continue
            for mod in "$app"/modules/discord_desktop_core-*; do
                [ -f "$mod/discord_desktop_core/core.asar" ] && printf '%s\n' "$mod/discord_desktop_core"
            done
        done
    done
}

anon_dir() {
    if [ -n "${APPDATA:-}" ]; then printf '%s/anon' "$APPDATA"; else printf '%s/anon' "$HOME"; fi
}

instalar_core_bypass() {
    local dirs
    dirs="$(descobrir_core_dirs)"
    [ -n "$dirs" ] || fail "Nenhuma pasta discord_desktop_core encontrada. Instale o Discord desktop."
    local anon
    anon="$(anon_dir)"
    mkdir -p "$anon"
    cp -f "$SCRIPT_DIR/core-bypass/anon.js" "$anon/anon.js"
    cp -f "$SCRIPT_DIR/source/base.js" "$anon/base.js"
    ok "Payload copiado para $anon"
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        cp -f "$SCRIPT_DIR/core-bypass/index.js" "$d/index.js"
        ok "Bypass aplicado em $d"
    done <<< "$dirs"
    warn "Reinicie o Discord completamente para carregar o anon.js."
}

desinstalar_core_bypass() {
    local dirs
    dirs="$(descobrir_core_dirs)"
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        printf '%s' "module.exports = require('./core.asar');" > "$d/index.js"
        ok "index.js original restaurado em $d"
    done <<< "$dirs"
    local anon
    anon="$(anon_dir)"
    [ -d "$anon" ] && rm -rf "$anon" && ok "Pasta anon removida: $anon"
}

# --- Desinstalacao -----------------------------------------------------------
if [ "$DESINSTALAR" -eq 1 ]; then
    say "Modo DESINSTALACAO"
    if [ "$PLATAFORMA" = "CoreBypass" ]; then
        desinstalar_core_bypass
        ok "Desinstalacao concluida. Reinicie o Discord."
        exit 0
    fi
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
    sincronizar_instalacao "$BASE_DIR/dist"
    while IFS=$'\t' read -r patcher dist user_data app base; do
        [ -n "$user_data" ] && configurar_plugin "$user_data" "false"
    done <<< "$(descobrir_instalacoes_discord)"
    ok "Desinstalacao concluida. Reinicie o Discord."
    exit 0
fi

if [ "$PLATAFORMA" = "CoreBypass" ]; then
    warn "Auto-missoes podem violar os Termos de Servico do Discord. Use por sua conta e risco."
    instalar_core_bypass
    ok "Pronto! Injeção via discord_desktop_core instalada."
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

# IMPORTANTE: copiar o bundle para onde o Discord realmente le
sincronizar_instalacao "$BASE_DIR/dist"

ok "Pronto! Inicie $PLATAFORMA. O plugin AutoMissions foi habilitado."
warn "Reinicie o Discord completamente (todos os processos) para carregar o novo bundle."
warn "Abra o console (Ctrl+Shift+I) e procure por [AutoMissions] para diagnosticar."
