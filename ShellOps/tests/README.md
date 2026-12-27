# Tests

Validate-Source.ps1 performs static validation:

- Parses the application and ServiceDesk module using the PowerShell language parser.
- Verifies required repository files and exported ServiceDesk functions.
- Rejects legacy product branding and the former organization-specific ServiceDesk hostname.

These checks do not run the Windows Forms UI, call a ServiceDesk server, or validate MMC embedding. Those require the manual Windows workstation checklist in docs/TESTING.md.
