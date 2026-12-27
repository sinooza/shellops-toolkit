# Verification checklist

Static PowerShell parser validation runs in GitHub Actions. It does not execute the GUI or validate native MMC embedding. A Windows workstation verification pass is required before production use.

## Record the environment

- Windows edition, version and build.
- PowerShell version and process architecture.
- Installed RSAT / MMC components.
- Whether Dameware MRC is installed and its version.
- Whether a test ServiceDesk API v3 endpoint is available.

## Launch and dashboard

- [ ] Launch src\\ShellOps.ps1 using PowerShell 7.2+.
- [ ] Confirm window title, header and navigation say ShellOps.
- [ ] Confirm dashboard fields populate and no legacy product or tenant branding appears.
- [ ] Resize the window and navigate across all workspaces.
- [ ] Confirm the app works without ServiceDesk configuration.

## IT Utilities

- [ ] Run a finite ping and verify reply details.
- [ ] Start and stop continuous ping.
- [ ] Resolve a hostname and an IP address.
- [ ] Load System Info and Network Info.
- [ ] Verify Copy Results and Clear.
- [ ] If Dameware is installed, launch MRC with and without a target.

## Admin Consoles

- [ ] Open each installed snap-in: DHCP, Active Directory Users and Computers, and Print Management.
- [ ] Verify the console is embedded in the host panel.
- [ ] Resize the application while a console is open.
- [ ] Switch consoles and close the application; confirm the launched MMC process is handled as documented.
- [ ] Test missing snap-in behavior.

## ServiceDesk (optional, read-only)

- [ ] Configure SHELLOPS_SERVICEDESK_BASE_URL with a test HTTPS /api/v3 endpoint.
- [ ] Test a valid API key without saving it.
- [ ] Save the key and verify the credential file exists under the current user's LocalAppData.
- [ ] Restart ShellOps and verify the saved key is readable for the same Windows user.
- [ ] Verify request paging, filtering, request lookup and details.
- [ ] Remove the locally saved credential and verify the server-side API key is not revoked.
- [ ] Confirm only GET requests are made.

## Horizon placeholder

- [ ] Confirm the page is clearly marked as planned / placeholder.
- [ ] Confirm no Horizon broker queries or remote actions are performed.

## Release gate

- [ ] Static validation passes in GitHub Actions.
- [ ] Manual workstation checklist is completed and recorded.
- [ ] No internal URLs, customer data, credentials, private IP plans or tenant-specific configuration are present in the repository.

Do not describe the preview as production-validated until the workstation checklist has been completed.
