#Requires -Modules Pester

BeforeAll {
    $modulePath = Resolve-Path "$PSScriptRoot/../src/CopilotSecurityChecker.psd1"
    Import-Module $modulePath -Force
}

Describe 'CopilotSecurityChecker module manifest' {
    It 'has the expected exported functions' {
        $module = Get-Module CopilotSecurityChecker
        $module.ExportedFunctions.Keys | Should -Contain 'Test-CopilotReadiness'
        $module.ExportedFunctions.Keys | Should -Contain 'Get-CopilotOversharingRisk'
        $module.ExportedFunctions.Keys | Should -Contain 'Get-CopilotSensitivityCoverage'
    }
}

Describe 'Get-CopilotSensitivityCoverage' {
    Context 'when no Graph context is available' {
        BeforeAll {
            Mock -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest {
                throw 'Authentication needed'
            }
        }

        It 'returns Status = Unknown rather than throwing' {
            $result = Get-CopilotSensitivityCoverage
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
            $result = Get-CopilotSensitivityCoverage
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
            Get-CopilotSensitivityCoverage
            Should -Invoke -ModuleName CopilotSecurityChecker Invoke-MgGraphRequest -Times 1 -Exactly -ParameterFilter {
                $Uri -eq '/v1.0/security/dataSecurityAndGovernance/sensitivityLabels'
            }
        }

        It 'counts each usable label once, in priority order' {
            $result = Get-CopilotSensitivityCoverage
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
            $result = Get-CopilotSensitivityCoverage
            $result.Status | Should -Be 'Warn'
            $result.LabelCount | Should -Be 2
        }
    }
}
