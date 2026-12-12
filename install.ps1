# Auto Missions - instalador ONLINE (Windows)
# Feito por PyTao - https://github.com/VascoED/AutoMissions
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

# --- Verificar/instalar Node.js ----------------------------------------------
function Testar-Node {
    $node = Get-Command node -ErrorAction SilentlyContinue
    if (-not $node) { return $false }
    try {
        # `node --version` e mais robusto que `node -p` (aspas variam entre
        # PowerShell 5.1 e 7). Ex.: "v24.21.0" -> 24.
        $versao = (& node --version 2>$null | Out-String).Trim()
        if ($versao -match 'v?(\d+)\.') {
            return ([int]$Matches[1] -ge 18)
        }
        return $false
    } catch {
        return $false
    }
}

function Instalar-Node {
    Say "Node.js nao encontrado (ou versao < 18)."
    $resposta = (Read-Host "Deseja instalar o Node.js agora? [S/n]").Trim()
    if ($resposta -and $resposta -match '^[nN]') {
        Warn "Instalacao do Node.js pulada. O setup pode falhar sem Node >= 18."
        return
    }

    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if ($winget) {
        Say "Instalando Node.js LTS via winget..."
        winget install --id OpenJS.NodeJS.LTS --exact --accept-source-agreements --accept-package-agreements
        if ($LASTEXITCODE -ne 0) { Warn "winget falhou - tentando chocolatey..." }
        else { Ok "Node.js instalado via winget."; return }
    }

    $choco = Get-Command choco -ErrorAction SilentlyContinue
    if ($choco) {
        Say "Instalando Node.js LTS via chocolatey..."
        choco install nodejs-lts -y
        if ($LASTEXITCODE -eq 0) { Ok "Node.js instalado via chocolatey."; return }
    }

    Say "Baixando instalador MSI do Node.js LTS..."
    $msi = Join-Path $env:TEMP "node-lts.msi"
    Invoke-WebRequest -Uri "https://nodejs.org/dist/latest-v22.x/node-v22.14.0-x64.msi" -OutFile $msi
    Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$msi`" /quiet /norestart" -Wait
    Remove-Item -Force $msi -ErrorAction SilentlyContinue
    Ok "Instalador do Node.js concluido. Reinicie o terminal se node nao for encontrado."
}

# --- Menu de acao -------------------------------------------------------------
Write-Host ""
Write-Host "=== Auto Missions - instalador online ===" -ForegroundColor Cyan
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

# Node so e necessario para Vencord/BetterCord (o CoreBypass e puro JS do core).
if ($plataforma -ne "CoreBypass" -and -not (Testar-Node)) { Instalar-Node }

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
