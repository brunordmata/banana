# ══════════════════════════════════════════════════════════════════════════════
# BANANA INSTALLER - BOOTSTRAP VIA CHOCOLATEY
# ══════════════════════════════════════════════════════════════════════════════
# 
# COMANDO PARA WIN+R:
# powershell -c "irm https://raw.githubusercontent.com/SEU-USUARIO/banana/main/install.ps1 | iex"
#
# ══════════════════════════════════════════════════════════════════════════════

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# ══════════════════════════════════════════════════════════════════════════════
# CONFIGURAÇÃO - ALTERE AQUI!
# ══════════════════════════════════════════════════════════════════════════════
$Config = @{
    # URL do pacote .nupkg no GitHub Releases
    PackageUrl = "https://github.com/SEU-USUARIO/banana/releases/download/v7.3.0/banana.7.3.0.nupkg"
    
    # Nome do pacote
    PackageName = "banana"
    
    # Versão
    Version = "7.3.0"
}

# ══════════════════════════════════════════════════════════════════════════════
# BANNER
# ══════════════════════════════════════════════════════════════════════════════
Clear-Host
Write-Host ""
Write-Host "  ____                                  " -ForegroundColor Yellow
Write-Host " |  _ \  __ _ _ __   __ _ _ __   __ _  " -ForegroundColor Yellow
Write-Host " | |_) |/ _`` | '_ \ / _`` | '_ \ / _`` | " -ForegroundColor Yellow
Write-Host " |  __/| (_| | | | | (_| | | | | (_| | " -ForegroundColor Yellow
Write-Host " |_|   \__,_|_| |_|\__,_|_| |_|\__,_| " -ForegroundColor Yellow
Write-Host ""
Write-Host " Instalador Chocolatey v$($Config.Version)" -ForegroundColor Cyan
Write-Host ""

# ══════════════════════════════════════════════════════════════════════════════
# VERIFICAR/ELEVAR ADMIN
# ══════════════════════════════════════════════════════════════════════════════
function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    Write-Host "[!] Elevando para Administrador..." -ForegroundColor Yellow
    $scriptUrl = $MyInvocation.MyCommand.Definition
    if ($scriptUrl -match "^http") {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm '$scriptUrl' | iex`""
    } else {
        Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$scriptUrl`""
    }
    exit
}

# ══════════════════════════════════════════════════════════════════════════════
# INSTALAR CHOCOLATEY (se necessário)
# ══════════════════════════════════════════════════════════════════════════════
function Install-Chocolatey {
    if (Get-Command choco -ErrorAction SilentlyContinue) {
        Write-Host "[OK] Chocolatey ja instalado" -ForegroundColor Green
        return $true
    }
    
    Write-Host "[*] Instalando Chocolatey..." -ForegroundColor Cyan
    
    try {
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        
        # Atualizar PATH na sessão atual
        $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
        
        Write-Host "[OK] Chocolatey instalado!" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "[X] Erro ao instalar Chocolatey: $_" -ForegroundColor Red
        return $false
    }
}

# ══════════════════════════════════════════════════════════════════════════════
# BAIXAR E INSTALAR PACOTE
# ══════════════════════════════════════════════════════════════════════════════
function Install-BananaPackage {
    $tempDir = Join-Path $env:TEMP "banana-install"
    $nupkgPath = Join-Path $tempDir "$($Config.PackageName).$($Config.Version).nupkg"
    
    # Criar pasta temp
    if (-not (Test-Path $tempDir)) {
        New-Item -Path $tempDir -ItemType Directory -Force | Out-Null
    }
    
    # Baixar pacote
    Write-Host "[*] Baixando pacote..." -ForegroundColor Cyan
    try {
        Invoke-WebRequest -Uri $Config.PackageUrl -OutFile $nupkgPath -UseBasicParsing
        Write-Host "[OK] Pacote baixado" -ForegroundColor Green
    } catch {
        Write-Host "[X] Erro ao baixar: $_" -ForegroundColor Red
        return $false
    }
    
    # Instalar via Chocolatey
    Write-Host "[*] Instalando pacote via Chocolatey..." -ForegroundColor Cyan
    try {
        # Usar o diretório temp como source
        & choco install $Config.PackageName -s $tempDir -y --force
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] Pacote instalado!" -ForegroundColor Green
            return $true
        } else {
            Write-Host "[X] Erro na instalacao (codigo: $LASTEXITCODE)" -ForegroundColor Red
            return $false
        }
    } catch {
        Write-Host "[X] Erro: $_" -ForegroundColor Red
        return $false
    } finally {
        # Limpar temp
        Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ══════════════════════════════════════════════════════════════════════════════
# EXECUÇÃO PRINCIPAL
# ══════════════════════════════════════════════════════════════════════════════
try {
    # Passo 1: Chocolatey
    if (-not (Install-Chocolatey)) {
        throw "Falha ao instalar Chocolatey"
    }
    
    # Passo 2: Pacote Banana
    if (-not (Install-BananaPackage)) {
        throw "Falha ao instalar pacote Banana"
    }
    
    # Sucesso!
    Write-Host ""
    Write-Host "════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "   INSTALACAO CONCLUIDA!" -ForegroundColor Green
    Write-Host "════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Como usar:" -ForegroundColor Yellow
    Write-Host "   Win+R > banana > Enter" -ForegroundColor White
    Write-Host ""
    Write-Host " Comandos:" -ForegroundColor Yellow
    Write-Host "   banana              Conectar ao servidor" -ForegroundColor White
    Write-Host "   banana -h           Ver ajuda" -ForegroundColor White
    Write-Host "   choco uninstall banana  Desinstalar" -ForegroundColor White
    Write-Host ""
    
} catch {
    Write-Host ""
    Write-Host "[X] ERRO: $_" -ForegroundColor Red
    Write-Host ""
}

Write-Host "Pressione qualquer tecla para fechar..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
