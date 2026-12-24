# copilot-security-checker

A PowerShell module for assessing a Microsoft 365 tenant's readiness for, and ongoing security posture around, Microsoft 365 Copilot.

The module focuses on the controls that materially change Copilot's blast radius:

- Sensitivity labels enabled in the tenant.
- SharePoint oversharing risk (anyone-links, broad permissions).
- Restricted SharePoint search status.
- Microsoft Purview audit logging readiness for Copilot interactions.

## Status

Early — public seed of an ongoing project. Cmdlets surface the right data shape; some checks emit the structure with placeholder markers where a deeper Graph call is still being wired.

## Install

PowerShell Gallery publication is pending while the module stabilises. For now:

```powershell
git clone https://github.com/LukeEvansTech/copilot-security-checker.git
cd copilot-security-checker
Import-Module ./src/CopilotSecurityChecker.psd1
```

## Quick start

```powershell
Connect-MgGraph -Scopes 'Sites.Read.All','SensitivityLabel.Read','AuditLog.Read.All'
Test-CopilotReadiness | Format-List
```

An administrator must consent to `SensitivityLabel.Read`. Microsoft documents a full tenant list only for [app-only sign-in with `SensitivityLabels.Read.All`](https://learn.microsoft.com/graph/api/tenantdatasecurityandgovernance-list-sensitivitylabels#permissions). Signed in as a user, the module may see fewer labels.

## Cmdlets

| Cmdlet                           | Description                                                                                                          |
| -------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| `Test-CopilotReadiness`          | High-level orchestrator. Runs the sub-checks below and returns a single readiness object with traffic-light scoring. |
| `Get-CopilotOversharingRisk`     | Counts SharePoint sites with anyone-link sharing enabled or broad permission grants.                                 |
| `Get-CopilotSensitivityCoverage` | Counts the sensitivity labels enabled in the tenant. It does not measure how many files carry one.                   |

Each cmdlet supports `-Verbose` for diagnostic output.

## Requirements

- PowerShell 7.4 or later.
- [Microsoft.Graph](https://learn.microsoft.com/en-us/powershell/microsoftgraph/installation) PowerShell SDK.
- Graph permissions as listed in the quick-start example.

## Contributing

PRs welcome — see [CONTRIBUTING](.github/CONTRIBUTING.md). Run the Pester suite locally before opening a PR:

```powershell
Invoke-Pester ./tests
```

## Licence

[MIT](LICENSE).
