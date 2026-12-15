# Bouwt NovaOS op Windows met Docker Desktop. De ISO komt in de map uit\.
# Starten: rechtsklik > Uitvoeren met PowerShell, of:  powershell -ExecutionPolicy Bypass -File bouw.ps1
Set-Location $PSScriptRoot
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker Desktop is niet gevonden. Installeer het via https://www.docker.com/products/docker-desktop/ en start dit script opnieuw."
    Read-Host "Druk op Enter"; exit 1
}
docker info 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { Write-Host "Start eerst Docker Desktop en wacht tot het draait."; Read-Host "Druk op Enter"; exit 1 }
New-Item -ItemType Directory -Force uit | Out-Null
docker run --rm --privileged -v "${PWD}:/src:ro" -v "${PWD}\uit:/uit" docker.io/library/archlinux:base-devel bash /src/ci/build-inside.sh /src /uit
if ($LASTEXITCODE -eq 0) { Write-Host "Klaar. De ISO staat in: $PWD\uit" } else { Write-Host "De bouw is mislukt. Bewaar de tekst hierboven." }
Read-Host "Druk op Enter"
