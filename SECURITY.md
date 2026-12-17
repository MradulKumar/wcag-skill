# Security Policy

## Supported versions

Only the latest commit on `main` is supported.

## Reporting a vulnerability

Please **do not open a public issue** for a security problem.

Use GitHub's private reporting: open this repository's **Security** tab and choose
**Report a vulnerability**. Only the repository owner can read it.

Include what you found, how to reproduce it, and the impact you expect. You can expect an
acknowledgement within 7 days, and a fix or a decision within 30 days.

## What counts

- `install.sh` or `scripts/` doing something unsafe (writing outside the target, running untrusted input).
- Skill or reference content that would steer an agent into insecure code or leak data.
- Workflow files in `.github/` that expose secrets or allow untrusted code to run with write access.

Wrong or outdated accessibility guidance is not a security issue. Open a normal issue or PR for that.
