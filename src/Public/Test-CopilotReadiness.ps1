function Test-CopilotReadiness {
    <#
    .SYNOPSIS
        Runs the module's checks and returns one report.

    .DESCRIPTION
        Runs the sensitivity label, tenant sharing and audit logging checks, and the Restricted
        Content Discovery check when you name sites. The NotChecked property lists the areas that
        matter for Copilot and were not covered, so a Pass is not mistaken for a full readiness result.

        Overall is the worst result, in the order Fail, Unknown, Warn, Pass. A check that could not
        read its setting is Unknown, so Overall is Pass only when every check ran and passed.

        Connect first. SharePoint is needed only with -RestrictedSite:
            Connect-MgGraph -Scopes 'SensitivityLabel.Read', 'SharePointTenantSettings.Read.All'
            Connect-ExchangeOnline
            Connect-SPOService -Url https://contoso-admin.sharepoint.com

    .PARAMETER RestrictedSite
        Addresses of SharePoint sites that should have Restricted Content Discovery on.

    .EXAMPLE
        Test-CopilotReadiness | Format-List

    .EXAMPLE
        (Test-CopilotReadiness -RestrictedSite https://contoso.sharepoint.com/sites/hr).Checks

    .OUTPUTS
        PSCustomObject with properties: GeneratedAt, Tenant, Overall, Checks (array), NotChecked (array).
    #>
    [CmdletBinding()]
    param(
        [string[]]$RestrictedSite
    )

    $context = Get-MgContext -ErrorAction SilentlyContinue
    if (-not $context) {
        throw 'Not connected to Microsoft Graph. Run Connect-MgGraph first.'
    }

    Write-Verbose "Running checks for tenant $($context.TenantId)"

    $checks = @(
        Get-CopilotSensitivityLabel
        Get-CopilotTenantSharing
        Get-CopilotAuditLogging -TenantId $context.TenantId
        if ($RestrictedSite) { Get-CopilotRestrictedSite -Site $RestrictedSite }
    )

    [PSCustomObject]@{
        PSTypeName  = 'CopilotSecurityChecker.Report'
        GeneratedAt = (Get-Date).ToUniversalTime()
        Tenant      = $context.TenantId
        Overall     = 'Fail', 'Unknown', 'Warn', 'Pass' | Where-Object { $_ -in $checks.Status } | Select-Object -First 1
        Checks      = $checks
        NotChecked  = @(
            'Labels published to users'
            'Labels applied to files and email'
            'Existing sharing and permissions on SharePoint sites'
            if (-not $RestrictedSite) { 'Restricted Content Discovery' }
        )
    }
}
