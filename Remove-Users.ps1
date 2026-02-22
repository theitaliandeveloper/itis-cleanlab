<#
.SYNOPSIS
    Script per pulire i PC dell'ITIS da tutti gli utenti.

.DESCRIPTION
    Lo script rimuove gli account utente locali e le cartelle in C:\Users,
    escludendo gli utenti di sistema e quelli specificati nella whitelist.

.NOTES
    Eseguire come Amministratore.

.OUTPUTS
    Lo script stila una lista di utenti da non cancellare e viene stampata.
    Successivamente, viene stampata la lista degli utenti da eliminare.
    Una volta ricevuta conferma, lo script elimina gli utenti riportando anche se l'eliminazione è andata a buon fine.

.LINK
    Sorgente: https://git.vichingo455.qzz.io/emmev-code/itis-cleanlab
#>

# ---------------------------------------------------------------
# UAC - Richiedi i privilegi d'amministratore
# ---------------------------------------------------------------
$currentIdentity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($currentIdentity)

if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "Lo script richiede privilegi amministrativi!" -ForegroundColor Yellow
    Write-Host "Riavvio dello script con privilegi di amministratore..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

# ---------------------------------------------------------------
# WHITELIST - Utenti da NON eliminare
# ---------------------------------------------------------------
$Whitelist = @(
    "Administrator",
    "Guest",
    "Default",
    "Pubblica",
    "Public",           # alias inglese di "Pubblica"
    "DefaultAccount",
    "WDAGUtilityAccount",
    "Ospite", # Ospite (utente locale)
    "Setup", # Setup (utente locale)
    "gaia" # Account necessario per autenticazione Google
)

# ---------------------------------------------------------------
# FUNZIONI
# ---------------------------------------------------------------

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "OK"      { "Green"  }
        "WARN"    { "Yellow" }
        "ERROR"   { "Red"    }
        default   { "Cyan"   }
    }
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $color
}

# ---------------------------------------------------------------
# MAIN
# ---------------------------------------------------------------

Write-Log "=== Inizio procedura di rimozione utenti ===" "INFO"
Write-Log "Utenti protetti: $($Whitelist -join ', ')" "INFO"
Write-Host ""

# Recupera tutti gli utenti locali
$AllUsers = Get-LocalUser

$UsersToDelete = $AllUsers | Where-Object {
    $_.Name -notin $Whitelist
}

if ($UsersToDelete.Count -eq 0) {
    Write-Log "Nessun utente da eliminare trovato." "WARN"
    exit 0
}

Write-Log "Utenti da eliminare: $($UsersToDelete.Count)" "WARN"
foreach ($u in $UsersToDelete) {
    Write-Host "  - $($u.Name)" -ForegroundColor Yellow
}
Write-Host ""

# Conferma interattiva
$confirm = Read-Host "Vuoi procedere con l'eliminazione? (S/N)"
if ($confirm -notmatch "^[Ss]$") {
    Write-Log "Operazione annullata dall'utente." "WARN"
    exit 0
}

Write-Host ""

foreach ($User in $UsersToDelete) {
    $Username = $User.Name
    Write-Log "Elaborazione utente: $Username" "INFO"

    # 1. Elimina l'account utente
    try {
        Remove-LocalUser -Name $Username -ErrorAction Stop
        Write-Log "Account '$Username' eliminato." "OK"
    }
    catch {
        Write-Log "Impossibile eliminare l'account '$Username': $_" "ERROR"
    }

    # 2. Cerca ed elimina la cartella profilo
    $ProfilePath = "C:\Users\$Username"
    if (Test-Path $ProfilePath) {
        try {
            Remove-Item -Path $ProfilePath -Recurse -Force -ErrorAction Stop
            Write-Log "Cartella '$ProfilePath' eliminata." "OK"
        }
        catch {
            Write-Log "Impossibile eliminare la cartella '$ProfilePath': $_" "ERROR"
            Write-Log "Provo con robocopy (cartella vuota) + rmdir..." "WARN"
            try {
                # Trick: svuota con robocopy poi rimuovi
                $emptyDir = Join-Path $env:TEMP "EmptyDir_$(Get-Random)"
                New-Item -ItemType Directory -Path $emptyDir -Force | Out-Null
                robocopy $emptyDir $ProfilePath /MIR /NFL /NDL /NJH /NJS | Out-Null
                Remove-Item -Path $emptyDir -Force
                Remove-Item -Path $ProfilePath -Recurse -Force -ErrorAction Stop
                Write-Log "Cartella '$ProfilePath' eliminata con metodo alternativo." "OK"
            }
            catch {
                Write-Log "Fallito anche il metodo alternativo per '$ProfilePath': $_" "ERROR"
            }
        }
    }
    else {
        Write-Log "Nessuna cartella profilo trovata per '$Username'." "INFO"
    }

    Write-Host ""
}

Write-Log "=== Procedura completata ===" "INFO"
