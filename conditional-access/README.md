# Microsoft Entra ID & Conditional Access policy design ☁️🔐

## 1. Scenario
- **Lab environment:** Cloud-only Microsoft Entra ID tenant (`Northwind Health`, domain sanitized as `northwindhealth.onmicrosoft.com`), region `Poland` (EU Model Clause), built as the cloud stage after [Week 3 AD DS](../windows-server-ad-lab) and [Week 4 PowerShell JML](../powershell-jml-automation).
- **License baseline:** Microsoft Entra ID Free (`No account skus found`).

> After building on-premises Active Directory and automating JML with PowerShell, **I set up a cloud identity tenant in Microsoft Entra ID**, traced real MFA sign-in logs under `Security defaults`, and designed a **4-policy Conditional Access architecture** ready for production cutover.

**Goal for this lab:**
- Provision cloud-only users, security groups, and a permanent break-glass `Global Administrator`.
- Test an interactive browser login and trace the raw event sequence in `Sign-in logs`.
- Design `CA001` to `CA004` with business justifications, license boundaries, `Report-only` rollout, and rollback steps.

*Date of Lab: 15 December 2026*

---

### 📂 Lab setup & tenant baseline

![Security defaults enabled in Entra ID Properties](screenshots/01-entra-security-defaults-enabled.png)

![Entra ID Free license baseline](screenshots/02-entra-license-free-tier.png)

- **Active protection:** `Security defaults = Enabled`.
- **License limit:** Entra ID Free covers users, groups, `Security defaults`, and basic sign-in logs. Live Conditional Access needs **Entra ID P1** (plus **Intune** for device compliance and **Entra ID P2** for risk-based policies), so `CA001` to `CA004` are documented here as an implementation design.

**Cloud users and security groups (`Northwind Health`):**

![Entra ID users list for Northwind Health](screenshots/03-entra-users-overview.png)

| Display name | UPN prefix | Department | Purpose in lab | Security group |
| :--- | :--- | :--- | :--- | :--- |
| Anna Kowalska | `anna.kowalska` | Finance | Finance Analyst (MFA sign-in test user) | `SG-Corporate-Users` |
| Marek Nowak | `marek.nowak` | Human Resources | HR Specialist (standard user) | `SG-Corporate-Users` |
| Piotr Zielinski | `piotr.zielinski` | IT Operations | IT Support Engineer (pilot candidate) | `SG-Corporate-Users` |
| Katarzyna Wisniewska | `katarzyna.wisniewska` | Operations | Operations Lead (future elevated user) | `SG-Corporate-Users` |
| Break-Glass Admin 01 | `bg-admin-01` | IT Security | Cloud-only emergency admin | `SG-CA-BreakGlass-Exclude` |

![Entra ID security groups](screenshots/04-entra-security-groups.png)

![SG-Corporate-Users direct members](screenshots/05-group-corporate-users-members.png)

![SG-CA-BreakGlass-Exclude direct members](screenshots/06-group-breakglass-exclude-members.png)

`bg-admin-01` sits outside `SG-Corporate-Users` and holds a **direct, permanent `Global Administrator` role** with zero dependency on PIM or on-premises sync.

![Break-Glass Admin 01 Global Administrator assignment](screenshots/07-breakglass-global-admin-role.png)

---

### 🎯 Conditional Access policies (CA001 to CA004)

`Security defaults` enforce baseline MFA, but they allow no custom exclusions, IP rules, device compliance checks, or staged rollouts. Conditional Access replaces `Security defaults` (both cannot run together).

| Policy ID | Name | Target users | Excluded | Target resources | Conditions | Access control | License |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `CA001` | Require MFA for all users | All users (pilot: `SG-Corporate-Users`) | `bg-admin-01` | All resources | Any location, all client apps | Grant: Require MFA | Entra ID P1 |
| `CA002` | Require compliant or hybrid joined device | All users | `bg-admin-01` | All resources | Platforms: Windows, macOS, iOS, Android | Grant: Compliant device OR Entra hybrid joined | Entra ID P1 + Intune |
| `CA003` | Restrict admin portals to trusted locations | `Global Administrator`, `Security Administrator` | `bg-admin-01` | Microsoft Admin Portals | Locations: Any; Exclude: `Warsaw-HQ-Trusted-IPs` | Block access | Entra ID P1 |
| `CA004` | Require MFA for risky sign-ins | All users | `bg-admin-01` | All resources | Sign-in risk: Medium, High | Grant: Require MFA + Session: `Sign-in frequency = Every time` | Entra ID P2 |

