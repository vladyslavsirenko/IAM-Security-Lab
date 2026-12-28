# Hybrid AD & Entra ID access review 🔍🛡️

## 1. Scenario
- **Lab environment:** On-premises Active Directory (`lab.local`, Windows Server 2022 DC from [Week 3](../../windows-server-ad-lab)) paired with cloud-only Microsoft Entra ID (`Northwind Health`, from [Week 5](../../conditional-access)).
- **Scope:** 17 AD user accounts (excluding `Guest` and `krbtgt`), 7 custom AD security groups, 5 privileged AD groups, 6 Entra ID accounts, 2 cloud security groups, and Entra ID app registrations.

> After reviewing a simulated HR export in [Week 1](../README.md) and automating JML in [Week 4](../../powershell-jml-automation), **I ran a live access review against my own AD and Entra ID lab environments**, caught both seeded and real configuration gaps, remediated the AD findings with PowerShell, and verified every change with before/after CSV exports.

**Goal for this lab:**
- Export user access, recursive privileged group membership, and group ownership from `lab.local` using read-only PowerShell.
- Audit cloud group ownership, role assignments, break-glass setup, and app registrations in Microsoft Entra ID.
- Rate each finding by risk, remediate the AD issues with a repeatable script, and verify the delta with `before/` and `after/` evidence.

*Date of Lab: 28 December 2026*

---

### 📂 Audit scripts & evidence

| Artifact | Path | Purpose |
| :--- | :--- | :--- |
| Audit script (read-only) | [`Export-ADAccessReview.ps1`](scripts/Export-ADAccessReview.ps1) | Exports users, recursive privileged memberships (`Direct` vs `Nested`), and custom group `ManagedBy` owners |
| Remediation script | [`Remediate-ADFindings.ps1`](scripts/Remediate-ADFindings.ps1) | Removes nested admin escalation, strips excess groups, quarantines expired contractor, clears `PasswordNeverExpires`, assigns `ManagedBy` |
| Baseline CSV exports | [`evidence/before/`](evidence/before/) | 3 CSV snapshots captured before remediation (`ad-users-access.csv`, `ad-privileged-members.csv`, `ad-groups-inventory.csv`) |
| Post-fix CSV exports | [`evidence/after/`](evidence/after/) | 3 CSV snapshots verifying every AD remediation |

![Before remediation PowerShell audit summary and nested Domain Admins hit](screenshots/01-before-audit-summary.png)

---

### 🎯 Findings & risk rating

| ID | Environment | Finding | Risk | Owner | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `AR-01` | AD (`lab.local`) | **Nested privilege escalation:** `mnowak` (IT Support) gained effective `Domain Admins` and local `Administrators` access through a forgotten nested group (`Temp-Migration-Access`) | **Critical❗** | IT Security / AD Admin | **Fixed ✅** |
| `AR-02` | AD (`lab.local`) | **Cross-department privilege creep:** `j.doe` (`OU=Finance`) held `Finance-Readers`, `HR-Admins`, and `Sales-Managers` at the same time | **High** | Finance / HR / Sales Managers | **Fixed ✅** |
| `AR-03` | AD (`lab.local`) | **Over-privileged unowned NHI:** `svc-legacy-backup` belonged to `IT-Admins`, had `PasswordNeverExpires = True`, and had an empty `Description` (no owner or scope) | **High** | IT Operations (`d.miller`) | **Partially fixed** (removed `IT-Admins`, logged owner; migrate to gMSA) |
| `AR-04` | AD (`lab.local`) | **Expired contractor still active:** `p.kowalczyk` (`contract ended 2026-09-30`) stayed `Enabled = True` in `OU=Sales` with `Sales-Managers` access ~90 days past termination | **High** | Sales Manager / IT Ops | **Fixed ✅** |
| `AR-05` | Entra ID (`Northwind Health`) | **Break-glass governance gaps:** only 1 emergency account (`bg-admin-01`) exists (single point of failure), `SG-CA-BreakGlass-Exclude` is a standard security group (bypass risk via `Groups Administrator`), and the tenant owner's `Global Administrator` role sits on a personal email | **High** | Cloud Identity Admin | **Documented** (requires P1/P2 cutover & 2nd break-glass account) |
| `AR-06` | AD (`lab.local`) | **Non-expiring passwords on human accounts:** 9 standard users from Week 3 (`j.doe`, `a.smith`, `b.johnson`, `e.watson`, `d.miller`, `c.brown`, `e.davis`, `f.wilson`, `g.taylor`) had `PasswordNeverExpires = True` | **Medium** | AD Admin | **Fixed ✅** |
| `AR-07` | AD (`lab.local`) | **Missing group ownership and AD hygiene gaps:** all 7 custom security groups had `ManagedBy = UNASSIGNED`; disabled user `h.white` stayed in `OU=Sales` instead of `OU=Disabled_Users`; `g.taylor` holds both `Sales-Representatives` and `Sales-Managers`; 10 Week 3 accounts lack `Department`/`Title` attributes | **Medium** | IT Operations (`d.miller`) | **Partially fixed** (`ManagedBy` set on all 6 active groups; hygiene backlog logged) |

**Clean checks verified in Entra ID (no action required):**
- `SG-Corporate-Users` has 1 assigned owner and `0` directory roles assigned (`No roles found`).
- `App registrations > All applications` returned `0` applications (no unmanaged cloud app credentials or rogue service principals).

---

### 🔧 Remediation & before/after results

Running [`Remediate-ADFindings.ps1`](scripts/Remediate-ADFindings.ps1) followed by a second run of [`Export-ADAccessReview.ps1`](scripts/Export-ADAccessReview.ps1) into `evidence/after/` confirmed every AD fix in one pass.

