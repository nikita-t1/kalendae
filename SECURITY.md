# Security notes for the development preview

Use disposable accounts and calendars on a private test network. This build has not received a security review. A dedicated reporting address has not been configured. Report a suspected vulnerability privately to the operator or maintainer. Include the revision, component, expected behavior and a minimal reproduction with dummy data. Keep real credentials, event contents and private URLs out of public issues.

## Operator checklist

- Run behind trusted HTTPS with one explicit APP_URL. Keep PostgreSQL private. Use independent random setup and database secrets. Remove the setup token and recreate the application service once the administrator exists.
- Use one revocable app password per DAV client. A browser session lasts up to 30 days. Android and DAV credentials expire after 365 days. Revoke lost credentials under Settings. Revoking access cannot erase copies already downloaded to an offline device.
- Anyone who can reach a secret feed URL can read its event details. Keep URLs out of logs, chat, shell history and screenshots. Revoke a leaked feed promptly. Upstream subscription URLs are stored in the database in plaintext, including any query tokens. Use only disposable upstream credentials in this build.
- Protect the server disk, database backups and client devices. SQLite and IndexedDB contain readable event data. Calendar content is not end-to-end encrypted. Wait until changes sync before removing site storage, uninstalling or switching accounts.
- After restoring a backup, keep clients disconnected until old sessions, app passwords, calendar shares and publication links have been reviewed. Restoring a backup can undo revocation.

Before wider access, audit dependency versions and licenses, proxy behavior, login throttling, request and recurrence bounds, untrusted subscriptions, local data isolation, backup recovery and revocation across devices.

## Private HTTP testing in alpha.5

The normal deployment uses one trusted HTTPS origin. Only use the HTTP exception with disposable accounts on an isolated network. Anyone able to intercept or change the traffic may obtain the password, session token, events, downloaded ICS and location requests. A private IP alone gives no protection against interception.

| Boundary | Current behavior |
|---|---|
| Server configuration | HTTP is accepted for localhost or 127.0.0.1. Setting `ALLOW_LAN_HTTP=true` also permits an HTTP APP_URL in 10/8, 172.16/12 or 192.168/16. This validates the configured origin. It neither restricts inbound source addresses nor opens ports. |
| Android | Login requires explicit local HTTP opt-in for those private IPv4 ranges or 127/8. The saved origin can be reused on restart. The request client validates the origin and disables redirects. |
| Platform | The Android manifest allows cleartext at application level for arbitrary test IPs. The allowlist is enforced in Dart. Audit any new networking path for the same restrictions. |
| Browser | Use HTTPS or loopback for secure-context APIs. Browser cookies are marked Secure on an HTTPS APP_URL. Use one canonical origin. |
| Upstream services | The exception does not apply to external subscriptions or weather. The server uses separate outbound rules. |

## Locations, exports and recovery

- Searching a city sends the query and interface language through the server to the provider. Selecting a result persists the place locally and sends its coordinates through the server for forecasts. Open-Meteo receives rounded coordinates and can observe the server IP. Results and query keys may remain in server memory after the one-hour reuse window. Turning the feature off removes the device selection and stops scheduled requests for it.
- A readable calendar can be downloaded by a viewer. The resulting file can include private details, links, notes, alarms and exceptions. It has no revocation mechanism. Choose a private destination and use synthetic events in tests. A secret subscription URL has different revocation behavior.
- The sample SWAG virtual host disables access logging. Check other layers for secret paths and sensitive request bodies. Throttling for login and setup is per process and apparent request IP. Review actual proxy behavior before wider use.
- Protect pending edits before logout, restore or an account change. A successful scheduled sync does not retract a downloaded file or erase a disconnected device. Check inbox, cache, queue and notification behavior on the next authorized refresh.

See [the LAN guide](README.md#local-android-testing), [operations](docs/operations.md) and [the acceptance matrix](docs/handoff/Verification.md).
