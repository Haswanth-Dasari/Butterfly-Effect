<#
 Applies pending SQL migrations in db/migrations/*.sql in version order.
   $env:PGPASSWORD = "your_postgres_password"
   powershell -ExecutionPolicy Bypass -File scripts/migrate.ps1
#>
[CmdletBinding()]
param(
    [string]$Database = "butterfly",
    [string]$User = "postgres",
    [string]$HostName = $(if ($env:PGHOST) { $env:PGHOST } else { "localhost" }),
    [int]$Port = $(if ($env:PGPORT) { [int]$env:PGPORT } else { 5432 })
)
$ErrorActionPreference = "Continue"
if ([string]::IsNullOrWhiteSpace($env:PGPASSWORD)) { throw "Set `$env:PGPASSWORD first." }
$root = Resolve-Path (Join-Path $PSScriptRoot "..")
Push-Location $root
try {
    & psql -X -q -v ON_ERROR_STOP=1 -h $HostName -p $Port -U $User -d $Database -f db/schema/09_migrations.sql | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Failed to ensure schema_migrations table." }

    $files = Get-ChildItem "db/migrations/*.sql" -ErrorAction SilentlyContinue | Sort-Object Name
    $applied = 0
    foreach ($f in $files) {
        $version = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
        $desc = ($version -replace '^\d+_', '') -replace '_', ' '
        $hash = (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower()

        $existing = & psql -X -t -A -h $HostName -p $Port -U $User -d $Database -c "SELECT checksum FROM schema_migrations WHERE version = '$version'"
        if ($LASTEXITCODE -ne 0) { throw "Failed querying schema_migrations." }

        if (-not [string]::IsNullOrWhiteSpace($existing)) {
            if ($existing.Trim() -ne $hash) {
                throw "Checksum mismatch for already-applied migration $version ($($existing.Trim()) != $hash)"
            }
            continue
        }

        Write-Host "Applying migration $version ..."
        & psql -X -q --single-transaction -v ON_ERROR_STOP=1 -h $HostName -p $Port -U $User -d $Database -f $f.FullName
        if ($LASTEXITCODE -ne 0) { throw "Migration $version failed." }

        & psql -X -q -v ON_ERROR_STOP=1 -h $HostName -p $Port -U $User -d $Database -c "SELECT record_migration('$version', '$desc', '$hash')" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Failed recording migration $version." }
        $applied++
    }
    Write-Host "Migrations up to date ($applied newly applied)."
} finally { Pop-Location }
