# IAM & IT Operations Lab

![Windows Server 2022](https://img.shields.io/badge/Windows%20Server-2022-0078D6?style=flat-square&logo=windows&logoColor=white)
![Active Directory](https://img.shields.io/badge/Active%20Directory-AD%20DS%20%2F%20GPO-1E40AF?style=flat-square)
![PowerShell](https://img.shields.io/badge/PowerShell-JML%20%26%20Audit-5391FE?style=flat-square&logo=powershell&logoColor=white)
![Microsoft Entra ID](https://img.shields.io/badge/Microsoft%20Entra%20ID-Conditional%20Access-0078D4?style=flat-square&logo=microsoftazure&logoColor=white)
![OAuth 2.0 / OIDC](https://img.shields.io/badge/Auth-OAuth%202.0%20%2F%20OIDC-0F766E?style=flat-square)
![IAM](https://img.shields.io/badge/IAM-RBAC%20%2F%20SoD%20%2F%20NHI-374151?style=flat-square)

## Overview

Hands-on Active Directory, PowerShell, and Microsoft Entra ID lab built for **IT Support, IT Operations, and Junior IAM** roles. Every folder contains verifiable outputs: Windows Server 2022 administration, CSV-driven Joiner-Mover-Leaver (JML) automation, live AD and Entra ID access reviews with before/after remediation, Conditional Access design, RBAC/SoD cleanup, and OAuth 2.0 / OIDC troubleshooting.

## Lab Architecture

![On-Premises Active Directory and Microsoft Entra ID Lab Architecture](./diagrams/lab-architecture.png)

Two separate environments: an on-premises Windows Server 2022 Domain Controller (`lab.local`) managed with PowerShell JML and audit scripts, and a standalone Microsoft Entra ID tenant (`Northwind Health`) for cloud identity, MFA log triage, and Conditional Access design. *(Source: [diagrams/lab-architecture.drawio](./diagrams/lab-architecture.drawio))*

---

## Lab Index & Outcomes

| Lab | Task Performed | Key Outcome / Evidence |
| :--- | :--- | :--- |
| **[access-review/ad-entra-lab-audit](./access-review/ad-entra-lab-audit)** | Ran a live PowerShell and Entra ID access review across `lab.local` and `Northwind Health`, then remediated AD findings (Live Lab Audit) | Caught 7 findings (including nested `Domain Admins` escalation and 9 `PasswordNeverExpires` users); cut privileged hits from 7 to 4 and unowned groups from 7 to 0 with `before/` and `after/` CSVs |
| **[conditional-access](./conditional-access)** | Set up a cloud-only Entra ID tenant (`Northwind Health`), traced MFA sign-in logs, and designed 4 Conditional Access policies | Verified `50055 -> 50072 -> MFA` log chain, break-glass `Global Administrator` setup, and full `CA001` to `CA004` rollout/rollback plan with 10 sanitized screenshots |
| **[powershell-jml-automation](./powershell-jml-automation)** | Automated Joiner, Mover, Leaver, and 90-day inactivity reporting in PowerShell | 4 tested `.ps1` scripts with CSV role mapping, duplicate checks, legacy group removal, and console screenshots |
| **[windows-server-ad-lab](./windows-server-ad-lab)** | Deployed Windows Server 2022 DC (`lab.local`) with DNS, OUs, RBAC groups, and GPOs | Structured 4-department directory, naming conventions, and root-linked brute-force lockout policy (5 attempts / 30 min) |
| **[non-human-identity](./non-human-identity)** | Audited an unowned AI agent (`svc-supportbot`) and investigated anomalous access logs | Caught 1,900 ePHI records read in 4 minutes from an unauthorized IP (`198.51.100.77`) and 2 unapproved refunds; defined 5 NHI controls |
| **[access-review](./access-review)** | Reconciled HR termination records against Patient Admin Portal users (HR-to-Portal Case Study) | Isolated 2 compromised leaver accounts (including 1 Admin), 1 shared support login, and 1 orphaned admin; built containment plan |
| **[rbac](./rbac)** | Audited Billing system permissions and designed a Least Privilege role matrix | Removed 13 excess permissions and 2 toxic SoD combinations with a parallel-run migration plan and 2-hour JIT admin access |
| **[sso-signin-flow](./sso-signin-flow)** | Captured and traced a live Google -> Atlassian OAuth 2.0 / OIDC sign-in flow | Sanitized exposed session token from raw capture; published 12-step HTTP `302/303` log (`PKCE S256`) and sequence diagram |

---

## Technical Stack

- **Infrastructure & Directory:** Windows Server 2022, Active Directory (AD DS, OUs, GPO), DNS, VirtualBox
- **Automation & Data:** PowerShell (`ActiveDirectory` module, recursive group queries, CSV pipelines, hash-table mapping), Git, JSON
- **Cloud Identity (Azure):** Microsoft Entra ID, Conditional Access (`CA001` to `CA004`), Security Defaults, Break-Glass Governance, Entra Sign-in Logs
- **Identity & Auth:** RBAC, Joiner-Mover-Leaver (JML), Segregation of Duties (SoD), Non-Human Identities (NHI), Just-in-Time (JIT) Access, OAuth 2.0, OIDC (`PKCE S256`)
- **Investigation & Governance:** AD & Entra ID Access Reviews, Before/After Remediation Audits, HTTP Log Analysis (Browser DevTools), OWASP Risk Rating, Incident Containment

---

## What I Learned

### Flat AD exports hide nested Tier-0 access
In the Week 6 access review, `ad-users-access.csv` showed `mnowak` with only two groups (`Temp-Migration-Access` and `IT-Helpdesk`). A flat `MemberOf` check missed that `Temp-Migration-Access` was nested inside `Domain Admins`, which gave a helpdesk account full domain control and local `Administrators` rights. Running `Get-ADGroupMember -Recursive` and tagging `Direct` vs `Nested` assignments caught both escalation paths immediately.

### Automation without validation scales mistakes
During Week 4, a misspelled HR CSV header (`Tittle`) and a leading space before a job title broke group mapping, and running `Search-ADAccount -AccountInactive` flagged brand-new accounts with empty `LastLogonDate` values. Adding `.Trim()`, a `Get-ADUser` duplicate check, and an internal `$roleToGroup` hash table stopped bad HR data from touching AD permissions.

### Default settings leave silent gaps in cloud IAM
In Week 5, `Sign-in logs` showed `Previously satisfied` on an MFA-protected login because Entra ID reused an existing MFA claim from the session token. For risk-based policies (`CA004`), `Require MFA` alone lets a stolen session cookie pass unless you pair it with `Sign-in frequency = Every time`. The same review caught why a regular break-glass exclusion group can be bypassed by a `Groups Administrator` unless you use direct user exclusions or a role-assignable group.

---

## What I'd Improve

- **Hybrid sync & live Conditional Access:** activate an Entra ID P2 trial, connect `lab.local` via Microsoft Entra Connect, deploy `CA001` to `CA004` live in `Report-only` and `On` modes, and test `CA002` with hybrid-joined endpoints.
- **Unified PowerShell audit:** combine `Export-ADAccessReview.ps1` with Microsoft Graph PowerShell (`Get-MgUser`, `Get-MgDirectoryRoleMember`, `Get-MgApplication`) so on-premises and cloud evidence export in one run.
- **Harder AD remediation controls:** migrate `svc-legacy-backup` to a Group Managed Service Account (`gMSA`), check `AdminCount = 1` for broken ACL inheritance on former admins, and add `-WhatIf` dry-run mode to `Remediate-ADFindings.ps1`.

---

## Completed Milestones

- [x] **Week 1:** IAM Access Review & Compromised Leaver Containment (`access-review`)
- [x] **Week 2:** RBAC Matrix, SoD Remediation & Parallel-Run Migration (`rbac`)
- [x] **Week 3:** Non-Human Identity (AI Agent) Audit, Live OAuth 2.0/OIDC Trace & Windows Server 2022 AD DC (`non-human-identity`, `sso-signin-flow`, `windows-server-ad-lab`)
- [x] **Week 4:** PowerShell Joiner-Mover-Leaver Automation & Stale Account Reporting (`powershell-jml-automation`)
- [x] **Week 5:** Cloud Identity: Microsoft Entra ID tenant setup, MFA sign-in logs, and Conditional Access policy design (`conditional-access`)
- [x] **Week 6:** AD & Entra ID Access Review, PowerShell Remediation & Portfolio Architecture (`access-review/ad-entra-lab-audit`, `diagrams`)

*Related lab repository: [Linux-Operations-Lab](https://github.com/vladyslavsirenko/Linux-Operations-Lab) (Ubuntu CLI & Bash log triage automation).*