**Business justifications:**
- **`CA001` (Core Week 5 policy):** Leaked passwords remain the top entry vector for cloud tenants. Enforcing MFA (Microsoft Authenticator number matching or FIDO2 passkeys over SMS) on all human logins stops password spray and credential stuffing.
- **`CA002`:** Passwords and MFA do not stop token theft on unmanaged personal machines. Requiring an Intune-compliant or hybrid-joined device verifies disk encryption, OS patches, and endpoint protection. *(Legacy `Device state` condition is deprecated; use Grant controls + `Filter for devices`.)*
- **`CA003`:** Admin portals (`Azure Portal`, `Entra admin center`, `M365 admin center`) control tenant-wide roles and policies. Restricting them to static office or VPN egress IPs blocks remote attackers using stolen admin logins.
- **`CA004`:** Entra ID Protection flags anonymous IPs, atypical travel, and malware-linked networks. Pairing `Require MFA` with `Sign-in frequency = Every time` forces a fresh prompt and stops stolen session replay.

---

### 🛡️ Break-glass rules, rollout & rollback

**Break-glass safeguards:**
- Keep **2 cloud-only accounts** (`bg-admin-01`, plus `bg-admin-02` before production) on `*.onmicrosoft.com` with permanent `Global Administrator` rights and FIDO2 hardware keys in separate safes.
- Exclude break-glass user objects **directly** in each policy, or use a **role-assignable group** (`isAssignableToRole = true`) so a `Groups Administrator` cannot edit the exclusion group.
- Fire a P1 Azure Monitor / SIEM alert on any `SigninLogs` event for either break-glass account.

**Phased rollout:**
1. **Pre-flight (Day 0):** Verify `bg-admin-01` login in Incognito, export `User registration details`, and check 30 days of `Sign-in logs` for legacy auth (`IMAP`, `POP3`, `SMTP`, Basic Auth).
2. **Report-only (Days 1 to 14):** Deploy `CA001` to `CA004` in `Report-only`. Check `Sign-in logs > Report-only`, the `Insights and reporting` workbook, and run the **What If** tool (`anna.kowalska` -> MFA, `bg-admin-01` -> Not applied, external IP to admin portal -> Block).
3. **Pilot (Days 15 to 21):** Scope `CA001` to a pilot group (`piotr.zielinski`, `anna.kowalska`) and switch it to `On`. Confirm `Conditional Access: Success` in logs.
4. **Cutover (Day 22):** Expand `CA001` to `All users` and disable `Security defaults` inside the same change window. Enable `CA003`, then `CA002` (once Intune enrollment hits 100%), then `CA004` (with P2).

**Rollback procedure (under 2 minutes):**
1. Sign in via Incognito as `bg-admin-01`.
2. Open `Microsoft Entra ID > Protection > Conditional Access > Policies`.
3. Switch the faulty policy from `On` to `Report-only` (or `Off`) and click `Save`.
4. Confirm logins recover in `Sign-in logs` and log the root cause before re-enabling.

---

### 🔍 Sign-in log verification

I ran a first-time Incognito login as `anna.kowalska` into `Azure Portal` from Warsaw, Poland, and checked `Monitoring > Sign-in logs`.

![Entra ID Sign-in logs overview showing 50055, 50072, 50140, and MFA success](screenshots/08-entra-signin-logs-overview.png)

| Time (CET) | Status | Error code | Auth requirement | Conditional Access | What happened |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `17:42:09` | Interrupted | `50055` | Single-factor | Not Applied | Forced temp password change on first login |
| `17:42:43` | Interrupted | `50072` | Multifactor | Not Applied | `Security defaults` triggered MFA enrollment |
| `17:43:55` | Interrupted | `50140` | Single-factor | Not Applied | Standard `Keep me signed in` prompt (normal UI step) |
| `17:43:57` | Success | `0` | Single-factor | Not Applied | Initial browser token issued for `Azure Resource Manager` (`116ms`) |
| `17:47:10` | Success | `0` | Multifactor | Not Applied | `Azure Portal` required MFA; passed via `Previously satisfied` claim |

