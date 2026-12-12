# AutoMissions - script de instalacao/desinstalacao automatica (Windows)
# Feito por PyTao - GPL-3.0
#
# Uso:
#   powershell -ExecutionPolicy Bypass -File setup.ps1
#   powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord
#   powershell -ExecutionPolicy Bypass -File setup.ps1 -Uninstall
#   powershell -ExecutionPolicy Bypass -File setup.ps1 -Plataforma BetterCord -Uninstall

param(
    [ValidateSet("Vencord", "BetterCord")]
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
if ($Plataforma -eq "BetterCord") {
    $BASE_DIR = if ($env:BETTERCORD_DIR) { $env:BETTERCORD_DIR } else { "../BetterCord" }
    $REPO_URL = "https://github.com/BetterCord/BetterCord.git"
} else {
    $BASE_DIR = if ($env:VENCORD_DIR) { $env:VENCORD_DIR } else { "../Vencord" }
    $REPO_URL = "https://github.com/Vendicated/Vencord.git"
}
$PASTA_PLUGIN = "src/userplugins/autoMissions"
$DESTINO = Join-Path $BASE_DIR $PASTA_PLUGIN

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

# --- Desinstalacao -----------------------------------------------------------
if ($Uninstall) {
    Say "Modo DESINSTALACAO"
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
    Ok "Desinstalacao concluida. Reinicie o Discord."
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

Ok "Pronto! Inicie $Plataforma e ative o plugin AutoMissions."
Warn "Abra o console (Ctrl+Shift+I) e procure por [AutoMissions] para diagnosticar."
