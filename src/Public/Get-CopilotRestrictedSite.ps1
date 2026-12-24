function Get-CopilotRestrictedSite {
    <#
    .SYNOPSIS
        Checks that the SharePoint sites you name have Restricted Content Discovery on.

    .DESCRIPTION
        Restricted Content Discovery limits discovery of a site in organization-wide search and
        Copilot. It is set on each site and Microsoft advises using it selectively, so there is no
        tenant-wide value to check. You give the sites that should have it. OneDrive sites are not
        supported.

        Connect with Connect-SPOService first. Without that connection the result is Unknown.
        Get-SPOSite also reports the setting as off when SharePoint leaves it out of the response, so
        confirm a Fail in the SharePoint admin center.

        A Pass covers the named sites only. The setting does not change who can open the content,
        and search and Copilot can take time to catch up after a change.

    .PARAMETER Site
        Addresses of the sites that should be restricted.

    .EXAMPLE
        Get-CopilotRestrictedSite -Site https://contoso.sharepoint.com/sites/hr

    .OUTPUTS
        PSCustomObject with Status, Sites.

    .LINK
        https://learn.microsoft.com/sharepoint/restricted-content-discovery
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]]$Site
    )

    $sites = @(
        foreach ($url in $Site) {
            $problem = $null
            try {
                $restricted = (Get-SPOSite -Identity $url -ErrorAction Stop).RestrictContentOrgWideSearch
                if ($null -eq $restricted) { throw 'The site did not report the setting.' }
            } catch {
                $restricted = $null
                $problem = $_.Exception.Message
            }
            [PSCustomObject]@{ Url = $url; Restricted = $restricted; Error = $problem }
        }
    )

    $open = @($sites | Where-Object { $_.Restricted -eq $false })
    $unread = @($sites | Where-Object { $null -eq $_.Restricted })
    $message = "$($sites.Count - $open.Count - $unread.Count) of $($sites.Count) named site(s) restricted, $($open.Count) not restricted, $($unread.Count) could not be read."
    if ($open) { $message += ' SharePoint can also report the setting as off when it does not return it, so confirm in the admin center.' }
    if ($unread) { $message += " First error: $($unread[0].Error)" }

    [PSCustomObject]@{
        PSTypeName = 'CopilotSecurityChecker.Check'
        CheckName  = 'RestrictedContentDiscovery'
        Status     = if ($open) { 'Fail' } elseif ($unread) { 'Unknown' } else { 'Pass' }
        Message    = $message
        Sites      = $sites
    }
}
