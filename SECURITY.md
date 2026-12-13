# Security policy

## Supported versions

ONYX is developed on the `master` branch. Security fixes are applied there and
in the current release line.

| Version | Supported |
| --- | --- |
| Current ONYX | :white_check_mark: |
| Pre-ONYX legacy tree | :x: |

## Reporting a vulnerability

Report vulnerabilities privately through the repository's GitHub security
advisory feature when available, or open an issue without exploit details and
ask for a private channel. Do not post credentials, private keys, session
tokens or personal data in an issue.

### What to report

- Unauthorized command execution through an ONYX script, installer action,
  backend request or Quickshell IPC handler.
- Privilege or authentication flaws in the greetd/greeter integration.
- Unsafe GRUB, session or system-configuration writes.
- Credential exposure in configuration files, logs, screenshots or default
  values.
- Vulnerabilities in declared dependencies that affect ONYX at runtime.

### Response

We aim to acknowledge a report within 48 hours, agree on a disclosure timeline,
and credit the reporter unless anonymity is requested.

Thank you for helping keep ONYX secure.
