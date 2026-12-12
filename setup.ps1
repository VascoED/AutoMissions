# AutoMissions - script de instalacao/desinstalacao automatica (Windows)
# Feito por PyTao - GPL-3.0
#
# Uso:
#   powershell -ExecutionPolicy Bypass -File setup.ps1
#   powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
#   powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
#   powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord -Uninstall

param(
    [ValidateSet("Vencord", "BetterCord", "CoreBypass")]
    [string]$Plataforma = "Vencord",
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Path

function Say($msg)  { Write-Host $msg -ForegroundColor Yellow }
function Ok($msg)   { Write-Host $msg -ForegroundColor Green }
function Warn($msg) { Write-Host "AVISO: $msg" -ForegroundColor DarkYellow }
function Fail($msg) { Write-Host "ERRO: $msg" -ForegroundColor Red; exit 1 }

# --- Resolve diretorio e URL conforme a plataforma ---------------------------
if ($Plataforma -eq "CoreBypass") {
    # Injecao direta no core do Discord - nao precisa de repo nem pnpm.
    $BASE_DIR = ""
    $REPO_URL = ""
} elseif ($Plataforma -eq "BetterCord") {
    $BASE_DIR = if ($env:BETTERCORD_DIR) { $env:BETTERCORD_DIR } else { "../BetterCord" }
    $REPO_URL = "https://github.com/BetterCord/BetterCord.git"
} else {
    $BASE_DIR = if ($env:VENCORD_DIR) { $env:VENCORD_DIR } else { "../Vencord" }
    $REPO_URL = "https://github.com/Vendicated/Vencord.git"
}
$PASTA_PLUGIN = "src/userplugins/autoMissions"
$DESTINO = if ($BASE_DIR) { Join-Path $BASE_DIR $PASTA_PLUGIN } else { "" }

Say "Plataforma selecionada: $Plataforma"

# --- Verificacao de espaco em disco -----------------------------------------
# Usa a unidade onde o projeto esta (onde o clone e o build serao feitos).
function TestarEspaco($caminho, [int]$minimoGB) {
    try {
        $raiz = [System.IO.Path]::GetPathRoot((Resolve-Path $caminho).Path)
        $drive = [System.IO.DriveInfo]::new($raiz)
        $livreGB = [math]::Round($drive.AvailableFreeSpace / 1GB, 2)
        Say "Espaco livre em $raiz : $livreGB GB"
        if ($livreGB -lt $minimoGB) {
            Warn " espaco abaixo do recomendado ($minimoGB GB). O build pode falhar."
        }
        if ($livreGB -lt 1) {
            Fail " espaco insuficiente (menos de 1 GB). Libere espaco e tente novamente."
        }
        return $livreGB
    } catch {
        Warn "nao foi possivel medir o espaco em disco: $($_.Exception.Message)"
        return -1
    }
}

TestarEspaco $SCRIPT_DIR 2 | Out-Null

# --- Descobre onde o Discord realmente carrega o Vencord ---------------------
# O app.asar e um stub que contem: require(".../dist/patcher.js").
# O instalador do Vencord pode copiar o dist para %APPDATA%\Vencord\dist,
# enquanto `pnpm build` escreve em <repo>\dist. Sem sincronizar, o Discord
# continua usando o bundle antigo e o plugin nunca aparece.
function Get-InstalacoesDiscord {
    $resultados = @()
    $bases = @("$env:LOCALAPPDATA\Discord", "$env:LOCALAPPDATA\DiscordPTB", "$env:LOCALAPPDATA\DiscordCanary")
    foreach ($base in $bases) {
        if (-not (Test-Path $base)) { continue }
        foreach ($app in (Get-ChildItem $base -Directory -Filter "app-*" -ErrorAction SilentlyContinue)) {
            $asar = Join-Path $app.FullName "resources\app.asar"
            if (-not (Test-Path $asar)) { continue }
            $conteudo = Get-Content $asar -Raw -ErrorAction SilentlyContinue
            if ($conteudo -match 'require\("([^"]+patcher\.js)"\)') {
                $patcher = $Matches[1] -replace '\\\\', '\'
                $distDir = Split-Path $patcher -Parent
                $resultados += [pscustomobject]@{
                    Patcher   = $patcher
                    Dist      = $distDir
                    UserData  = Split-Path $distDir -Parent
                    App       = $app.Name
                    Base      = (Split-Path $base -Leaf)
                }
            }
        }
    }
    return $resultados
}

# Plugins novos vem desabilitados nesta versao do Vencord:
# e preciso criar/forcar plugins.AutoMissions.enabled = true no settings.json.
function Habilitar-Plugin($userData) {
    $settings = Join-Path $userData "settings\settings.json"
    if (-not (Test-Path $settings)) {
        Warn "settings.json nao encontrado em $settings - habilite o plugin manualmente."
        return
    }
    $raw = Get-Content $settings -Raw -ErrorAction SilentlyContinue
    if (-not $raw) { Warn "settings.json vazio - nao foi possivel habilitar."; return }

    if ($raw -match '"AutoMissions"\s*:\s*\{\s*"enabled"\s*:\s*true') {
        Ok "AutoMissions ja estava habilitado."
        return
    }
    if ($raw -match '"AutoMissions"\s*:\s*\{') {
        $novo = $raw -replace '("AutoMissions"\s*:\s*\{\s*"enabled"\s*:\s*)false', '${1}true'
        if ($novo -ne $raw) {
            [System.IO.File]::WriteAllText($settings, $novo, [System.Text.UTF8Encoding]::new($false))
            Ok "AutoMissions habilitado nas configuracoes do Vencord."
            return
        }
        Warn "entrada do AutoMissions existe, mas nao foi possivel altera-la."
        return
    }

    $novo = $raw -replace '"plugins"\s*:\s*\{', '"plugins": { "AutoMissions": { "enabled": true },'
    if ($novo -eq $raw) { Warn "nao foi possivel localizar o objeto plugins no settings.json."; return }
    [System.IO.File]::WriteAllText($settings, $novo, [System.Text.UTF8Encoding]::new($false))
    Ok "AutoMissions habilitado nas configuracoes do Vencord."
}

function Desabilitar-Plugin($userData) {
    $settings = Join-Path $userData "settings\settings.json"
    if (-not (Test-Path $settings)) { return }
    $raw = Get-Content $settings -Raw -ErrorAction SilentlyContinue
    if (-not $raw) { return }
    $novo = $raw -replace '("AutoMissions"\s*:\s*\{\s*"enabled"\s*:\s*)true', '${1}false'
    if ($novo -ne $raw) {
        [System.IO.File]::WriteAllText($settings, $novo, [System.Text.UTF8Encoding]::new($false))
        Ok "AutoMissions desabilitado nas configuracoes do Vencord."
    }
}

function Sincronizar-Instalacao($repoDist) {
    $instalacoes = Get-InstalacoesDiscord
    if (-not $instalacoes) {
        Warn "nenhuma instalacao do Discord com Vencord foi encontrada - pulando sincronizacao."
        return
    }
    foreach ($inst in $instalacoes) {
        $destinoDist = $inst.Dist
        Say "Discord detectado: $($inst.Base) / $($inst.App)"
        Say "Destino do Vencord: $destinoDist"
        if (-not (Test-Path $destinoDist)) {
            Warn "diretorio nao existe: $destinoDist"
            continue
        }
        if ((Resolve-Path $destinoDist).Path -eq (Resolve-Path $repoDist).Path) {
            Ok "Destino ja e o proprio repo (dev install) - nada a copiar."
            continue
        }
        $arquivos = @(
            "patcher.js", "patcher.js.LEGAL.txt", "patcher.js.map",
            "preload.js", "preload.js.map",
            "renderer.js", "renderer.css", "renderer.js.LEGAL.txt", "renderer.js.map", "renderer.css.map",
            "vencordDesktopMain.js", "vencordDesktopMain.js.LEGAL.txt", "vencordDesktopMain.js.map",
            "vencordDesktopPreload.js", "vencordDesktopPreload.js.map",
            "vencordDesktopRenderer.js", "vencordDesktopRenderer.css", "vencordDesktopRenderer.js.LEGAL.txt",
            "vencordDesktopRenderer.js.map", "vencordDesktopRenderer.css.map"
        )
        foreach ($arquivo in $arquivos) {
            $origem = Join-Path $repoDist $arquivo
            if (Test-Path $origem) {
                Copy-Item -Force $origem (Join-Path $destinoDist $arquivo)
            }
        }
        Ok "Bundle sincronizado em $destinoDist"
        Habilitar-Plugin $inst.UserData
        $renderer = Join-Path $destinoDist "renderer.js"
        if ((Select-String -Path $renderer -Pattern "AutoMissions" -Quiet)) {
            Ok "Confirmado: AutoMissions esta no renderer.js do Discord."
        } else {
            Warn "AutoMissions NAO apareceu no renderer.js - verifique o build."
        }
    }
}

# --- Bypass do discord_desktop_core ------------------------------------------
# Creditos: https://github.com/Siniatro/discord_index_core_bypass/blob/main/Bypass.md
function Get-CoreDirs {
    $resultados = @()
    $raizes = @("$env:LOCALAPPDATA\Discord", "$env:LOCALAPPDATA\DiscordPTB", "$env:LOCALAPPDATA\DiscordCanary")
    foreach ($raiz in $raizes) {
        if (-not (Test-Path $raiz)) { continue }
        foreach ($app in (Get-ChildItem $raiz -Directory -Filter "app-*" -ErrorAction SilentlyContinue)) {
            $modules = Join-Path $app.FullName "modules"
            if (-not (Test-Path $modules)) { continue }
            foreach ($mod in (Get-ChildItem $modules -Directory -Filter "discord_desktop_core-*" -ErrorAction SilentlyContinue)) {
                $core = Join-Path $mod.FullName "discord_desktop_core"
                if (Test-Path (Join-Path $core "core.asar")) { $resultados += $core }
            }
        }
    }
    return $resultados
}

function Instalar-CoreBypass {
    $dirs = Get-CoreDirs
    if (-not $dirs) { Fail "Nenhuma pasta discord_desktop_core encontrada. Instale o Discord desktop." }
    $anon = Join-Path ([Environment]::GetFolderPath("ApplicationData")) "anon"
    New-Item -ItemType Directory -Force -Path $anon | Out-Null
    Copy-Item -Force (Join-Path $SCRIPT_DIR "core-bypass\anon.js") (Join-Path $anon "anon.js")
    Copy-Item -Force (Join-Path $SCRIPT_DIR "source\base.js") (Join-Path $anon "base.js")
    Ok "Payload copiado para $anon"
    foreach ($d in $dirs) {
        Copy-Item -Force (Join-Path $SCRIPT_DIR "core-bypass\index.js") (Join-Path $d "index.js")
        Ok "Bypass aplicado em $d"
    }
    Warn "Reinicie o Discord completely para carregar o anon.js."
}

function Desinstalar-CoreBypass {
    $dirs = Get-CoreDirs
    foreach ($d in $dirs) {
        Set-Content -Path (Join-Path $d "index.js") -Value "module.exports = require('./core.asar');" -NoNewline
        Ok "index.js original restaurado em $d"
    }
    $anon = Join-Path ([Environment]::GetFolderPath("ApplicationData")) "anon"
    if (Test-Path $anon) {
        Remove-Item -Recurse -Force $anon
        Ok "Pasta anon removida: $anon"
    }
}

# --- Desinstalacao -----------------------------------------------------------
if ($Uninstall) {
    Say "Modo DESINSTALACAO"
    if ($Plataforma -eq "CoreBypass") {
        Desinstalar-CoreBypass
        Ok "Desinstalacao concluida. Reinicie o Discord."
        exit 0
    }
    if (-not (Test-Path $BASE_DIR)) {
        Warn "$Plataforma nao existe em $BASE_DIR. Nada a desinstalar."
        exit 0
    }
    if (-not (Test-Path $DESTINO)) {
        Warn "Plugin nao encontrado em $DESTINO. Nada a remover."
        exit 0
    }

    Say "Removendo $DESTINO ..."
    Remove-Item -Recurse -Force $DESTINO
    Ok "Plugin removido."

    Say "Recompilando $Plataforma para aplicar a remocao..."
    Push-Location $BASE_DIR
    try {
        pnpm build
        if ($LASTEXITCODE -ne 0) { Warn "pnpm build falhou apos a remocao. Verifique manualmente." }
    } finally {
        Pop-Location
    }
    Sincronizar-Instalacao (Join-Path $BASE_DIR "dist")
    foreach ($inst in (Get-InstalacoesDiscord)) { Desabilitar-Plugin $inst.UserData }
    Ok "Desinstalacao concluida. Reinicie o Discord."
    exit 0
}

if ($Plataforma -eq "CoreBypass") {
    Warn "Auto-missoes podem violar os Termos de Servico do Discord. Use por sua conta e risco."
    Instalar-CoreBypass
    Ok "Pronto! Injecao via discord_desktop_core instalada."
    exit 0
}

# --- Avisos antes de instalar ------------------------------------------------
Warn "Auto-missoes podem violar os Termos de Servico do Discord. Use por sua conta e risco."
Warn "Necessario Node.js >= 18 e pnpm. Discord desktop e necessario para PLAY_ON_DESKTOP/STREAM."

Say "Verificando pre-requisitos..."

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "git nao encontrado. Instale o git e tente novamente."
}
Ok "git encontrado."

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { Fail "node nao encontrado. Instale o Node.js 18 ou superior." }

