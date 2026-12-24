# copilot-security-checker

PowerShell module that checks four settings in a Microsoft 365 tenant before you roll out Microsoft 365 Copilot: sensitivity labels, tenant sharing, audit logging, and Restricted Content Discovery on the sites you name.

It does not check label use or who can open existing content, so a pass is not a full readiness result.

See [Readme on GitHub](https://github.com/LukeEvansTech/copilot-security-checker) for installation and quick start.

## Cmdlets

| Cmdlet                                                                  | Description                                        |
| ----------------------------------------------------------------------- | -------------------------------------------------- |
| [`Test-CopilotReadiness`](cmdlets/test-copilotreadiness.md)             | Run the checks and list what was not checked.      |
| [`Get-CopilotSensitivityLabel`](cmdlets/get-copilotsensitivitylabel.md) | Count and list the enabled sensitivity labels.     |
| [`Get-CopilotTenantSharing`](cmdlets/get-copilottenantsharing.md)       | Check whether links can work without a sign-in.    |
| [`Get-CopilotAuditLogging`](cmdlets/get-copilotauditlogging.md)         | Check that the unified audit log is recording.     |
| [`Get-CopilotRestrictedSite`](cmdlets/get-copilotrestrictedsite.md)     | Check Restricted Content Discovery on named sites. |
