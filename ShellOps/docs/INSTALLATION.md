# Installation and first launch

## Supported environment

- Windows 10 or Windows 11.
- PowerShell 7.2+ on Windows; use a currently supported release.
- Windows Forms assemblies available to the installed PowerShell runtime.
- Optional RSAT / management snap-ins and Dameware MRC, depending on the features used.

PowerShell 5.1, Linux, macOS and unattended server execution are not supported.

## Launch

From the ShellOps directory, open PowerShell 7 and run:

    .\src\ShellOps.ps1

Or double-click Launch-ShellOps.cmd. The launcher requires pwsh.exe to be installed and does not bypass execution policy. If your organization's policy blocks scripts, follow your administrator's approved process rather than weakening machine-wide policy.

## Optional ServiceDesk configuration

Set the environment variable in the same PowerShell process before launching:

    $env:SHELLOPS_SERVICEDESK_BASE_URL = 'https://servicedesk.example.com/api/v3'
    .\src\ShellOps.ps1

The value must be an absolute HTTPS URL ending in /api/v3. Use the endpoint supplied by your ServiceDesk administrator. The credential manager tests the candidate key before saving it. Saved credentials are protected for the current Windows user and stored under %LOCALAPPDATA%\ShellOps\servicedesk.cred.

## Optional Windows components

- DHCP management: dhcpmgmt.msc.
- Active Directory Users and Computers: dsa.msc.
- Print Management: printmanagement.msc.
- Dameware MRC: a locally installed, licensed copy.

ShellOps does not install RSAT, Dameware, or other third-party software. Administrative tools operate with the current user's permissions.
