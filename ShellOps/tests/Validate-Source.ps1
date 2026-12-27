$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$application = Join-Path $root 'src/ShellOps.ps1'
$module = Join-Path $root 'addons/servicedesk/ShellOps.ServiceDesk.psm1'
$required = @($application,$module,(Join-Path $root 'README.md'),(Join-Path $root 'docs/TESTING.md'),(Join-Path $root 'Launch-ShellOps.cmd'))
foreach ($path in $required) { if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required file missing: $path" } }
foreach ($path in @($application,$module)) {
  $tokens=$null; $errors=$null
  [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
  if ($errors.Count -gt 0) { $details=($errors | ForEach-Object { "line $($_.Extent.StartLineNumber): $($_.Message)" }) -join [Environment]::NewLine; throw ("PowerShell parse errors in {0}`n{1}" -f $path,$details) }
}
$appText=Get-Content -LiteralPath $application -Raw; $moduleText=Get-Content -LiteralPath $module -Raw; $combined=$appText+"`n"+$moduleText
$legacyProduct = 'Zar' + 'Desk'
$legacyOrganization = 'Zar' + 'Holding'
$legacyHost = 'support.' + $legacyOrganization.ToLowerInvariant() + '.com'
if ($combined -match ('(?i){0}|{1}|{2}' -f [regex]::Escape($legacyProduct), [regex]::Escape($legacyOrganization), [regex]::Escape($legacyHost))) { throw 'Legacy product or organization-specific branding/endpoint remains in source.' }
if ($appText -notmatch 'ShellOpsNativeWindowV2' -or $appText -notmatch 'ShellOpsCueBannerV2') { throw 'Expected ShellOps-native helper types were not found.' }
if ($appText -notmatch 'ShellOps\.ServiceDesk\.psm1') { throw 'Application does not reference the packaged ServiceDesk module.' }
if ($moduleText -notmatch 'SHELLOPS_SERVICEDESK_BASE_URL' -or $moduleText -notmatch 'Method Get') { throw 'ServiceDesk module must use configurable endpoint and GET-only requests.' }
Write-Host 'ShellOps static source validation passed.' -ForegroundColor Green

$functions = @(
    'Save-ShellOpsServiceDeskCredential',
    'Remove-ShellOpsServiceDeskCredential',
    'Test-ShellOpsServiceDeskCredentialExists',
    'Get-ShellOpsServiceDeskCredential',
    'Test-ShellOpsServiceDeskConnection',
    'Get-ShellOpsServiceDeskRequests',
    'Get-ShellOpsServiceDeskRequest'
)
foreach ($functionName in $functions) {
    if ($moduleText -notmatch ("(?im)^function\s+{0}\b" -f [regex]::Escape($functionName))) {
        throw "Required ServiceDesk function missing: $functionName"
    }
}
