function Get-CopilotSensitivityLabel {
    <#
    .SYNOPSIS
        Counts the enabled sensitivity labels that Microsoft Graph returns.

    .DESCRIPTION
        Lists sensitivity labels from Microsoft Graph and counts the enabled ones. A label with
        sublabels only groups them, so its sublabels are counted and it is not.

        This is a check of the label list. It does not check that the labels are published to
        users, and it does not measure how many files or emails carry one.

        Needs the SensitivityLabel.Read permission, which an administrator must consent to. The API
        is only available in the global Microsoft cloud.

        Microsoft documents a full tenant list only for app-only sign-in with
        SensitivityLabels.Read.All. Signed in as a user, the list may be shorter.

    .EXAMPLE
        Get-CopilotSensitivityLabel

    .OUTPUTS
        PSCustomObject with Status, LabelCount, Labels.

    .LINK
        https://learn.microsoft.com/graph/api/tenantdatasecurityandgovernance-list-sensitivitylabels
    #>
    [CmdletBinding()]
    param()

    try {
        $response = Invoke-MgGraphRequest -Method GET -Uri '/v1.0/security/dataSecurityAndGovernance/sensitivityLabels' -ErrorAction Stop
        # A tenant without labels returns an empty list. No list at all says nothing about the tenant.
        if ($response['value'] -isnot [System.Collections.IList]) {
            throw 'Microsoft Graph returned no label list.'
        }
    } catch {
        return [PSCustomObject]@{
            PSTypeName = 'CopilotSecurityChecker.Check'
            CheckName  = 'SensitivityLabels'
            Status     = 'Unknown'
            Message    = "Could not list sensitivity labels: $($_.Exception.Message)"
            LabelCount = 0
            Labels     = @()
        }
    }

    # Index lookups, because strict mode throws on a property the response leaves out.
    $labelList = @(
        $response['value'] |
            Where-Object { $_['isEnabled'] } |
            ForEach-Object { if ($_['sublabels']) { $_['sublabels'] } else { $_ } } |
            Where-Object { $_['isEnabled'] -and $_['isAppliable'] -ne $false } |
            Sort-Object -Property { $_['id'] } -Unique |
            Sort-Object -Property { $_['priority'] } |
            ForEach-Object {
                [PSCustomObject]@{
                    Id           = $_['id']
                    Name         = $_['name']
                    Description  = $_['description']
                    Priority     = $_['priority']
                    ApplicableTo = $_['applicableTo']
                }
            }
    )

    if ($labelList.Count -eq 0) {
        $status = 'Fail'
        $message = 'Microsoft Graph returned no enabled sensitivity labels.'
    } elseif ($labelList.Count -lt 3) {
        $status = 'Warn'
        $message = "Only $($labelList.Count) sensitivity label(s) enabled. Fewer than three cannot separate public, internal and confidential content."
    } else {
        $status = 'Pass'
        $message = "$($labelList.Count) sensitivity labels enabled. Publishing and use on files are not checked."
    }

    [PSCustomObject]@{
        PSTypeName = 'CopilotSecurityChecker.Check'
        CheckName  = 'SensitivityLabels'
        Status     = $status
        Message    = $message
        LabelCount = $labelList.Count
        Labels     = $labelList
    }
}
