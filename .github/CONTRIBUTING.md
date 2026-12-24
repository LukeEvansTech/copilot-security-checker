# Contributing

Thanks for helping with copilot-security-checker. Please follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Reporting a problem

Open an issue with the cmdlet name, your PowerShell version, and the result you expected. Remove anything that identifies a person, a site or your tenant first.

The module has only been run against made-up responses. If you run it in a live tenant, please say whether the result was right.

## Adding or changing a check

Each check needs:

1. A function in `src/Public/`, exported in both `src/CopilotSecurityChecker.psd1` and `src/CopilotSecurityChecker.psm1`.
2. Tests in `tests/` with mocked responses, including a bad one that must not pass.
3. A page in `docs/docs/cmdlets/`, an entry in `docs/zensical.toml` and a row in the `README.md` table.
4. A link to the Microsoft Learn page for the setting it reads.

Return `Unknown` when the setting cannot be read, never `Pass`. Say in the message what was read. Take an area off the `NotChecked` list in `Test-CopilotReadiness` only when its check is in.

Then run the tests. They need Pester 5 and `Microsoft.Graph.Authentication` but no sign-in, and they also run on every pull request:

```powershell
Invoke-Pester ./tests
```

## Licensing

Contributions are released under the [MIT licence](../LICENSE).
