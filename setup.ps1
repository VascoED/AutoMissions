# AutoMissions — script de instalação automática (Windows)
# Feito por PyTao — GPL-3.0

$ErrorActionPreference = "Stop"

$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Path
$VENCORD_DIR = if ($env:VENCORD_DIR) { $env:VENCORD_DIR } else { "../Vencord" }

function Say($msg)   { Write-Host $msg -ForegroundColor Yellow }
function Ok($msg)    { Write-Host $msg -ForegroundColor Green }
function Fail($msg)  { Write-Host "❌ Erro: $msg" -ForegroundColor Red; exit 1 }

Say "🔍 Verificando pré-requisitos..."

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "git não encontrado. Instale o git e tente novamente."
}
Ok "✅ git encontrado."

$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { Fail "node não encontrado. Instale o Node.js 18 ou superior." }

$nodeMajor = [int]((node -p 'process.versions.node.split(".")[0]'))
if ($nodeMajor -lt 18) {
    Fail "Node.js $nodeMajor detectado. É necessário Node.js >= 18."
}
Ok "✅ Node.js $(node --version) encontrado."

if (-not (Get-Command pnpm -ErrorAction SilentlyContinue)) {
    Say "📦 pnpm não encontrado — ativando via corepack..."
    $corepack = Get-Command corepack -ErrorAction SilentlyContinue
    if (-not $corepack) { Fail "corepack não encontrado. Instale: npm i -g pnpm" }
    corepack enable
    if ($LASTEXITCODE -ne 0) { Fail "Não foi possível ativar o corepack." }
    corepack prepare pnpm@latest --activate
}
Ok "✅ pnpm $(pnpm --version) encontrado."

if (-not (Test-Path $VENCORD_DIR)) {
    Say "⬇️  Clonando Vencord em $VENCORD_DIR..."
    git clone --depth 1 https://github.com/Vendicated/Vencord.git $VENCORD_DIR
    if ($LASTEXITCODE -ne 0) { Fail "Falha ao clonar o Vencord." }
} else {
    Say "📁 Vencord já existe em $VENCORD_DIR."
}

Say "📦 Instalando dependências do Vencord..."
Push-Location $VENCORD_DIR
try {
    pnpm install
    if ($LASTEXITCODE -ne 0) { Fail "pnpm install falhou." }
} finally {
    Pop-Location
}

$DESTINO = Join-Path $VENCORD_DIR "src/userplugins/autoMissions"
Say "📋 Copiando plugin para $DESTINO..."
if (Test-Path $DESTINO) { Remove-Item -Recurse -Force $DESTINO }
$destinoPai = Split-Path -Parent $DESTINO
if (-not (Test-Path $destinoPai)) { New-Item -ItemType Directory -Force -Path $destinoPai | Out-Null }
Copy-Item -Recurse -Force (Join-Path $SCRIPT_DIR "autoMissions") $DESTINO
if (-not (Test-Path $DESTINO)) { Fail "Falha ao copiar o plugin." }

Say "🔨 Compilando Vencord..."
Push-Location $VENCORD_DIR
try {
    pnpm build
    if ($LASTEXITCODE -ne 0) { Fail "pnpm build falhou. Veja docs/TROUBLESHOOTING.md." }
} finally {
    Pop-Location
}

Ok "✅ Pronto! Inicie o Vencord e ative o plugin AutoMissions."
