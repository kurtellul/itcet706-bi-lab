# Empties the warehouse: drops and recreates the staging, dw and marts schemas.
Set-Location (Join-Path $PSScriptRoot "..")
$a = Read-Host "This deletes ALL tables in staging, dw and marts. Type yes to continue"
if ($a -ne "yes") { Write-Host "Cancelled."; exit 1 }
$sql = "DROP SCHEMA IF EXISTS marts CASCADE; DROP SCHEMA IF EXISTS dw CASCADE; DROP SCHEMA IF EXISTS staging CASCADE; CREATE SCHEMA staging; CREATE SCHEMA dw; CREATE SCHEMA marts;"
docker compose exec -T postgres sh -c "psql -v ON_ERROR_STOP=1 -U `$POSTGRES_USER -d `$POSTGRES_DB -c '$sql'"
Write-Host "Done: staging, dw and marts are empty."
