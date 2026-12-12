# Auto Missions — instalador ONLINE (Windows)
# Feito por PyTao — https://github.com/VascoED/AutoMissions
#
# UM COMANDO:
#   powershell -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/VascoED/AutoMissions/main/install.ps1 | iex"
#
# Baixa o repositorio, mostra o menu (Instalar / Atualizar / Desinstalar),
# pede a plataforma e delega para o setup.ps1 correspondente.

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$REPO_URL = "https://github.com/VascoED/AutoMissions.git"
$ZIP_URL  = "https://github.com/VascoED/AutoMissions/archive/refs/heads/main.zip"
$PASTA    = Join-Path $env:TEMP "AutoMissions-online"

function Say($msg)  { Write-Host $msg -ForegroundColor Yellow }
function Ok($msg)   { Write-Host $msg -ForegroundColor Green }
function Fail($msg) { Write-Host "ERRO: $msg" -ForegroundColor Red; exit 1 }

function Baixar-Repo {
    Say "Baixando Auto Missions..."
    if (Test-Path $PASTA) { Remove-Item -Recurse -Force $PASTA }
    if (Get-Command git -ErrorAction SilentlyContinue) {
        git clone --depth 1 $REPO_URL $PASTA
        if ($LASTEXITCODE -ne 0) { Fail "git clone falhou." }
    } else {
        Say "git ausente - baixando ZIP..."
        $zip = Join-Path $env:TEMP "AutoMissions-online.zip"
        Invoke-WebRequest -Uri $ZIP_URL -OutFile $zip
        Expand-Archive -Force -Path $zip -DestinationPath $env:TEMP
        $extraido = Get-ChildItem $env:TEMP -Directory -Filter "AutoMissions-*" |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $extraido) { Fail "Falha ao extrair o ZIP." }
        Move-Item -Force $extraido.FullName $PASTA
        Remove-Item -Force $zip -ErrorAction SilentlyContinue
    }
    if (-not (Test-Path (Join-Path $PASTA "setup.ps1"))) { Fail "setup.ps1 nao encontrado no download." }
    Ok "Repositorio pronto em $PASTA"
}

function Atualizar-Repo {
    if (Test-Path (Join-Path $PASTA ".git")) {
        Say "Atualizando repositorio..."
        git -C $PASTA pull --ff-only
        if ($LASTEXITCODE -ne 0) { Warn "git pull falhou - baixando novamente."; Baixar-Repo }
    } else {
        Baixar-Repo
    }
}
function Warn($msg) { Write-Host "AVISO: $msg" -ForegroundColor DarkYellow }

# --- Menu de acao -------------------------------------------------------------
Write-Host ""
Write-Host "=== Auto Missions — instalador online ===" -ForegroundColor Cyan
Write-Host "  1) Instalar"
Write-Host "  2) Atualizar"
Write-Host "  3) Desinstalar"
Write-Host "  0) Sair"
$acao = (Read-Host "Escolha uma opcao").Trim()

if ($acao -eq "0") { Say "Saindo."; exit 0 }
if ($acao -notin @("1", "2", "3")) { Fail "Opcao invalida: $acao" }

# --- Menu de plataforma -------------------------------------------------------
Write-Host ""
Write-Host "=== Plataforma ===" -ForegroundColor Cyan
Write-Host "  1) Vencord"
Write-Host "  2) BetterCord"
Write-Host "  3) Bypass no discord_desktop_core (injecao)"
$platOp = (Read-Host "Escolha uma opcao").Trim()

switch ($platOp) {
    "1" { $plataforma = "Vencord" }
    "2" { $plataforma = "BetterCord" }
    "3" { $plataforma = "CoreBypass" }
    default { Fail "Opcao invalida: $platOp" }
}

switch ($acao) {
    "1" { Baixar-Repo }
    "2" { Atualizar-Repo }
    "3" {
        if (-not (Test-Path (Join-Path $PASTA "setup.ps1"))) { Baixar-Repo }
    }
}

$setup = Join-Path $PASTA "setup.ps1"
if ($acao -eq "3") {
    & $setup -Plataforma $plataforma -Uninstall
} else {
    & $setup -Plataforma $plataforma
}
