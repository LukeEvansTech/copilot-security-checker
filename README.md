# copilot-security-checker

A PowerShell module that checks four settings in a Microsoft 365 tenant before you roll out Microsoft 365 Copilot.

## What it checks

- **Sensitivity labels:** Microsoft Graph returns at least three enabled labels.
- **Tenant sharing:** SharePoint and OneDrive do not allow [links that work without signing in](https://learn.microsoft.com/graph/api/resources/sharepointsettings#sharingcapabilities-values).
- **Audit logging:** the [unified audit log](https://learn.microsoft.com/purview/audit-log-enable-disable) is recording.
- **Restricted Content Discovery:** the sites you name have [the setting](https://learn.microsoft.com/sharepoint/restricted-content-discovery) on. It is set per site, so there is no tenant-wide value to check.

A pass does not mean the tenant is ready for Copilot. The module does not check:

- whether labels are published to users or applied to files and email
- who can already open the content on your SharePoint sites

The report lists these under `NotChecked`. A setting that cannot be read is never reported as a pass. It is `Unknown`, except that SharePoint can report Restricted Content Discovery as off when it does not return the setting, so confirm that failure in the admin center.

The module has been tested against made-up responses, not in a live tenant. Plans and open questions are in the [issues](https://github.com/LukeEvansTech/copilot-security-checker/issues).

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
Connect-MgGraph -Scopes 'SensitivityLabel.Read', 'SharePointTenantSettings.Read.All'
Connect-ExchangeOnline
Test-CopilotReadiness | Format-List
```

To include Restricted Content Discovery, connect to SharePoint Online and name the sites that should have it:

```powershell
Connect-SPOService -Url https://contoso-admin.sharepoint.com
(Test-CopilotReadiness -RestrictedSite https://contoso.sharepoint.com/sites/hr).Checks
```

`Overall` is the worst result, in the order `Fail`, `Unknown`, `Warn`, `Pass`. Without an Exchange Online connection the audit check is `Unknown`, so the overall result cannot be a pass.

An administrator must consent to `SensitivityLabel.Read`. Microsoft documents a full tenant list only for [app-only sign-in with `SensitivityLabels.Read.All`](https://learn.microsoft.com/graph/api/tenantdatasecurityandgovernance-list-sensitivitylabels#permissions). Signed in as a user, the module may see fewer labels.

## Cmdlets

| Cmdlet                        | Description                                                                             |
| ----------------------------- | --------------------------------------------------------------------------------------- |
| `Test-CopilotReadiness`       | Runs the checks and returns a report that also lists what was not checked.              |
| `Get-CopilotSensitivityLabel` | Counts the enabled sensitivity labels and lists them. Fails on none, warns below three. |
| `Get-CopilotTenantSharing`    | Warns when the tenant allows links that work without signing in.                        |
| `Get-CopilotAuditLogging`     | Fails when the unified audit log is off.                                                |
| `Get-CopilotRestrictedSite`   | Fails when a site you name does not have Restricted Content Discovery on.               |

## Requirements

- PowerShell 7.4 or later.
- `Microsoft.Graph.Authentication` 2.10.0 or later, part of the [Microsoft Graph PowerShell SDK](https://learn.microsoft.com/powershell/microsoftgraph/installation).
- For labels: the [`SensitivityLabel.Read`](https://learn.microsoft.com/graph/api/tenantdatasecurityandgovernance-list-sensitivitylabels) permission. That API is only available in the global Microsoft cloud.
- For tenant sharing: the [`SharePointTenantSettings.Read.All`](https://learn.microsoft.com/graph/api/sharepointsettings-get) permission. Signed in as a user, you also need the Global Reader or SharePoint Administrator role.
- For audit logging: the `ExchangeOnlineManagement` module. Security & Compliance PowerShell always reports the setting as off, so the module ignores it.
- For Restricted Content Discovery: the `Microsoft.Online.SharePoint.PowerShell` module, which PowerShell 7 [loads with `-UseWindowsPowerShell`](https://learn.microsoft.com/powershell/sharepoint/sharepoint-online/connect-sharepoint-online) on Windows.

## Contributing

PRs welcome — see [CONTRIBUTING](.github/CONTRIBUTING.md). Run the Pester suite locally before opening a PR:

```powershell
Invoke-Pester ./tests
```

## Licence

[MIT](LICENSE).
