# Changelog

## 0.2.0-preview — Repository refresh

- Replaced the trimmed 0.1.1 preview with the fuller working helpdesk toolkit baseline.
- Rebranded the application window, native helper types, navigation identity, module commands and credential storage to ShellOps.
- Restored the Dashboard, IT Utilities, embedded Admin Consoles, read-only ServiceDesk workspace and Horizon placeholder.
- Kept the ServiceDesk endpoint configurable through SHELLOPS_SERVICEDESK_BASE_URL; no organization-specific URL is embedded.
- Kept API-key storage protected for the current Windows user with DPAPI-backed PowerShell credential serialization.
- Added a double-click launcher, static PowerShell parser checks, GitHub Actions validation and updated installation/security documentation.
- Preserved the current-user privilege model; no automatic elevation was introduced.

## 0.1.1 — Unreleased

- Earlier public-preview cleanup separating the standalone ServiceDesk module from the trimmed core application.

## 0.1.0 — Public preview

- Initial ShellOps public-preview packaging.
