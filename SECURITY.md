# Security Policy

## Privacy & Security Model

- FolderMint operates locally on macOS with no accounts, cloud sync, or background uploads.
- Folder names, paths, bookmarks, custom icons, and icon backups stay inside `~/Library/Application Support/FolderMint/`.
- FolderMint never modifies or deletes files inside user-selected folders; it only reads/sets the folder's macOS custom icon metadata (`NSWorkspace.shared.setIcon(_:forFile:options:)`).
- Network access is limited to explicit user-initiated update checks over HTTPS (when `AppConfig.updateFeedURL` is configured).
- Analytics and crash reporting are disabled by default.

## Supported Versions

| Version | Supported |
| --- | --- |
| `1.0.x` | Yes |

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities. Instead, use GitHub's **Private Vulnerability Reporting** (Security → Advisories → Report a vulnerability) on this repository and include:

- macOS version and app version (`About → Copy Info`)
- Steps to reproduce or proof of concept
- Potential impact

You can expect an acknowledgement within a few days and a fix or mitigation plan as quickly as possible.
