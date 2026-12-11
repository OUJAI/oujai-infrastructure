$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$envPath = Join-Path $repoRoot ".env"
$secretsDirectory = Join-Path $repoRoot "secrets"

if (-not (Test-Path -LiteralPath $envPath -PathType Leaf)) {
    throw "The infrastructure .env file was not found. Copy .env.example to .env first."
}

New-Item -ItemType Directory -Force -Path $secretsDirectory | Out-Null
$lines = @(Get-Content -LiteralPath $envPath)
$secretMappings = @(
    @{
        SecretKey = "POSTGRES_PASSWORD"
        FileKey = "POSTGRES_PASSWORD_FILE"
        RelativePath = "./secrets/postgres_password.txt"
        FileName = "postgres_password.txt"
    },
    @{
        SecretKey = "APP_DB_PASSWORD"
        FileKey = "APP_DB_PASSWORD_FILE"
        RelativePath = "./secrets/app_db_password.txt"
        FileName = "app_db_password.txt"
    },
    @{
        SecretKey = "JWT_SECRET_KEY"
        FileKey = "JWT_SECRET_FILE"
        RelativePath = "./secrets/jwt_secret_key.txt"
        FileName = "jwt_secret_key.txt"
    }
)

$remainingLines = [System.Collections.Generic.List[string]]::new()
$values = @{}
$filePaths = @{}

foreach ($mapping in $secretMappings) {
    $values[$mapping.SecretKey] = $null
    $filePaths[$mapping.FileKey] = $mapping.RelativePath
}

foreach ($line in $lines) {
    $matchedSecret = $false

    foreach ($mapping in $secretMappings) {
        if ($line -match "^\s*$([regex]::Escape($mapping.SecretKey))\s*=(.*)$") {
            $value = $Matches[1].Trim()
            if ($value.Length -ge 2) {
                if (($value.StartsWith('"') -and $value.EndsWith('"')) -or
                    ($value.StartsWith("'") -and $value.EndsWith("'"))) {
                    $value = $value.Substring(1, $value.Length - 2)
                }
            }
            if (-not [string]::IsNullOrWhiteSpace($value)) {
                $values[$mapping.SecretKey] = $value
            }
            $matchedSecret = $true
            break
        }

        if ($line -match "^\s*$([regex]::Escape($mapping.FileKey))\s*=(.*)$") {
            $existingPath = $Matches[1].Trim().Trim('"').Trim("'")
            if (-not [string]::IsNullOrWhiteSpace($existingPath)) {
                $filePaths[$mapping.FileKey] = $existingPath
            }
            $matchedSecret = $true
            break
        }
    }

    if (-not $matchedSecret) {
        $remainingLines.Add($line)
    }
}

foreach ($mapping in $secretMappings) {
    $secretValue = $values[$mapping.SecretKey]
    $secretPath = Join-Path $repoRoot ($filePaths[$mapping.FileKey] -replace '^\./', '')

    if ($null -ne $secretValue) {
        [System.IO.File]::WriteAllText(
            $secretPath,
            $secretValue,
            [System.Text.UTF8Encoding]::new($false)
        )
    }
    elseif (-not (Test-Path -LiteralPath $secretPath -PathType Leaf)) {
        throw "Missing $($mapping.SecretKey) and its configured secret file. No .env values were changed."
    }

    $remainingLines.Add("$($mapping.FileKey)=$($filePaths[$mapping.FileKey])")
}

$tempPath = "$envPath.tmp"
[System.IO.File]::WriteAllText(
    $tempPath,
    (($remainingLines -join [Environment]::NewLine) + [Environment]::NewLine),
    [System.Text.UTF8Encoding]::new($false)
)
Move-Item -LiteralPath $tempPath -Destination $envPath -Force

Write-Host "Secret migration completed. Values were written to ignored files and were not displayed."
Write-Host "Next run: docker compose config"