![After remediation PowerShell output and clean privileged group table](screenshots/02-after-audit-summary.png)

| Audit metric (`lab.local`) | Before (`evidence/before/`) | After (`evidence/after/`) | Delta |
| :--- | :---: | :---: | :--- |
| Total scoped users | 17 (15 enabled, 2 disabled) | 17 (14 enabled, 3 disabled) | `p.kowalczyk` disabled & quarantined |
| Privileged group memberships | 7 | 4 (`Administrator`, `d.miller`) | Removed 3 unauthorized hits |
| Nested privileged hits (`Domain Admins` / `Administrators`) | 2 (`mnowak`) | 0 | Deleted `Temp-Migration-Access` |
| Accounts with `PasswordNeverExpires = True` | 11 | 2 (`Administrator`, `svc-legacy-backup`) | Cleared on 9 human accounts |
| Custom security groups without owner (`ManagedBy`) | 7 | 0 | Assigned `d.miller` to all 6 active groups |

**Remaining backlog (tracked for next review cycle):**
1. Convert `svc-legacy-backup` to a Group Managed Service Account (`gMSA`) so its static non-expiring password is retired.
2. Move disabled account `h.white` from `OU=Sales` to `OU=Disabled_Users` with an offboarding note, backfill `Department`/`Title` on Week 3 users, and confirm with the Sales Manager whether `g.taylor` still needs `Sales-Representatives` alongside `Sales-Managers`.
3. Add a second Entra ID break-glass account (`bg-admin-02`) and switch break-glass exclusions to direct user objects or a role-assignable group before enabling live Conditional Access.

---

### ⚠️ What could go wrong

- **Auditing `MemberOf` without `-Recursive`:**
  > In `ad-users-access.csv`, `mnowak`'s direct `Groups` field only showed `Temp-Migration-Access; IT-Helpdesk`. A flat export completely hid his effective `Domain Admins` and `Administrators` rights.
  
  > **Fix:** Always run `Get-ADGroupMember -Recursive` on Tier-0 groups (`Domain Admins`, `Enterprise Admins`, `Administrators`, `Account Operators`) and tag `Direct` vs `Nested` assignments.

- **Revoking service account rights during business hours without testing:**
  > Stripping `IT-Admins` from `svc-legacy-backup` immediately can break nightly backups if the job depends on an admin share or service permission.
  
  > **Fix:** In production, identify the exact least-privilege permissions from event logs first, test in staging, and schedule the cutover inside a change window with a rollback ticket.

- **Relying on `LastLogonDate` for inactivity in multi-DC domains:**
  > `LastLogonDate` (`lastLogonTimestamp`) only replicates across Domain Controllers every 9 to 14 days by default.
  
  > **Fix:** Use `LastLogonDate` for 90-day stale reports, and query `lastLogon` across every DC when you need exact real-time login timestamps during an incident.

---

## 💡 What I learned:

### Nested groups are the easiest place to hide privilege escalation.
When I looked at `ad-users-access.csv`, `mnowak` looked like a regular helpdesk user with two groups. Only after running [`Get-ADGroupMember -Recursive`](https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-adgroupmember) did `mnowak` show up twice in `ad-privileged-members.csv` (in both `Domain Admins` and `Administrators`, since `Domain Admins` is nested inside `Administrators`).

❗ **An access review that only reads direct `MemberOf` misses indirect Tier-0 paths.**

### Real audits always uncover unplanned drift from earlier work.
I expected the audit to catch only the 4 test anomalies. Instead, the CSV export immediately flagged 9 human users from Week 3 with `PasswordNeverExpires = True`, 6 custom groups with no `ManagedBy` owner, `h.white` left disabled inside `OU=Sales`, and `g.taylor` holding two overlapping Sales roles. Writing an automated baseline check beats relying on memory of how accounts were created weeks earlier.

### Service accounts need ownership and gMSA, not static admin rights.
Just like the unowned AI agent in [non-human-identity](../../non-human-identity), `svc-legacy-backup` sat in `IT-Admins` with no owner in `Description` and a static non-expiring password. Per Microsoft's [Group Managed Service Accounts docs](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/group-managed-service-accounts/group-managed-service-accounts/group-managed-service-accounts-overview), migrating scheduled jobs to gMSA eliminates manual password rotation and stops static credential theft.

### Checking group roles vs tenant directory roles in Microsoft Entra ID.
During the cloud check, viewing `Roles and administrators` inside a specific group (`SG-Corporate-Users`) only shows roles assigned to that group. Auditing privileged access in Entra ID requires checking directory-level assignments under [Microsoft Entra built-in roles](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/permissions-reference) and enforcing [privileged access security controls](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/best-practices) like dual break-glass accounts and dedicated cloud-only admin UPNs.

### Main takeaway.
An access review is only useful when it ends with verified remediation. **Exporting raw evidence before changes, running a scoped fix script, and exporting the exact same metrics afterward proves the risk is gone instead of just written in a report.** ❗

---

## 🔧 What I'd improve
- Automate Entra ID exports via Microsoft Graph PowerShell (`Get-MgUser`, `Get-MgDirectoryRoleMember`, `Get-MgApplication`) so both AD and Entra ID data land in one combined quarterly review script.
- Add an automated check for `AdminCount = 1` (SDProp protected accounts) in AD to catch former admins who still have broken ACL inheritance after being removed from Tier-0 groups.
- Add `-WhatIf` dry-run support and CSV change logging to `Remediate-ADFindings.ps1` before running remediation against a production directory.
