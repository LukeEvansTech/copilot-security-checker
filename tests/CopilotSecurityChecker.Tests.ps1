#Requires -Modules Pester

BeforeAll {
    $modulePath = Resolve-Path "$PSScriptRoot/../src/CopilotSecurityChecker.psd1"
    Import-Module $modulePath -Force
}

Describe 'CopilotSecurityChecker module manifest' {
    It 'has the expected exported functions' {
        $module = Get-Module CopilotSecurityChecker
        $module.ExportedFunctions.Keys | Sort-Object | Should -Be @(
            'Get-CopilotAuditLogging'
            'Get-CopilotRestrictedSite'
            'Get-CopilotSensitivityLabel'
            'Get-CopilotTenantSharing'
            'Test-CopilotReadiness'
        )
    }
}

Describe 'Get-CopilotSensitivityLabel' {
    Context 'when no Graph context is available' {
        BeforeAll {
            Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
                throw 'Authentication needed'
            }
        }

        It 'returns Status = Unknown rather than throwing' {
            $result = Get-CopilotSensitivityLabel
            $result.Status     | Should -Be 'Unknown'
            $result.LabelCount | Should -Be 0
        }
    }

    Context 'when no labels are configured' {
        BeforeAll {
            Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
                return @{ value = @() }
            }
        }

        It 'returns Status = Fail' {
            $result = Get-CopilotSensitivityLabel
            $result.Status     | Should -Be 'Fail'
            $result.LabelCount | Should -Be 0
        }
    }

    Context 'when the response holds no label list' {
        It 'returns Status = Unknown for <Case>' -ForEach @(
            @{ Case = 'an empty object'; Response = @{} }
            @{ Case = 'a null value'; Response = @{ value = $null } }
            @{ Case = 'a value that is not a list'; Response = @{ value = @{ id = '1'; isEnabled = $true } } }
            @{ Case = 'no response'; Response = $null }
        ) {
            Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest { $Response }
            $result = Get-CopilotSensitivityLabel
            $result.Status     | Should -Be 'Unknown'
            $result.Message    | Should -BeLike 'Could not list sensitivity labels: *'
            $result.LabelCount | Should -Be 0
            @($result.Labels).Count | Should -Be 0
        }
    }

    Context 'when labels are configured' {
        BeforeAll {
            Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
                @{
                    value = @(
                        @{ id = '1'; name = 'Confidential'; priority = 2; isEnabled = $true; sublabels = @(
                                @{ id = '2'; name = 'Staff'; priority = 3; isEnabled = $true }
                                @{ id = '3'; name = 'Retired'; priority = 4; isEnabled = $false }
                            )
                        }
                        @{ id = '2'; name = 'Staff'; priority = 3; isEnabled = $true }
                        @{ id = '4'; name = 'Old parent'; priority = 5; isEnabled = $false; sublabels = @(
                                @{ id = '5'; name = 'Old child'; priority = 6; isEnabled = $true }
                            )
                        }
                        @{ id = '6'; name = 'Not appliable'; priority = 7; isEnabled = $true; isAppliable = $false }
                        @{ id = '8'; name = 'Internal'; priority = 1; isEnabled = $true; sublabels = @() }
                        @{ id = '9'; name = 'Public'; priority = 0; isEnabled = $true; sublabels = @() }
                    )
                }
            }
        }

        It 'calls the supported endpoint' {
            Get-CopilotSensitivityLabel
            Should -Invoke -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest -Times 1 -Exactly -ParameterFilter {
                $Uri -eq '/v1.0/security/dataSecurityAndGovernance/sensitivityLabels'
            }
        }

        It 'counts each usable label once, in priority order' {
            $result = Get-CopilotSensitivityLabel
            $result.Status | Should -Be 'Pass'
            $result.LabelCount | Should -Be 3
            $result.Labels.Name | Should -Be @('Public', 'Internal', 'Staff')
        }
    }

    Context 'when only two labels are enabled' {
        BeforeAll {
            Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
                @{ value = @(
                        @{ id = '1'; name = 'Public'; isEnabled = $true }
                        @{ id = '2'; name = 'Internal'; isEnabled = $true }
                        @{ id = '3'; name = 'Retired'; isEnabled = $false }
                    )
                }
            }
        }

        It 'returns Status = Warn' {
            $result = Get-CopilotSensitivityLabel
            $result.Status | Should -Be 'Warn'
            $result.LabelCount | Should -Be 2
        }
    }
}

