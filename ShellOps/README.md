# ShellOps — Windows Helpdesk & IT Operations

**ShellOps 0.2.0-preview** is a Windows desktop toolbox for helpdesk technicians and IT operations staff. It combines local workstation diagnostics, remote-support launching, Windows administration consoles, a read-only ServiceDesk Plus workspace, and a Horizon support placeholder in one PowerShell/Windows Forms application.

This update replaces the earlier trimmed 0.1.1 public preview with the latest working internal toolkit baseline, rebranded and packaged for repository review. It remains a preview: embedded MMC behavior, ServiceDesk connectivity, and external-tool launching require validation on supported Windows workstations.

## Included workspaces

- **Dashboard:** workstation, signed-in user, domain/workgroup, operating-system and PowerShell information.
- **IT Utilities:** asynchronous ping with reply details, DNS lookup, local system and network information, output copy/clear, and a Dameware Mini Remote Control launcher.
- **Admin Consoles:** embedded DHCP, Active Directory Users and Computers, and Print Management MMC workspaces when matching Windows management components are installed.
- **ServiceDesk:** read-only request listing, paging, filtering, request lookup, request details and secure local API-key management. No ticket mutations are implemented.
- **Horizon Tools:** a clearly marked placeholder for future VDI troubleshooting. It performs no live Horizon queries or remote actions.

## Requirements

- Windows 10 or Windows 11.
- PowerShell 7.2 or later on Windows. Use a currently supported PowerShell 7 release where possible.
- .NET Windows Desktop assemblies available to the installed PowerShell runtime.
- Optional: Dameware MRC installed locally.
- Optional: Windows RSAT / management components for DHCP, Active Directory Users and Computers, and Print Management.
- Optional: a ServiceDesk Plus on-premises API v3 endpoint and technician API key.

Windows PowerShell 5.1 is not a supported runtime. The app does not elevate itself automatically; administration consoles run with the current Windows user's permissions.

## Quick start

1. Download or clone this repository.
2. Open PowerShell 7 in the ShellOps directory.
3. Run: .\src\ShellOps.ps1

Alternatively, double-click Launch-ShellOps.cmd. It starts the script with pwsh.exe if PowerShell 7 is installed. It does not bypass execution policy; follow your organization's script-execution rules.

## Configure ServiceDesk (optional)

Before launching ShellOps, set the API v3 base URL in the same PowerShell session:

    $env:SHELLOPS_SERVICEDESK_BASE_URL = 'https://servicedesk.example.com/api/v3'
    .\src\ShellOps.ps1

Use your own HTTPS endpoint. The application does not contain an organization-specific URL or tenant configuration. The ServiceDesk module accepts API v3 requests and uses the authtoken header. The API key is stored under %LOCALAPPDATA%\ShellOps\servicedesk.cred using Windows DPAPI protection for the current user. The connection test checks authentication and request-list access without saving the candidate key. The integration is read-only.

## Operational and security notes

- ShellOps does not automatically elevate, change Windows security policy, or grant permissions.
- MMC consoles can make infrastructure changes using the current user's permissions. ShellOps does not constrain actions performed inside Microsoft consoles.
- MMC embedding is best-effort native window hosting. If a snap-in does not embed on a particular Windows build, report the OS build, PowerShell version, snap-in name and sanitized error details.
- Dameware is not bundled. The MRC launcher checks common installation paths and opens the locally installed client; the entered target is copied for manual pasting.
- ServiceDesk is read-only. No create, edit, assign, close, note, or worklog API operations are implemented.
- The Horizon page is informational only and does not connect to a Horizon broker.
- Never commit API keys, credentials, customer records, internal hostnames, private network plans, or screenshots containing sensitive information.

## Validation status

Static source validation is provided in ShellOps/tests/Validate-Source.ps1. This does not replace a Windows workstation test. Follow ShellOps/docs/TESTING.md before using the preview operationally.

## License

No open-source license has been selected. Until a license is added, all rights remain with the copyright holder; no license to use, modify, or redistribute is granted. See docs/LICENSING.md.
