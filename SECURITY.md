# Security Policy

## Supported Versions

| Version | Supported |
| --- | --- |
| `v2.0.x` | Yes |
| `v1.0.x` | Security fixes only (upgrade to `v2.0.x` recommended) |

## Security Architecture
- **Zero third-party runtime dependencies** across macOS, Windows, and Linux builds.
- **Zero network telemetry** — NovaPad does not phone home or collect personal data.
- **Clean-room MIT licensing** — no GPL-contaminated code included.
- **Scoped local storage** — configuration and bounded rotating logs (<1 MB) stay strictly inside `~/.config/novapad/`.

## Reporting a Vulnerability
Please **do not** disclose security vulnerabilities publicly in regular issues.
Use GitHub's **Private Vulnerability Reporting** (Security tab → *Report a vulnerability*) on `lutakrsh-a11y/NovaPad`, including:
1. Affected OS, architecture, and NovaPad version.
2. Reproduction steps or proof-of-concept.
3. Impact assessment.

We aim to acknowledge reports within 72 hours and ship a verified fix as quickly as possible.
