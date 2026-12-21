# Security policy

## Reporting a vulnerability

Please **do not open a public issue** for a security problem.

Use GitHub's private reporting instead: on the repository page open **Security**, then **Report a vulnerability**. Describe what you found, how to reproduce it, and what you think the impact is. We will reply as soon as we can, agree on a fix, and credit you in the release notes if you want.

## What is in scope

The app keeps data on the device and, until accounts arrive in Phase 4, talks to no server. Reports about these are most useful:

- Anything that could expose a user's notes, settings or reading history to another app or person.
- Unsafe handling of links, deep links or notification contents.
- Secrets or personal data committed to the repository.
- Weaknesses in the build or CI workflows.

## Supported versions

The project has not had a public release yet. Once it has, only the latest release is supported.

## Our approach

See [docs/SECURITY_AND_PRIVACY.md](docs/SECURITY_AND_PRIVACY.md) for how data is stored, what permissions the app asks for, and the privacy rules every change must follow.