$nodeMajor = [int]((node -p "process.versions.node.split('.')[0]"))
if ($nodeMajor -lt 18) {
    Fail "Node.js $nodeMajor detectado. E necessario Node.js >= 18."
}
Ok "Node.js $(node --version) encontrado."

if (-not (Get-Command pnpm -ErrorAction SilentlyContinue)) {
    Say "pnpm nao encontrado - ativando via corepack..."
    $corepack = Get-Command corepack -ErrorAction SilentlyContinue
    if (-not $corepack) { Fail "corepack nao encontrado. Instale: npm i -g pnpm" }
    corepack enable
    if ($LASTEXITCODE -ne 0) { Fail "Nao foi possivel ativar o corepack." }
    corepack prepare pnpm@latest --activate
}

$pnpmVersao = (pnpm --version)
Ok "pnpm $pnpmVersao encontrado."

# Aviso de versao do pnpm (o Vencord pode pedir uma versao especifica)
$pnpmEsperado = ""
$packageJson = Join-Path $BASE_DIR "package.json"
if (Test-Path $packageJson) {
    $pnpmEsperado = ((Get-Content $packageJson -Raw | ConvertFrom-Json).packageManager)
}
if ($pnpmEsperado -and $pnpmEsperado -notlike "*$pnpmVersao*") {
    Warn "pnpm $pnpmVersao instalado, mas o projeto pede $pnpmEsperado. Use corepack prepare se houver erro."
}

