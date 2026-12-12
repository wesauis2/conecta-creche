# Worker Spark: poll notifications (fcmStatus=pending) e envia FCM HTTP v1.
#
# Uso (PowerShell, na raiz do repositorio):
#   .\sh\run-fcm-push-worker.ps1
#   .\sh\run-fcm-push-worker.ps1 -Once
#   .\sh\run-fcm-push-worker.ps1 -Once -DryRun
#   .\sh\run-fcm-push-worker.ps1 -Interval 10
#
# Credenciais/projeto: .env (FIREBASE_PROJECT_ID) + ADC / service account
# (ver guias/implantacao.md secao do worker FCM).

[CmdletBinding()]
param(
    [switch]$Once,
    [switch]$DryRun,
    [int]$Interval = 0,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'
$Root = Resolve-Path (Join-Path $PSScriptRoot '..')
Set-Location $Root

$envPath = Join-Path $Root '.env'
if (Test-Path $envPath) {
    Get-Content $envPath | ForEach-Object {
        $line = $_.Trim()
        if ($line -eq '' -or $line.StartsWith('#')) { return }
        $eq = $line.IndexOf('=')
        if ($eq -lt 1) { return }
        $key = $line.Substring(0, $eq).Trim()
        $value = $line.Substring($eq + 1).Trim()
        if ($value.StartsWith('"') -and $value.EndsWith('"')) {
            $value = $value.Substring(1, $value.Length - 2)
        }
        Set-Item -Path "Env:$key" -Value $value
    }
}

$dartArgs = @('run', 'tool/fcm_push_worker.dart')
if ($Help) { $dartArgs += '--help' }
if ($Once) { $dartArgs += '--once' }
if ($DryRun) { $dartArgs += '--dry-run' }
if ($Interval -gt 0) {
    $dartArgs += '--interval'
    $dartArgs += "$Interval"
}

& dart @dartArgs
exit $LASTEXITCODE
