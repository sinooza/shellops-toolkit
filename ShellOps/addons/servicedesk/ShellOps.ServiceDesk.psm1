# ShellOps optional ServiceDesk Plus v3 read-only API module.
# The API endpoint is supplied by the operator; no tenant URL is embedded.
# Credentials are protected for the current Windows user using DPAPI-backed Export-Clixml.

$script:ShellOpsServiceDeskBaseUrlEnvironmentVariable = 'SHELLOPS_SERVICEDESK_BASE_URL'
$script:ShellOpsServiceDeskCredentialPath = Join-Path $env:LOCALAPPDATA 'ShellOps\servicedesk.cred'

function Get-ShellOpsServiceDeskBaseUrl {
    $baseUrl = [Environment]::GetEnvironmentVariable($script:ShellOpsServiceDeskBaseUrlEnvironmentVariable, 'Process')
    if ([string]::IsNullOrWhiteSpace($baseUrl)) {
        throw "ServiceDesk is not configured. Set $($script:ShellOpsServiceDeskBaseUrlEnvironmentVariable) to your HTTPS API v3 base URL."
    }
    $baseUrl = $baseUrl.Trim().TrimEnd('/')
    $parsedUri = $null
    if (-not [Uri]::TryCreate($baseUrl, [UriKind]::Absolute, [ref]$parsedUri) -or $parsedUri.Scheme -ne 'https') {
        throw "$($script:ShellOpsServiceDeskBaseUrlEnvironmentVariable) must be an absolute HTTPS URL."
    }
    if (-not $baseUrl.EndsWith('/api/v3', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The ServiceDesk API base URL must end in /api/v3.'
    }
    return $baseUrl
}

function Save-ShellOpsServiceDeskCredential {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.Security.SecureString]$SecureKey)
    if ($null -eq $SecureKey -or $SecureKey.Length -eq 0) { throw 'The API key was empty. No credential was saved.' }
    $directory = Split-Path -Parent $script:ShellOpsServiceDeskCredentialPath
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force -ErrorAction Stop | Out-Null
    }
    $credential = [System.Management.Automation.PSCredential]::new('ShellOps-ServiceDesk', $SecureKey)
    $credential | Export-Clixml -LiteralPath $script:ShellOpsServiceDeskCredentialPath -Force -ErrorAction Stop
    return $script:ShellOpsServiceDeskCredentialPath
}

function Remove-ShellOpsServiceDeskCredential {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    param()
    if (-not (Test-Path -LiteralPath $script:ShellOpsServiceDeskCredentialPath -PathType Leaf)) { return $false }
    if ($PSCmdlet.ShouldProcess($script:ShellOpsServiceDeskCredentialPath, 'Delete saved ServiceDesk credential')) {
        Remove-Item -LiteralPath $script:ShellOpsServiceDeskCredentialPath -Force -ErrorAction Stop
        return $true
    }
    return $false
}

function Test-ShellOpsServiceDeskCredentialExists {
    [CmdletBinding()]
    param()
    return (Test-Path -LiteralPath $script:ShellOpsServiceDeskCredentialPath -PathType Leaf)
}

function Get-ShellOpsServiceDeskCredential {
    if (-not (Test-ShellOpsServiceDeskCredentialExists)) {
        throw 'No saved ServiceDesk credential exists. Use the ShellOps credential manager first.'
    }
    try {
        $credential = Import-Clixml -LiteralPath $script:ShellOpsServiceDeskCredentialPath -ErrorAction Stop
        if ($credential -isnot [System.Management.Automation.PSCredential]) { throw 'Stored credential is not a PSCredential.' }
        $key = $credential.GetNetworkCredential().Password
    } catch {
        throw "Could not read the saved credential for this Windows user. Save it again. $($_.Exception.Message)"
    }
    if ([string]::IsNullOrWhiteSpace($key)) { throw 'The saved ServiceDesk API key is empty.' }
    return $key
}

function Get-ShellOpsServiceDeskErrorResponse {
    param($ErrorRecord)
    if ($ErrorRecord.ErrorDetails -and -not [string]::IsNullOrWhiteSpace($ErrorRecord.ErrorDetails.Message)) {
        return $ErrorRecord.ErrorDetails.Message
    }
    $response = $ErrorRecord.Exception.Response
    if ($null -eq $response) { return $null }
    if ($response.Content -and $response.Content.PSObject.Methods['ReadAsStringAsync']) {
        try { return $response.Content.ReadAsStringAsync().GetAwaiter().GetResult() } catch {}
    }
    if ($response.PSObject.Methods['GetResponseStream']) {
        try {
            $stream = $response.GetResponseStream()
            if ($stream) {
                $reader = [System.IO.StreamReader]::new($stream)
                try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
            }
        } catch {}
    }
    return $null
}

