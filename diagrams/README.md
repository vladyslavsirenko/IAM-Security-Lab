# \# Diagrams

# 

# Architecture and authentication flow diagrams for the \[IAM \& IT Operations Lab](../README.md).

# 

# \## Diagram Index

# 

# | Diagram | Source / File | Linked Lab | What It Covers |

# | :--- | :--- | :--- | :--- |

# | \*\*Lab Environment Architecture\*\* | \[`lab-architecture.png`](./lab-architecture.png) · \[`lab-architecture.drawio`](./lab-architecture.drawio) | \[Root README](../README.md) · \[AD \& Entra Access Review](../access-review/ad-entra-lab-audit/README.md) | Two standalone lab environments: on-premises AD (`lab.local`) with PowerShell JML/audit automation, Microsoft Entra ID (`Northwind Health`), and governance evidence |

# | \*\*OAuth 2.0 / OIDC Sign-In Sequence\*\* | \[`sso-signin-flow.png`](./sso-signin-flow.png) | \[SSO Sign-In Flow](../sso-signin-flow/README.md) | Live 12-step Google IdP to Atlassian SP sign-in trace (`PKCE S256`, `302/303` redirects, and server-side code exchange) |

# 

# \---

# 

# \## 1. Lab Environment Architecture

# 

# Shows the separation between the on-premises Windows Server 2022 Domain Controller (`lab.local`) and the standalone Microsoft Entra ID tenant (`Northwind Health`), along with PowerShell JML/remediation scripts, break-glass controls, and how both environments feed into the Week 6 access review.

# 

# !\[On-Premises Active Directory and Microsoft Entra ID Lab Architecture](./lab-architecture.png)

# 

# \*Editable source: \[`lab-architecture.drawio`](./lab-architecture.drawio) (created in draw.io).\*

# 

# \---

# 

# \## 2. OAuth 2.0 / OIDC Sign-In Flow

# 

# Maps the live browser capture from `id.atlassian.com` through `accounts.google.com` back to `home.atlassian.com`, highlighting the authorization code + PKCE `S256` redirect chain and the hidden back-channel token exchange.

# 

# !\[Google to Atlassian OAuth 2.0 / OIDC Sign-In Sequence Diagram](./sso-signin-flow.png)

