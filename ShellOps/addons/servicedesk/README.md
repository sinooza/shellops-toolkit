# ShellOps ServiceDesk Plus API module

This optional module provides read-only access to ManageEngine ServiceDesk Plus on-premises API v3. It is loaded on demand by the ShellOps ServiceDesk workspace.

## Configuration

Set SHELLOPS_SERVICEDESK_BASE_URL in the same PowerShell process before starting ShellOps. The value must be an absolute HTTPS URL ending in /api/v3.

~~~powershell
$env:SHELLOPS_SERVICEDESK_BASE_URL = 'https://servicedesk.example.com/api/v3'
.\src\ShellOps.ps1
~~~

Use the endpoint supplied by your ServiceDesk administrator. No company-specific URL or credential is embedded in the module.

## Authentication and storage

The module uses the authtoken request header and the ManageEngine SDP v3 JSON media type. The credential manager tests a candidate API key in memory before saving it. Saved keys are stored as a PSCredential under %LOCALAPPDATA%\ShellOps\servicedesk.cred; Windows DPAPI protects the secure string for the current Windows user.

The key is not shared across Windows accounts or machines. Removing the local credential file does not revoke the API key on the ServiceDesk server.

## Supported operations

- Test authentication and request-list access.
- List requests with paging.
- Retrieve one request by numeric ID.
- Save, inspect presence of, and remove the local credential.

The module uses GET requests only. Ticket creation, editing, assignment, closure, notes and worklogs are not implemented.
