# ==== Project root (adjust if your path differs) ====
$ProjectRoot = "C:\Agentic_MSTOCK_QT6"
$ComposeFile = Join-Path $ProjectRoot "docker\docker-compose.yml"
$EnvFile     = Join-Path $ProjectRoot ".env"

# ==== Helper: ensure you're in project root ====
function _cdroot {
    if ($PWD.Path -ne $ProjectRoot) {
        Set-Location $ProjectRoot
    }
}

# ==== Compose shortcuts ====

function dcb {  # build
    _cdroot
    docker compose -f $ComposeFile --env-file $EnvFile build
}

function dcu {  # up -d
    _cdroot
    docker compose -f $ComposeFile --env-file $EnvFile up -d
}

function dcd {  # down
    _cdroot
    docker compose -f $ComposeFile --env-file $EnvFile down
}

function dcps { # ps
    _cdroot
    docker compose -f $ComposeFile --env-file $EnvFile ps
}

function dcl {  # logs api (default)
    param([int]$Tail = 100)
    _cdroot
    docker compose -f $ComposeFile --env-file $EnvFile logs api --tail $Tail
}

function dclg { # logs for any service
    param(
        [Parameter(Mandatory = $true)][string]$Service,
        [int]$Tail = 200
    )
    _cdroot
    docker compose -f $ComposeFile --env-file $EnvFile logs $Service --tail $Tail
}

# Optional: images, prune
function dcls { docker images }
function dcprune { docker system prune -f }

# Optional: helper to open compose in Notepad
function dcedit { notepad $ComposeFile }

# ==== Convenience: load project venv in current shell ====
function venv {
    _cdroot
    & "$ProjectRoot\.venv\Scripts\activate.ps1"
}

# ==== Health check for all containers ====
function dchealth {
    _cdroot
    Write-Host "=== Checking container health ===" -ForegroundColor Cyan

    $containers = docker compose -f $ComposeFile --env-file $EnvFile ps --format json | ConvertFrom-Json

    foreach ($c in $containers) {
        $name   = $c.Name
        $state  = $c.State
        $health = $c.Health

        if ($health -eq "healthy") {
            Write-Host "$name : Healthy ✅ (State: $state)" -ForegroundColor Green
        }
        elseif ($health -eq "starting") {
            Write-Host "$name : Starting ⏳ (State: $state)" -ForegroundColor Yellow
        }
        elseif ($health -eq "unhealthy") {
            Write-Host "$name : Unhealthy ❌ (State: $state)" -ForegroundColor Red
        }
        else {
            Write-Host "$name : $state" -ForegroundColor Magenta
        }
    }
}
