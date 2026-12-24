# copilot-security-checker

A PowerShell module that checks which sensitivity labels Microsoft Graph reports as enabled, one part of getting ready for Microsoft 365 Copilot.

## What it checks

One thing: whether Microsoft Graph returns at least three enabled sensitivity labels.

A pass does not mean the tenant is ready for Copilot. The module does not check:

- whether those labels are published to users or applied to files and email
- SharePoint oversharing
- [Restricted Content Discovery](https://learn.microsoft.com/sharepoint/restricted-content-discovery)
- [Microsoft Purview audit logging](https://learn.microsoft.com/purview/audit-log-enable-disable)

The report lists these under `NotChecked`. Plans for adding them are in the [issues](https://github.com/LukeEvansTech/copilot-security-checker/issues).

## Install

PowerShell Gallery publication is pending while the module stabilises. For now:

```powershell
git clone https://github.com/LukeEvansTech/copilot-security-checker.git
cd copilot-security-checker
Install-Module Microsoft.Graph.Authentication -MinimumVersion 2.10.0 -Scope CurrentUser
Import-Module ./src/CopilotSecurityChecker.psd1
```

## Quick start

```powershell
Connect-MgGraph -Scopes 'SensitivityLabel.Read'
Test-CopilotReadiness | Format-List
```

An administrator must consent to `SensitivityLabel.Read`. Microsoft documents a full tenant list only for [app-only sign-in with `SensitivityLabels.Read.All`](https://learn.microsoft.com/graph/api/tenantdatasecurityandgovernance-list-sensitivitylabels#permissions). Signed in as a user, the module may see fewer labels.

## Cmdlets

| Cmdlet                        | Description                                                                             |
| ----------------------------- | --------------------------------------------------------------------------------------- |
| `Test-CopilotReadiness`       | Runs the check below and returns a report that also lists what was not checked.         |
| `Get-CopilotSensitivityLabel` | Counts the enabled sensitivity labels and lists them. Fails on none, warns below three. |

## Requirements

- PowerShell 7.4 or later.
- `Microsoft.Graph.Authentication` 2.10.0 or later, part of the [Microsoft Graph PowerShell SDK](https://learn.microsoft.com/powershell/microsoftgraph/installation).
- The [`SensitivityLabel.Read`](https://learn.microsoft.com/graph/api/tenantdatasecurityandgovernance-list-sensitivitylabels) permission. That API is only available in the global Microsoft cloud.

## Contributing

PRs welcome — see [CONTRIBUTING](.github/CONTRIBUTING.md). Run the Pester suite locally before opening a PR:

```powershell
Invoke-Pester ./tests
```

## Licence

[MIT](LICENSE).