Describe 'Get-CopilotTenantSharing' {
    It 'returns <Expected> for <Capability>' -ForEach @(
        @{ Capability = 'externalUserAndGuestSharing'; Expected = 'Warn' }
        @{ Capability = 'externalUserSharingOnly'; Expected = 'Pass' }
        @{ Capability = 'existingExternalUserSharingOnly'; Expected = 'Pass' }
        @{ Capability = 'disabled'; Expected = 'Pass' }
        @{ Capability = 'somethingNew'; Expected = 'Unknown' }
        @{ Capability = $null; Expected = 'Unknown' }
    ) {
        $response = @{ sharingCapability = $Capability }
        Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest { $response } -ParameterFilter {
            $Uri -eq '/v1.0/admin/sharepoint/settings'
        }
        $result = Get-CopilotTenantSharing
        $result.Status | Should -Be $Expected
        $result.SharingCapability | Should -Be $Capability
    }

    It 'reads settings wrapped in value, as the documented example shows them' {
        Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
            @{ value = @{ sharingCapability = 'externalUserAndGuestSharing' } }
        }
        (Get-CopilotTenantSharing).Status | Should -Be 'Warn'
    }

    It 'returns Unknown when the settings cannot be read' {
        Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest { throw 'Forbidden' }
        $result = Get-CopilotTenantSharing
        $result.Status | Should -Be 'Unknown'
        $result.Message | Should -BeLike '*Forbidden*'
    }
}

Describe 'Get-CopilotAuditLogging' {
    BeforeAll {
        # Each connection imports its own module, as the real ones do. The last one wins a plain command name.
        function Connect-Fake {
            param([string]$Name, $Enabled, [switch]$Compliance, [string]$TenantId = 'contoso', [string]$State = 'Connected')
            $config = [PSCustomObject]@{ UnifiedAuditLogIngestionEnabled = $Enabled }
            New-Module -Name "tmpEXO_$Name" -ArgumentList $config -ScriptBlock {
                $config = $args[0]
                function Get-AdminAuditLogConfig { [CmdletBinding()] param() $config }
            } | Import-Module -Global -Force
            $connections.Add([PSCustomObject]@{
                    State = $State; IsEopSession = [bool]$Compliance; ModuleName = "/tmp/tmpEXO_$Name"; TenantID = $TenantId
                })
        }
    }

    BeforeEach {
        $connections = [System.Collections.Generic.List[object]]::new()
        $command = { [CmdletBinding()] param() $connections }.GetNewClosure()
        Set-Item -Path Function:\global:Get-ConnectionInformation -Value $command
    }

    AfterEach {
        Remove-Module -Name 'tmpEXO_*' -Force
        Remove-Item -Path Function:\Get-ConnectionInformation -ErrorAction Ignore
    }

    It 'returns <Expected> when the setting is <Enabled>' -ForEach @(
        @{ Enabled = $true; Expected = 'Pass' }
        @{ Enabled = $false; Expected = 'Fail' }
        @{ Enabled = $null; Expected = 'Unknown' }
    ) {
        Connect-Fake -Name exchange -Enabled $Enabled
        (Get-CopilotAuditLogging).Status | Should -Be $Expected
    }

    It 'reads Exchange Online when Security & Compliance PowerShell connected last' {
        Connect-Fake -Name exchange -Enabled $true
        Connect-Fake -Name compliance -Enabled $false -Compliance
        (Get-CopilotAuditLogging).Status | Should -Be 'Pass'
    }

    It 'returns Unknown when only Security & Compliance PowerShell is connected' {
        Connect-Fake -Name compliance -Enabled $false -Compliance
        (Get-CopilotAuditLogging).Status | Should -Be 'Unknown'
    }

    It 'ignores a newer connection that is broken' {
        Connect-Fake -Name working -Enabled $false
        Connect-Fake -Name broken -Enabled $true -State Broken
        (Get-CopilotAuditLogging).Status | Should -Be 'Fail'
    }

    It 'ignores a connection to another tenant' {
        Connect-Fake -Name other -Enabled $true -TenantId fabrikam
        (Get-CopilotAuditLogging -TenantId contoso).Status | Should -Be 'Unknown'
    }

    It 'returns Unknown when the Exchange Online module is missing' {
        Set-Item -Path Function:\global:Get-ConnectionInformation -Value { throw 'not recognized' }
        (Get-CopilotAuditLogging).Status | Should -Be 'Unknown'
    }
}