function Assert-ShellOpsServiceDeskResponse {
    param($Result, [string]$Operation)
    if ($null -eq $Result) { throw "ServiceDesk returned an empty response during $Operation." }
    $status = $null
    if ($Result.response_status) { $status = [string]$Result.response_status.status }
    if ($status -and $status -ne 'success') {
        $code = $Result.response_status.status_code
        throw "ServiceDesk reported failure during $Operation (status: $status; code: $code)."
    }
}

function Invoke-ShellOpsServiceDeskGet {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [hashtable]$Query,
        [string]$ApiKey
    )
    $key = if (-not [string]::IsNullOrWhiteSpace($ApiKey)) { $ApiKey } else { Get-ShellOpsServiceDeskCredential }
    $headers = @{ Accept='application/vnd.manageengine.sdp.v3+json'; authtoken=$key }
    $baseUrl = Get-ShellOpsServiceDeskBaseUrl
    $uri = "$baseUrl/$($Path.TrimStart('/'))"
    if ($Query -and $Query.Count -gt 0) {
        $pairs = foreach ($name in $Query.Keys) {
            "$([uri]::EscapeDataString([string]$name))=$([uri]::EscapeDataString([string]$Query[$name]))"
        }
        $uri += '?' + ($pairs -join '&')
    }
    try {
        return Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop
    } catch {
        $statusCode = $null
        try { if ($_.Exception.Response.StatusCode) { $statusCode = [int]$_.Exception.Response.StatusCode } } catch {}
        $body = Get-ShellOpsServiceDeskErrorResponse -ErrorRecord $_
        if ($statusCode) {
            if ($body) { throw "ServiceDesk API returned HTTP $statusCode. $body" }
            throw "ServiceDesk API returned HTTP $statusCode without a readable response body."
        }
        if ($body) { throw "ServiceDesk request failed. $body" }
        throw "ServiceDesk request failed: $($_.Exception.Message)"
    }
}

function Test-ShellOpsServiceDeskConnection {
    [CmdletBinding()]
    param([string]$ApiKey)
    $result = Invoke-ShellOpsServiceDeskGet -Path 'requests' -Query @{
        input_data = (@{ list_info = @{ start_index=1; row_count=1 } } | ConvertTo-Json -Depth 5 -Compress)
    } -ApiKey $ApiKey
    Assert-ShellOpsServiceDeskResponse -Result $result -Operation 'connection test'
    if ($null -eq $result.PSObject.Properties['requests']) { throw 'ServiceDesk responded, but the request-list payload was not present.' }
    return $true
}

function Get-ShellOpsServiceDeskRequests {
    [CmdletBinding()]
    param([ValidateRange(1,100000)][int]$StartIndex=1, [ValidateRange(1,100)][int]$RowCount=25)
    $inputData = @{ list_info = @{ start_index=$StartIndex; row_count=$RowCount } } | ConvertTo-Json -Depth 5 -Compress
    $result = Invoke-ShellOpsServiceDeskGet -Path 'requests' -Query @{ input_data=$inputData }
    Assert-ShellOpsServiceDeskResponse -Result $result -Operation 'request listing'
    return $result
}

function Get-ShellOpsServiceDeskRequest {
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidatePattern('^\d+$')][string]$RequestId)
    $result = Invoke-ShellOpsServiceDeskGet -Path "requests/$RequestId"
    Assert-ShellOpsServiceDeskResponse -Result $result -Operation 'request lookup'
    if ($null -eq $result.PSObject.Properties['request']) { throw "ServiceDesk returned no request object for ID $RequestId." }
    return $result
}

Export-ModuleMember -Function Save-ShellOpsServiceDeskCredential, Remove-ShellOpsServiceDeskCredential, Test-ShellOpsServiceDeskCredentialExists, Get-ShellOpsServiceDeskCredential, Test-ShellOpsServiceDeskConnection, Get-ShellOpsServiceDeskRequests, Get-ShellOpsServiceDeskRequest
