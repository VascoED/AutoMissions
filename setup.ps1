# AutoMissions - script de instalacao automatica (Windows)
# Feito por PyTao - GPL-3.0
# Uso: powershell -ExecutionPolicy Bypass -File setup.ps1 [-Plataforma Vencord|BetterCord]

param(
    [ValidateSet("Vencord", "BetterCord")]
    [string]$Plataforma = "Vencord"
)

$ErrorActionPreference = "Stop"

# Forca UTF-8 na leitura/escrita para evitar problemas com acentos no Windows PowerShell 5.1
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Path

function Say($msg)   { Write-Host $msg -ForegroundColor Yellow }
function Ok($msg)    { Write-Host $msg -ForegroundColor Green }
function Fail($msg)  { Write-Host "ERRO: $msg" -ForegroundColor Red; exit 1 }

# Define o diretorio alvo e a URL conforme a plataforma escolhida
if ($Plataforma -eq "BetterCord") {
    $BASE_DIR = if ($env:BETTERCORD_DIR) { $env:BETTERCORD_DIR } else { "../BetterCord" }
    $REPO_URL = "https://github.com/BetterCord/BetterCord.git"
    $PASTA_PLUGIN = "src/userplugins/autoMissions"
} else {
    $BASE_DIR = if ($env:VENCORD_DIR) { $env:VENCORD_DIR } else { "../Vencord" }
    $REPO_URL = "https://github.com/Vendicated/Vencord.git"
    $PASTA_PLUGIN = "src/userplugins/autoMissions"
}

Say "Plataforma selecionada: $Plataforma"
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
Ok "pnpm $(pnpm --version) encontrado."

if (-not (Test-Path $BASE_DIR)) {
    Say "Clonando $Plataforma em $BASE_DIR..."
    git clone --depth 1 $REPO_URL $BASE_DIR
    if ($LASTEXITCODE -ne 0) { Fail "Falha ao clonar $Plataforma." }
} else {
    Say "$Plataforma ja existe em $BASE_DIR."
}

Say "Instalando dependencias de $Plataforma..."
Push-Location $BASE_DIR
try {
    pnpm install
    if ($LASTEXITCODE -ne 0) { Fail "pnpm install falhou." }
} finally {
    Pop-Location
}

$DESTINO = Join-Path $BASE_DIR $PASTA_PLUGIN
Say "Copiando plugin para $DESTINO..."
if (Test-Path $DESTINO) { Remove-Item -Recurse -Force $DESTINO }
$destinoPai = Split-Path -Parent $DESTINO
if (-not (Test-Path $destinoPai)) { New-Item -ItemType Directory -Force -Path $destinoPai | Out-Null }
Copy-Item -Recurse -Force (Join-Path $SCRIPT_DIR "autoMissions") $DESTINO
if (-not (Test-Path $DESTINO)) { Fail "Falha ao copiar o plugin." }

# BetterCord tambem precisa do adaptador de console (source/base.js) disponibilizado
if ($Plataforma -eq "BetterCord") {
    Say "Copiando adaptador de console para docs/source..."
    Copy-Item -Force (Join-Path $SCRIPT_DIR "source\base.js") (Join-Path $BASE_DIR "base.js")
}

Say "Compilando $Plataforma..."
Push-Location $BASE_DIR
try {
    pnpm build
    if ($LASTEXITCODE -ne 0) { Fail "pnpm build falhou. Veja docs/TROUBLESHOOTING.md." }
} finally {
    Pop-Location
}

Ok "Pronto! Inicie $Plataforma e ative o plugin AutoMissions."
