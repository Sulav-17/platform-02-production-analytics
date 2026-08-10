$ErrorActionPreference = "Stop"

$container = "production-analytics-postgres"
$outputDir = Join-Path $PSScriptRoot "..\data\redshift_stage"
$outputDir = [System.IO.Path]::GetFullPath($outputDir)

New-Item -ItemType Directory -Force $outputDir | Out-Null

$tables = @(
    "energy_demand_hourly",
    "weather_hourly",
    "ingestion_runs"
)

foreach ($table in $tables) {
    Write-Host "Exporting $table..."

    docker exec `
        -e PGPASSWORD=energy_password `
        $container `
        psql `
        -U energy_user `
        -d ontario_energy `
        -c "\copy public.$table TO '/tmp/$table.csv' WITH (FORMAT csv, HEADER true)"

    if ($LASTEXITCODE -ne 0) {
        throw "PostgreSQL export failed for $table"
    }

    docker cp `
        "${container}:/tmp/$table.csv" `
        "$outputDir\$table.csv"

    if ($LASTEXITCODE -ne 0) {
        throw "docker cp failed for $table"
    }
}

Write-Host ""
Write-Host "Redshift staging exports created:"
Get-ChildItem $outputDir -Filter "*.csv"
