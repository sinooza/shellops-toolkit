# Architecture

ShellOps is a local Windows desktop application implemented as a PowerShell 7 script using Windows Forms and a small set of native Win32 helper declarations.

## Main application

src/ShellOps.ps1 owns the window, navigation, page layout, local diagnostics, external-tool launch behavior, MMC hosting, ServiceDesk presentation, and Horizon placeholder. The application remains event-driven and intentionally keeps its existing code-behind-style structure.

## Native Windows integration

The main script declares two uniquely named C# helper types at runtime: ShellOpsCueBannerV2 applies a native edit-control cue banner; ShellOpsNativeWindowV2 wraps Win32 calls used to locate an MMC window, adjust its styles and parent it into the host panel. The V2 suffix avoids collisions with older helper types already loaded in a long-lived PowerShell process.

## ServiceDesk integration

The UI loads addons/servicedesk/ShellOps.ServiceDesk.psm1 on demand. The module requires SHELLOPS_SERVICEDESK_BASE_URL, validates an HTTPS /api/v3 endpoint, and uses the ManageEngine SDP v3 media type and authtoken header. It implements GET-only operations. API keys are serialized as a PSCredential to a per-user LocalAppData file; on Windows, the secure string is protected using DPAPI for that user.

## External tools and privileges

- DHCP, Active Directory Users and Computers, and Print Management are launched as MMC snap-ins and hosted best-effort inside a WinForms panel.
- Dameware MRC is an optional locally installed executable. It is not redistributed.
- All operations use the current user's security context. ShellOps does not request elevation automatically.
- The Horizon workspace is a placeholder and makes no broker or infrastructure calls.

## Design constraints

Keep the core local-first; do not silently elevate or weaken execution policy; keep ServiceDesk read-only until write operations have a verified API contract and explicit confirmation UX; keep tenant-specific configuration and credentials out of source control.
