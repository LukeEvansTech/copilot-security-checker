function Get-CopilotTenantSharing {
    <#
    .SYNOPSIS
        Checks whether SharePoint and OneDrive allow links that work without signing in.

    .DESCRIPTION
        Reads the tenant-wide sharing setting from Microsoft Graph. Warns when users can share with
        anyone by using links that do not need a sign-in.

        This is the tenant limit only. It does not look at any site, or at who content is already
        shared with, so a Pass does not mean that sites are not overshared.

        Needs the SharePointTenantSettings.Read.All permission. Signed in as a user, you also need
        the Global Reader or SharePoint Administrator role.

    .EXAMPLE
        Get-CopilotTenantSharing

    .OUTPUTS
        PSCustomObject with Status, SharingCapability.

    .LINK
        https://learn.microsoft.com/graph/api/sharepointsettings-get
    #>
    [CmdletBinding()]
    param()

    $capability = $null
    try {
        $response = Invoke-MgGraphRequest -Method GET -Uri '/v1.0/admin/sharepoint/settings' -ErrorAction Stop
        # The example response on Microsoft Learn wraps the settings in 'value'; the schema does not.
        $settings = if ($response['value']) { $response['value'] } else { $response }
        $capability = $settings['sharingCapability']
        $problem = "Microsoft Graph returned an unexpected sharing setting: '$capability'."
    } catch {
        $problem = "Could not read the SharePoint tenant settings: $($_.Exception.Message)"
    }

    $status, $message = switch ($capability) {
        'externalUserAndGuestSharing' { 'Warn', 'The tenant allows sharing links that anyone can open without signing in.' }
        'externalUserSharingOnly' { 'Pass', 'Guests must sign in or give a code. Existing sharing on sites is not checked.' }
        'existingExternalUserSharingOnly' { 'Pass', 'Only existing guests can be shared with. Existing sharing on sites is not checked.' }
        'disabled' { 'Pass', 'External sharing is off. Sharing inside the organization is not checked.' }
        default { 'Unknown', $problem }
    }

    [PSCustomObject]@{
        PSTypeName        = 'CopilotSecurityChecker.Check'
        CheckName         = 'TenantSharing'
        Status            = $status
        Message           = $message
        SharingCapability = $capability
    }
}