if (-not (Test-Path $BASE_DIR)) {
    Say "Clonando $Plataforma em $BASE_DIR..."
    git clone --depth 1 $REPO_URL $BASE_DIR
    if ($LASTEXITCODE -ne 0) { Fail "Falha ao clonar $Plataforma." }
} else {
    Ok "$Plataforma ja existe em $BASE_DIR."
    TestarEspaco $BASE_DIR 2 | Out-Null
}

if (Test-Path $DESTINO) {
    Warn "Plugin ja instalado em $DESTINO - sera SUBSTITUIDO."
}

Say "Instalando dependencias de $Plataforma..."
Push-Location $BASE_DIR
try {
    pnpm install
    if ($LASTEXITCODE -ne 0) { Fail "pnpm install falhou." }
} finally {
    Pop-Location
}

Say "Copiando plugin para $DESTINO..."
if (Test-Path $DESTINO) { Remove-Item -Recurse -Force $DESTINO }
$destinoPai = Split-Path -Parent $DESTINO
if (-not (Test-Path $destinoPai)) { New-Item -ItemType Directory -Force -Path $destinoPai | Out-Null }
Copy-Item -Recurse -Force (Join-Path $SCRIPT_DIR "autoMissions") $DESTINO
if (-not (Test-Path $DESTINO)) { Fail "Falha ao copiar o plugin." }

if ($Plataforma -eq "BetterCord") {
    Say "Copiando adaptador de console..."
    Copy-Item -Force (Join-Path $SCRIPT_DIR "source\base.js") (Join-Path $BASE_DIR "base.js")
}

Say "Compilando $Plataforma ..."
Push-Location $BASE_DIR
try {
    pnpm build
    if ($LASTEXITCODE -ne 0) { Fail "pnpm build falhou. Veja docs/TROUBLESHOOTING.md." }
} finally {
    Pop-Location
}

# IMPORTANTE: copiar o bundle para onde o Discord realmente le
Sincronizar-Instalacao (Join-Path $BASE_DIR "dist")

Ok "Pronto! Inicie $Plataforma e ative o plugin AutoMissions."
Warn "Reinicie o Discord completely (todos os processos) para carregar o novo bundle."
Warn "Abra o console (Ctrl+Shift+I) e procure por [AutoMissions] para diagnosticar."
