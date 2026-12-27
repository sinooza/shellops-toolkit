# Feature inventory

| Workspace | Current behavior | Dependencies and limitations |
|---|---|---|
| Dashboard | Local workstation, user, domain/workgroup, OS and PowerShell summary | Local machine only |
| Ping | Asynchronous ping, reply timing/address/TTL, packet count and continuous mode | Network reachability and ICMP policy |
| DNS lookup | Resolves a supplied host or address | Uses workstation resolver configuration |
| System information | Displays local system information | Local queries only |
| Network information | Displays local adapters, addresses, gateway and DNS information | Local queries only |
| Dameware MRC | Launches a locally installed client and copies the target for manual pasting | Dameware must be installed locally |
| Admin Consoles | Hosts DHCP, AD Users and Computers, and Print Management MMC windows | Corresponding RSAT / Windows management components; embedding is best-effort |
| ServiceDesk | Read-only request list, paging, filtering, request lookup/details, credential test/save/remove | ManageEngine SDP on-prem API v3 endpoint and technician API key; no mutation endpoints |
| Horizon Tools | Displays a dedicated future VDI support workspace | Placeholder only; no live broker queries or remote actions |

ShellOps does not automatically elevate. Consoles and tools inherit the current Windows user's permissions.
