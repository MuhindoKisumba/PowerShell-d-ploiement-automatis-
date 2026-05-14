############################################################
# DEPLOIEMENT AUTOMATISE
# PostgreSQL + API + R + Kafka + Grafana
############################################################

param(
    [string]$ProjectPath = "C:\epidemiologie",
    [string]$ComposeFile = "docker-compose.yml"
)

############################################################
# CONFIG
############################################################

$ErrorActionPreference = "Stop"

$Containers = @(
    "postgres_epi",
    "api_epi",
    "r_dashboard_epi",
    "zookeeper_epi",
    "kafka_epi",
    "grafana_epi"
)

############################################################
# LOGGING
############################################################

function Write-Info {
    param([string]$msg)
    Write-Host "[INFO] $msg" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$msg)
    Write-Host "[SUCCESS] $msg" -ForegroundColor Green
}

function Write-Alert {
    param([string]$msg)
    Write-Host "[ALERT] $msg" -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$msg)
    Write-Host "[ERROR] $msg" -ForegroundColor Red
}

############################################################
# CHECK DOCKER
############################################################

function Test-Docker {

    Write-Info "Verification Docker..."

    try {
        docker --version | Out-Null
        Write-Success "Docker OK"
    }
    catch {
        Write-Fail "Docker non installe"
        exit
    }
}

############################################################
# CHECK COMPOSE
############################################################

function Test-Compose {

    Write-Info "Verification Docker Compose..."

    try {
        docker compose version | Out-Null
        Write-Success "Docker Compose OK"
    }
    catch {
        Write-Fail "Docker Compose absent"
        exit
    }
}

############################################################
# BUILD
############################################################

function Build-System {

    Write-Info "Build system..."

    Set-Location $ProjectPath

    docker compose -f $ComposeFile build

    if($LASTEXITCODE -eq 0){
        Write-Success "Build termine"
    }
    else{
        Write-Fail "Erreur build"
        exit
    }
}

############################################################
# START
############################################################

function Start-System {

    Write-Info "Demarrage..."

    docker compose -f $ComposeFile up -d

    Start-Sleep -Seconds 20

    Write-Success "Services demarres"
}

############################################################
# HEALTH CHECK
############################################################

function Test-Containers {

    Write-Info "Verification containers..."

    foreach($container in $Containers){

        $status = docker inspect -f '{{.State.Running}}' $container 2>$null

        if($status -eq "true"){
            Write-Success "$container RUNNING"
        }
        else{
            Write-Alert "$container DOWN"
        }
    }
}

############################################################
# API TEST
############################################################

function Test-API {

    Write-Info "Test API..."

    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8000/" -UseBasicParsing

        if($response.StatusCode -eq 200){
            Write-Success "API OK"
        }
    }
    catch {
        Write-Fail "API inaccessible"
    }
}

############################################################
# DASHBOARD TEST
############################################################

function Test-Dashboard {

    Write-Info "Test Dashboard R..."

    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3838" -UseBasicParsing

        if($response.StatusCode -eq 200){
            Write-Success "Dashboard OK"
        }
    }
    catch {
        Write-Fail "Dashboard inaccessible"
    }
}

############################################################
# GRAFANA TEST
############################################################

function Test-Grafana {

    Write-Info "Test Grafana..."

    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3000" -UseBasicParsing

        if($response.StatusCode -eq 200){
            Write-Success "Grafana OK"
        }
    }
    catch {
        Write-Fail "Grafana inaccessible"
    }
}

############################################################
# EXPORT LOGS
############################################################

function Export-Logs {

    Write-Info "Export logs..."

    docker compose logs > deploy_logs.txt

    Write-Success "Logs exportes"
}

############################################################
# RESTART
############################################################

function Restart-System {

    Write-Info "Restart..."

    docker compose restart

    Write-Success "Restart termine"
}

############################################################
# STOP
############################################################

function Stop-System {

    Write-Info "Arret..."

    docker compose down

    Write-Success "Systeme arrete"
}

############################################################
# MAIN
############################################################

Write-Host ""
Write-Host "========================================="
Write-Host " DEPLOIEMENT SYSTEME EPIDEMIOLOGIQUE "
Write-Host "========================================="
Write-Host ""

Test-Docker
Test-Compose
Build-System
Start-System
Test-Containers
Test-API
Test-Dashboard
Test-Grafana
Export-Logs

Write-Host ""
Write-Success "DEPLOIEMENT COMPLET"
Write-Host ""
Write-Host "API       : http://localhost:8000"
Write-Host "Dashboard : http://localhost:3838"
Write-Host "Grafana   : http://localhost:3000"
Write-Host ""

############################################################
# COMMANDES
############################################################
# .\deploy.ps1
# Restart-System
# Stop-System
############################################################