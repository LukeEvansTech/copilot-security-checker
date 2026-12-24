#Requires -Modules Pester

BeforeAll {
    $modulePath = Resolve-Path "$PSScriptRoot/../src/CopilotSecurityChecker.psd1"
    Import-Module $modulePath -Force
}

Describe 'CopilotSecurityChecker module manifest' {
    It 'has the expected exported functions' {
        $module = Get-Module CopilotSecurityChecker
        $module.ExportedFunctions.Keys | Sort-Object | Should -Be @('Get-CopilotSensitivityLabel', 'Test-CopilotReadiness')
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

Describe 'Test-CopilotReadiness' {
    It 'throws when not connected to Graph' {
        Mock -ModuleName CopilotSecurityChecker Get-MgContext { }
        { Test-CopilotReadiness } | Should -Throw '*Connect-MgGraph*'
    }

    It 'reports the label check and names what it did not check' {
        Mock -ModuleName CopilotSecurityChecker Get-MgContext { @{ TenantId = 'contoso' } }
        Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest { @{ value = @() } }

        $report = Test-CopilotReadiness
        $report.Tenant | Should -Be 'contoso'
        $report.Overall | Should -Be 'Fail'
        $report.Checks.CheckName | Should -Be 'SensitivityLabels'
        $report.NotChecked | Should -Be @(
            'Labels published to users'
            'Labels applied to files and email'
            'SharePoint oversharing'
            'Restricted Content Discovery'
            'Purview audit logging'
        )
    }

    It 'takes the overall result from the check' {
        Mock -ModuleName CopilotSecurityChecker Get-MgContext { @{ TenantId = 'contoso' } }
        Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
            @{ value = @(1..3 | ForEach-Object { @{ id = "$_"; name = "Label $_"; isEnabled = $true } }) }
        }

        (Test-CopilotReadiness).Overall | Should -Be 'Pass'
    }
}
