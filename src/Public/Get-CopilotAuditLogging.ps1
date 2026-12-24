function Get-CopilotAuditLogging {
    <#
    .SYNOPSIS
        Checks whether the unified audit log is recording.

    .DESCRIPTION
        Reads UnifiedAuditLogIngestionEnabled from Exchange Online. Copilot interactions are written
        to the unified audit log, and nothing is recorded while it is off.

        Connect with Connect-ExchangeOnline, from the ExchangeOnlineManagement module, first. Without
        that connection the result is Unknown. Security & Compliance PowerShell is not a substitute,
        because it always reports the setting as False.

    .PARAMETER TenantId
        Use only an Exchange Online connection to this tenant.

    .EXAMPLE
        Get-CopilotAuditLogging

    .OUTPUTS
        PSCustomObject with Status, IngestionEnabled.

    .LINK
        https://learn.microsoft.com/purview/audit-log-enable-disable
    #>
    [CmdletBinding()]
    param(
        [string]$TenantId
    )

    $enabled = $null
    try {
        # With two services connected, the plain command name runs whichever connected last.
        $exchange = Get-ConnectionInformation -ErrorAction Stop |
            Where-Object { $_.State -eq 'Connected' -and -not $_.IsEopSession } |
            Where-Object { -not $TenantId -or "$($_.TenantID)" -eq $TenantId } |
            Select-Object -Last 1
        if (-not $exchange) { throw 'No Exchange Online connection to this tenant. Run Connect-ExchangeOnline first.' }

        $module = Split-Path -Path $exchange.ModuleName -Leaf
        $config = & "$module\Get-AdminAuditLogConfig" -ErrorAction Stop
        $enabled = $config.UnifiedAuditLogIngestionEnabled
        $problem = "Exchange Online returned an unexpected audit setting: '$enabled'."
    } catch {
        $problem = "Could not read the audit setting: $($_.Exception.Message)"
    }

    $status, $message = switch ("$enabled") {
        'True' { 'Pass', 'The unified audit log is recording.' }
        'False' { 'Fail', 'The unified audit log is off, so Copilot interactions are not recorded.' }
        default { 'Unknown', $problem }
    }

    [PSCustomObject]@{
        PSTypeName       = 'CopilotSecurityChecker.Check'
        CheckName        = 'AuditLogging'
        Status           = $status
        Message          = $message
        IngestionEnabled = $enabled
    }
}
