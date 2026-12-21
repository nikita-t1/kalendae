# Security notes for the development preview

Use disposable accounts and calendars on a private test network. This build has not received a security review. A dedicated reporting address has not been configured. Report a suspected vulnerability privately to the operator or maintainer. Include the revision, component, expected behavior and a minimal reproduction with dummy data. Keep real credentials, event contents and private URLs out of public issues.

## Operator checklist

- Run behind trusted HTTPS with one explicit APP_URL. Keep PostgreSQL private. Use independent random setup and database secrets. Remove the setup token and recreate the application service once the administrator exists.
- Use one revocable app password per DAV client. A browser session lasts up to 30 days. Android and DAV credentials expire after 365 days. Revoke lost credentials under Settings. Revoking access cannot erase copies already downloaded to an offline device.
- Anyone who can reach a secret feed URL can read its event details. Keep URLs out of logs, chat, shell history and screenshots. Revoke a leaked feed promptly. Upstream subscription URLs are stored in the database in plaintext, including any query tokens. Use only disposable upstream credentials in this build.
- Protect the server disk, database backups and client devices. SQLite and IndexedDB contain readable event data. Calendar content is not end-to-end encrypted. Wait until changes sync before removing site storage, uninstalling or switching accounts.
- After restoring a backup, keep clients disconnected until old sessions, app passwords, calendar shares and publication links have been reviewed. Restoring a backup can undo revocation.

Before wider access, audit dependency versions and licenses, proxy behavior, login throttling, request and recurrence bounds, untrusted subscriptions, local data isolation, backup recovery and revocation across devices.
