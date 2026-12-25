# Documentation

Start here. Each document has a status line and uses three labels:

- **Implemented**: the code is in `main`.
- **In review**: an open pull request adds it.
- **Planned**: an open issue describes it; no PR yet.

| Document | What it covers |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | Stack, layers, project layout, runtime flows, error handling, testing, CI |
| [SCREENS.md](SCREENS.md) | Every screen: layout, actions, states, and the status of each screen |
| [ROADMAP.md](ROADMAP.md) | Work by phase, with status and links to issues and pull requests |
| [DATA_MODEL.md](DATA_MODEL.md) | `bible.db` and `user.db` schemas, versioning, search and Hebrew tables |
| [SYNC.md](SYNC.md) | Accounts, Firebase, and the sync protocol (Phase 4) |
| [SECURITY_AND_PRIVACY.md](SECURITY_AND_PRIVACY.md) | Storage, backups, permissions, crash reports, privacy |
| [DECISIONS.md](DECISIONS.md) | Short log of architecture decisions |

The static HTML prototype in [prototype/](../prototype/README.md) shows every screen and flow in [SCREENS.md](SCREENS.md), with sample data only.

## Conventions

1. **Docs match the code and the open PRs.** When a change moves a feature from Planned to In review or Implemented, update the status here in the same PR.
2. **Link to issues and pull requests by number**, for example `#31`.
3. **Do not rewrite history in [DECISIONS.md](DECISIONS.md).** Add a new row. A later row may replace an older one.
4. **Update the "Last updated" date** at the top of a document when you edit it.
