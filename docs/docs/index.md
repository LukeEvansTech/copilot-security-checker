# copilot-security-checker

PowerShell module that checks which sensitivity labels are enabled in a Microsoft 365 tenant, one part of getting ready for Microsoft 365 Copilot.

It does not check label use, oversharing, Restricted Content Discovery or audit logging, so a pass is not a full readiness result.

See [Readme on GitHub](https://github.com/LukeEvansTech/copilot-security-checker) for installation and quick start.

## Cmdlets

| Cmdlet                                                                  | Description                                    |
| ----------------------------------------------------------------------- | ---------------------------------------------- |
| [`Test-CopilotReadiness`](cmdlets/test-copilotreadiness.md)             | Run the check and list what was not checked.   |
| [`Get-CopilotSensitivityLabel`](cmdlets/get-copilotsensitivitylabel.md) | Count and list the enabled sensitivity labels. |