Describe 'Get-CopilotRestrictedSite' {
    BeforeEach {
        function global:Get-SPOSite {
            [CmdletBinding()]
            param($Identity)
            switch ($Identity) {
                'hr' { [PSCustomObject]@{ RestrictContentOrgWideSearch = $true } }
                'open' { [PSCustomObject]@{ RestrictContentOrgWideSearch = $false } }
                'old' { [PSCustomObject]@{ Url = $Identity } }
                default { throw "Cannot get site $Identity" }
            }
        }
    }

    AfterEach {
        Remove-Item -Path Function:\Get-SPOSite
    }

    It 'returns <Expected> for <Site>' -ForEach @(
        @{ Site = @('hr'); Expected = 'Pass' }
        @{ Site = @('hr', 'open'); Expected = 'Fail' }
        @{ Site = @('hr', 'old'); Expected = 'Unknown' }
        @{ Site = @('hr', 'missing'); Expected = 'Unknown' }
        @{ Site = @('missing', 'open'); Expected = 'Fail' }
    ) {
        $result = Get-CopilotRestrictedSite -Site $Site
        $result.Status | Should -Be $Expected
        $result.Sites.Url | Should -Be $Site
    }
}

Describe 'Test-CopilotReadiness' {
    BeforeAll {
        Mock -ModuleName CopilotSecurityChecker Get-MgContext { @{ TenantId = 'contoso' } }

        function Use-CheckStatus {
            param([hashtable]$Status = @{})
            $command = @{ Labels = 'Get-CopilotSensitivityLabel'; Sharing = 'Get-CopilotTenantSharing'; Audit = 'Get-CopilotAuditLogging' }
            foreach ($name in $command.Keys) {
                $result = [PSCustomObject]@{ CheckName = $name; Status = $Status[$name] ?? 'Pass' }
                Mock -ModuleName CopilotSecurityChecker $command[$name] { $result }.GetNewClosure()
            }
        }
    }

    It 'throws when not connected to Graph' {
        Mock -ModuleName CopilotSecurityChecker Get-MgContext { }
        { Test-CopilotReadiness } | Should -Throw '*Connect-MgGraph*'
    }

    It 'takes the overall result from the worst check: <Expected>' -ForEach @(
        @{ Status = @{}; Expected = 'Pass' }
        @{ Status = @{ Sharing = 'Warn' }; Expected = 'Warn' }
        @{ Status = @{ Sharing = 'Warn'; Audit = 'Unknown' }; Expected = 'Unknown' }
        @{ Status = @{ Labels = 'Fail'; Audit = 'Unknown' }; Expected = 'Fail' }
    ) {
        Use-CheckStatus -Status $Status
        (Test-CopilotReadiness).Overall | Should -Be $Expected
    }

    It 'still runs the other checks when the label response holds no list' {
        Mock -ModuleName CopilotSecurityChecker Get-CopilotTenantSharing { [PSCustomObject]@{ CheckName = 'Sharing'; Status = 'Pass' } }
        Mock -ModuleName CopilotSecurityChecker Get-CopilotAuditLogging { [PSCustomObject]@{ CheckName = 'Audit'; Status = 'Pass' } }
        Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest { @{ value = $null } }
        $report = Test-CopilotReadiness
        $report.Checks.CheckName | Should -Be @('SensitivityLabels', 'Sharing', 'Audit')
        $report.Checks[0].Status | Should -Be 'Unknown'
        $report.Overall | Should -Be 'Unknown'
    }

    It 'names what it did not check' {
        Use-CheckStatus
        $report = Test-CopilotReadiness
        $report.Tenant | Should -Be 'contoso'
        $report.Checks.CheckName | Should -Be @('Labels', 'Sharing', 'Audit')
        $report.NotChecked | Should -Be @(
            'Labels published to users'
            'Labels applied to files and email'
            'Existing sharing and permissions on SharePoint sites'
            'Restricted Content Discovery'
        )
        Should -Invoke -ModuleName CopilotSecurityChecker Get-CopilotAuditLogging -Times 1 -Exactly -ParameterFilter { $TenantId -eq 'contoso' }
    }

    It 'checks Restricted Content Discovery when sites are named' {
        Use-CheckStatus
        Mock -ModuleName CopilotSecurityChecker Get-CopilotRestrictedSite { [PSCustomObject]@{ CheckName = 'Discovery'; Status = 'Fail' } }
        $report = Test-CopilotReadiness -RestrictedSite 'hr'
        $report.Overall | Should -Be 'Fail'
        $report.Checks.CheckName | Should -Contain 'Discovery'
        $report.NotChecked | Should -Not -Contain 'Restricted Content Discovery'
        Should -Invoke -ModuleName CopilotSecurityChecker Get-CopilotRestrictedSite -Times 1 -Exactly -ParameterFilter { $Site -eq 'hr' }
    }
}
