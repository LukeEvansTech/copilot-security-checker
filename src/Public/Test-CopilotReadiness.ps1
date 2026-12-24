function Test-CopilotReadiness {
    <#
    .SYNOPSIS
        Runs the module's checks and returns one report.

    .DESCRIPTION
        There is one check today, Get-CopilotSensitivityLabel. The NotChecked property lists the
        areas that matter for Copilot and are not covered, so a Pass is not mistaken for a full
        readiness result.

        Connect to Microsoft Graph first:
            Connect-MgGraph -Scopes 'SensitivityLabel.Read'

    .EXAMPLE
        Test-CopilotReadiness | Format-List

    .OUTPUTS
        PSCustomObject with properties: GeneratedAt, Tenant, Overall, Checks (array), NotChecked (array).
    #>
    [CmdletBinding()]
    param()

    $context = Get-MgContext -ErrorAction SilentlyContinue
    if (-not $context) {
        throw 'Not connected to Microsoft Graph. Run Connect-MgGraph first.'
    }

    Write-Verbose "Running checks for tenant $($context.TenantId)"

    $labels = Get-CopilotSensitivityLabel

    [PSCustomObject]@{
        PSTypeName  = 'CopilotSecurityChecker.Report'
        GeneratedAt = (Get-Date).ToUniversalTime()
        Tenant      = $context.TenantId
        Overall     = $labels.Status
        Checks      = @($labels)
        NotChecked  = @(
            'Labels published to users'
            'Labels applied to files and email'
            'SharePoint oversharing'
            'Restricted Content Discovery'
            'Purview audit logging'
        )
    }
}