![Sign-in details showing single-factor authentication at 17:43:57](screenshots/09-signin-details-single-factor.png)

![Authentication details showing MFA requirement previously satisfied at 17:47:10](screenshots/10-signin-details-mfa-satisfied.png)

❗ Every row shows `Conditional Access: Not Applied`, confirming the MFA check came from `Security defaults` on the Free tier.

---

### ⚠️ What could go wrong

- **Turning on `CA001` on day one with no prep:**

> Unprepared staff get stuck on MFA registration and flood helpdesk. Worse, non-human service accounts and legacy scripts cannot approve MFA pushes and break immediately.

Inventory service accounts first (see [non-human-identity](../non-human-identity)), run a 14-day MFA registration campaign, and start in `Report-only` + a pilot group.

- **Reusing a stolen MFA session under `CA004`:**

> At `17:47:10`, Entra ID accepted `Previously satisfied` from an existing session token. If an attacker steals that cookie via AiTM phishing, `Require MFA` alone lets the stolen claim pass.

Pair `CA004` with `Session > Sign-in frequency = Every time` so risky logins force a new MFA check.

- **Admin lockout from dynamic IPs (`CA003`) or missing Intune enrollment (`CA002`):**

> A rotating ISP IP in `Warsaw-HQ-Trusted-IPs` locks out admins, and turning on `CA002` before Intune enrollment blocks every corporate laptop.

Use static egress IPs plus a backup VPN IP for `CA003`, verify 100% Intune compliance before `CA002`, and exclude both break-glass accounts.

---

## 💡 What I learned:

### `Previously satisfied` leaves a gap in risk policies.
Checking `anna.kowalska`'s `17:47:10` login in `Authentication Details` showed `Previously satisfied` instead of an MFA method name. Reading Microsoft's [sign-in frequency docs](https://learn.microsoft.com/en-us/entra/identity/conditional-access/howto-conditional-access-session-lifetime) made it clear: an existing MFA claim in a session token satisfies `Grant: Require MFA` without re-prompting. For risky logins (`CA004`), you must add `Sign-in frequency = Every time` to force fresh verification.

### A regular security group is an unsafe break-glass exclusion.
I built `SG-CA-BreakGlass-Exclude` as a standard Assigned group, then checked Microsoft's [emergency access](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/security-emergency-access) and [role-assignable group](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/groups-concept) docs. Any `Groups Administrator` can modify a standard security group and add themselves to skip Conditional Access. 

❗ **In production, exclude break-glass users directly or lock the exclusion group with `isAssignableToRole = true`.**

### Raw error codes beat guessing during log triage.
In `Sign-in logs`, `Interrupted` rows first looked like failed logins or attacks. Mapping them against the [Entra ID error code reference](https://learn.microsoft.com/en-us/entra/identity-platform/reference-error-codes) (`50055` expired password, `50072` MFA enrollment, `50140` KMSI prompt) and the [sign-in logs overview](https://learn.microsoft.com/en-us/entra/identity/monitoring-health/concept-sign-ins) showed how to separate normal first-login steps from real blocks.

### Security defaults and Conditional Access do not stack.
Per the [Security defaults](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults) and [Conditional Access](https://learn.microsoft.com/en-us/entra/identity/conditional-access/overview) docs, both cannot stay on at once. The safe sequence is to test rules in [Report-only mode](https://learn.microsoft.com/en-us/entra/identity/conditional-access/concept-conditional-access-report-only), run a pilot, switch `CA001` to `On`, and turn off `Security defaults` inside the same change window.

### Main takeaway.
Turning on MFA is easy; **rolling out Conditional Access without breaking service accounts or locking out admins takes staged testing.** Checking logs, locking down break-glass exclusions, and writing a 2-minute rollback plan matter just as much as the policy rules. ❗

---

## 🔧 What I'd improve
- Activate a 30-day **Entra ID P2 trial** to deploy `CA001` and `CA003` live, capture **What If** screenshots, and verify `Conditional Access: Success / Failure` directly in `Sign-in logs`.
- Add a second break-glass account (`bg-admin-02`) with FIDO2 keys and send `SigninLogs` to Log Analytics with a KQL alert firing on any break-glass login.
- Sync the on-premises `lab.local` domain from [Week 3](../windows-server-ad-lab) via Microsoft Entra Connect to test `CA002` with `Hybrid Entra joined` devices.
