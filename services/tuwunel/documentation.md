# Tuwunel + Element — Self-hosted Matrix messaging

## Purpose

Private, end-to-end encrypted chat for family and friends at `element.alimunee.com`,
with accounts on a homeserver this house owns (`@you:alimunee.com`). It replaces
nothing — there was no chat service in the homelab before this.

The point is reachability: friends have no Tailscale and never will, so the whole
stack is reachable from the open internet through the existing Cloudflare Tunnel.
Messaging is HTTP + WebSocket, which the tunnel carries natively. (Audio/video
media is UDP and the tunnel cannot carry it, so calls are deliberately out of
scope — see [Integration](#integration).)

Two containers, one functional unit:

- **tuwunel** — the Matrix homeserver. Single Rust binary, no Postgres, no
  separate auth service. Speaks native OIDC, so Zitadel can broker logins later.
- **element-web** — the Element client, served as static files. Friends use it in
  a browser; mobile users install the Element app and point it at this server.

## Configuration

### Environment Variables

Configuration is environment-based; there is no `tuwunel.toml`. `[global]` keys map
to `TUWUNEL_<KEY>`, and nested tables use a `__` split
(`[global.well_known] server` → `TUWUNEL_WELL_KNOWN__SERVER`). The backup settings
are the exception: they are passed as `--option` flags in `compose.yml`, which
outrank environment variables, config files and everything else — see
[Backup](#backup).

| Variable | Value | Why it is set |
| --- | --- | --- |
| `TUWUNEL_ADDRESS` | `0.0.0.0` | The default is loopback-only. Traefik is a *different container*, so the server would be unreachable and the tunnel would 502. |
| `TUWUNEL_PORT` | `8008` | Internal only; nothing is published to the host. |
| `TUWUNEL_DATABASE_PATH` | `/var/lib/tuwunel` | Mounted from `/storage/data/tuwunel/db` (backed up). |
| `TUWUNEL_SERVER_NAME` | `${MATRIX_SERVER_NAME}` | **Permanent.** Built into every user ID; changing it needs a database wipe. |
| `TUWUNEL_ALLOW_FEDERATION` | `false` | Private server. Nothing is shared with the wider Matrix network. |
| `TUWUNEL_ALLOW_REGISTRATION` | `true` | Signup exists, but only against the token below. |
| `TUWUNEL_REGISTRATION_TOKEN` | `${REGISTRATION_TOKEN}` | The invite secret. With a token set, registration *requires* it; there is no separate "require token" flag. |
| `TUWUNEL_WELL_KNOWN__CLIENT` | `https://matrix.alimunee.com` | Makes `alimunee.com/.well-known/matrix/client` answer, so typing `alimunee.com` in Element finds the server. |
| `TUWUNEL_WELL_KNOWN__SERVER` | `matrix.alimunee.com:443` | The federation-delegation answer for the same file pair. |
| `TUWUNEL_STORAGE_PROVIDER__MEDIA__LOCAL__BASE_PATH` | `/media` | Moves attachments off the backed-up database. Verified: uploads land in `/storage/media/tuwunel/media/`, and the DB directory holds only RocksDB files. |
| `TUWUNEL_ROCKSDB_ALLOW_FALLOCATE` | `false` | `database_path` is btrfs (Copy-on-Write). Without this, Tuwunel logs a warning on every boot: fallocate cannot reserve space on CoW and can pin far more disk than the write-ahead logs hold. |
| `TUWUNEL_MAX_REQUEST_SIZE` | `52428800` | 50 MiB, up from the 24 MiB default, so a phone video actually sends. |
| `TUWUNEL_NEW_USER_DISPLAYNAME_SUFFIX` | *empty* | Upstream appends a heart to new display names; empty keeps names clean. |
| `MATRIX_SERVER_NAME`, `REGISTRATION_TOKEN` | — | Live in `.env` (mode 600, gitignored). `.env.template` holds placeholders. |

Do **not** add a `curl` healthcheck. The image contains only the binary, `tini` and
CA certificates — there is no shell and no `curl` — and it already ships
`HEALTHCHECK CMD tuwunel --health-check`, which reads the config from the
environment, opens the listeners and requests `/_tuwunel/server_version`.

`stop_grace_period: 30m` is load-bearing: a first boot after an upgrade can run a
database migration that must not be interrupted, and Compose's 10-second default
would kill the server mid-migration.

### Ports

| Container | Internal | Host | Notes |
| --- | --- | --- | --- |
| tuwunel | 8008 | — | Reached through Traefik on the `proxy` network. |
| element-web | 80 | — | Reached through Traefik on the `proxy` network. |

No host ports are published, so neither service is exposed on the LAN directly.

### Domains

| Domain | Target | Notes |
| --- | --- | --- |
| `matrix.alimunee.com` | tuwunel:8008 | The homeserver API and client endpoint. |
| `element.alimunee.com` | element-web:80 | The web client. |
| `alimunee.com` (`/.well-known/matrix/*` only) | tuwunel:8008 | Delegation. A high-priority Traefik router claims only the `/.well-known/matrix` prefix; the rest of the root domain stays a 404, exactly as it was before this service. |

## Dependencies

- Traefik (`proxy` network) for routing.
- Cloudflared tunnel for public HTTPS (routes added with `./scripts/flared add`).
- Optionally Zitadel, issuer `https://zitadel.alimunee.com`, for OIDC login.
- For Android push: the existing ntfy service.

## Setup

### 1. Create Storage Directories

```bash
sudo mkdir -p /storage/data/tuwunel/db /storage/data/tuwunel/dumps /storage/media/tuwunel/media
sudo chown -R 1000:1000 /storage/data/tuwunel /storage/media/tuwunel
```

The database and the backup repository must stay on the backed-up tier; media
deliberately does not. `dumps/` is where the managed RocksDB backups land, and it
is created by `tuwunel-dump.sh` if missing.

### 2. Generate The Invite Token

```bash
python3 -c "import secrets; print(secrets.token_urlsafe(18))"
```

Put it in `.env` as `REGISTRATION_TOKEN=`, alongside `MATRIX_SERVER_NAME=`.

### 3. Deploy

```bash
cd /HOMELAB/services/tuwunel
docker compose create && docker compose start
docker logs tuwunel | tail        # expect: server_name=... Listening on ["tcp:0.0.0.0:8008"]
```

### 4. Publish The Hostnames

```bash
cd /HOMELAB
./scripts/flared add matrix
./scripts/flared add element
```

### 5. Create The Admin Account

**The first registration is granted server admin**, so register your own account
before sharing the invite token with anyone. Verification is a two-step
`m.login.registration_token` flow — first call to learn the session, second to
complete it:

```bash
# 1. ask what the server wants
curl -sS -X POST https://matrix.alimunee.com/_matrix/client/v3/register \
  -H 'Content-Type: application/json' \
  -d '{"username":"ali","password":"<password>"}'
# -> {"flows":[{"stages":["m.login.registration_token"]}],"session":"..."}

# 2. complete it with that session and the token from .env
curl -sS -X POST https://matrix.alimunee.com/_matrix/client/v3/register \
  -H 'Content-Type: application/json' \
  -d '{"username":"ali","password":"<password>",
       "auth":{"type":"m.login.registration_token","token":"<token>","session":"<session>"}}'
```

Admin rights are confirmed by an endpoint that refuses non-admins:

```bash
curl -sS -o /dev/null -w '%{http_code}\n' \
  -H "Authorization: Bearer <access_token>" \
  'https://matrix.alimunee.com/_synapse/admin/v2/users?from=0&limit=3'   # 200 = admin, 403 = not
```

### 6. Onboard Friends

Friends open `https://element.alimunee.com`, choose *Create account*, and enter the
`REGISTRATION_TOKEN` when the client asks for the registration token. They become
normal (non-admin) users — verified: a token-registered second account gets `403`
from the admin API.

Once everyone is in, close the door: set `TUWUNEL_ALLOW_REGISTRATION=false`, restart,
and rotate the token.

## Usage

- **Web:** <https://element.alimunee.com> — sign in with your Matrix ID and password.
- **Mobile:** install Element (or Element X), pick *Edit* next to the homeserver
  field and enter `alimunee.com`; the client follows the `.well-known` file.
- **E2EE:** rooms are encrypted by default. Element will offer to set up Secure
  Backup on first login — **save the recovery key**. Losing it means losing the
  ability to read old messages; there is no server-side copy of the decryption keys.
- **Admin room:** the admin account is a member of an auto-created admins room and
  cannot leave it while it is the last admin. Admin commands run from there.
- **Notifications:** Android works through UnifiedPush (the homelab already runs
  ntfy) — install the ntfy app as the distributor. iOS notifications go through
  Apple's APNs via Element's push gateway; that leg cannot be self-hosted because
  APNs requires the app's own signing key.

## Integration

- **Delegation.** `server_name` is `alimunee.com`, not the hostname serving the
  API, so user IDs stay short and the homeserver can move later without changing
  anyone's identity. This works only because the root domain publishes
  `/.well-known/matrix/client` and `/server`.
- **Cloudflare.** Cloudflare fronts the API. One quirk worth knowing: the
  `Python-urllib/3.x` user agent is blocked by a browser-integrity rule (HTTP 403,
  Cloudflare error 1010) — on this hostname *and* on `git.alimunee.com`, so it
  predates this service. Real clients are unaffected: Element X iOS, Element X
  Android, Element Web and `curl` user agents all get `200`. Use `curl` when
  testing the API by hand.
- **CORS.** The homeserver answers `access-control-allow-origin: *`, which is what
  lets Element on `element.alimunee.com` talk to `matrix.alimunee.com`.
- **Zitadel SSO.** Tuwunel supports an upstream OIDC provider
  (`issuer_url`, `client_id`, `client_secret_file`, callback
  `/_matrix/client/unstable/login/sso/callback/<client_id>`), so the admin login can
  be moved to Zitadel without disturbing friends' password accounts. Not yet wired.
- **Bridges.** mautrix bridges (Telegram, WhatsApp, Signal) can attach to this
  homeserver later, which pairs with the existing `tlgrm` and `wacli` tooling.
- **Video calling.** Deliberately out of scope. WebRTC media is UDP; the Cloudflare
  Tunnel carries HTTP/WebSocket only, and friends have no Tailscale, so a call
  needs a directly reachable media server (port-forwarded Jitsi or a small VPS).
  Tuwunel can advertise such a transport later through
  `[global.well_known] rtc_transports`.

## Troubleshooting

### `502` from the tunnel, but the container is healthy

The default `TUWUNEL_ADDRESS` binds loopback only, inside a container that means
nothing else can reach it. It must be `0.0.0.0`.

### Container reports unhealthy even though it is serving

Something added a `curl` healthcheck. The image has no shell and no `curl`; the
built-in `tuwunel --health-check` is the only one that can run.

### `HTTP 403` with Cloudflare `error code: 1010` when testing with a script

A browser-integrity rule is rejecting the script's user agent, not a Matrix error.
Send a normal `User-Agent` (or use `curl`). Real clients are unaffected.

### The server is unreachable after a host reboot

The container rode out every reboot on its own until 15 Sep 2026, when it did not: it was
stopped cleanly at shutdown (SIGTERM, exit 0) and Docker then failed to restore it on that
boot *and* the next one, leaving Matrix down for 49 hours. Nothing in dockerd's log explains
the omission, so recovery no longer depends on Docker's bookkeeping:

- `restart: always` in `compose.yml` (not `unless-stopped`) — `always` ignores the "was
  stopped" flag that suppressed the restore.
- `container-reconcile.service` starts any container on its must-run list that is not
  running, once `docker.service` is up.
- `check-messaging.sh` (5-minute timer) alerts on ntfy within minutes if the public
  endpoints are still down, and now retries the notification if ntfy cannot accept it.

Confirm with `docker inspect -f '{{.HostConfig.RestartPolicy.Name}}' tuwunel` → `always`,
`systemctl status container-reconcile.service`, and
`curl -s -o /dev/null -w '%{http_code}\n' https://matrix.alimunee.com/_matrix/client/versions`.

### Uploads are filling the backed-up volume

Check the media provider actually took effect — `TUWUNEL_STORAGE_PROVIDER__MEDIA__LOCAL__BASE_PATH`
must point at `/media`, and uploads must appear under `/storage/media/tuwunel/media/`.
The boot log line `Connected to storage provider name=media` alone does not prove
the path; a real upload does.

### Warning: `database_path is on a Copy-on-Write filesystem`

RocksDB cannot preallocate write-ahead logs on btrfs. Set
`TUWUNEL_ROCKSDB_ALLOW_FALLOCATE=false`.

### A friend cannot register

The token is either wrong, rotated, or `TUWUNEL_ALLOW_REGISTRATION` was set to
`false`. Registration is closed by design once everyone has joined.

### Push notifications never arrive on iOS

Expected on a self-hosted server without a gateway signed for APNs. Android
(ntfy/UnifiedPush) is fully self-hostable; iOS is not.

## Notifications

Phone notifications ride on **ntfy**, which already runs here for system alerts.
ntfy covers both halves of the chain — it is the UnifiedPush distributor's server
*and* the Matrix push gateway — so no extra container is involved.

### The chain, in order

1. A phone runs **Element X** plus the **ntfy** app, which acts as the UnifiedPush
   *distributor*. The distributor creates its own random topic on this homelab's
   ntfy (`up` + 12 hex characters) and keeps a connection to it.
2. Element X looks for a gateway on the distributor's own domain —
   `GET https://notification.alimunee.com/_matrix/push/v1/notify` — and ntfy answers
   `{"unifiedpush":{"gateway":"matrix"}}`. Nothing has to be typed into the phone.
3. Element X registers a *pusher* with Tuwunel: `data.url` = the ntfy base URL,
   `pushkey` = its own topic URL.
4. For each message that passes the recipient's push rules, Tuwunel appends the
   spec-mandated path (`/_matrix/push/v1/notify`, the default `notification_push_path`)
   and POSTs the Matrix payload there. ntfy checks the `pushkey` starts with its
   configured `base-url`, then republishes the payload to that single topic.
5. The ntfy app wakes Element X, which fetches the event (`format: event_id_only`)
   and shows the notification.

Pushes are **per recipient device**, never broadcast: each device has its own topic
and its own pusher, and only devices of accounts in that room receive anything. Push
rules still apply, so a muted or mentions-only room stays quiet.

### Server-side requirements

| Requirement | Where | Why |
| --- | --- | --- |
| `base-url: "https://notification.alimunee.com"` | `/storage/data/ntfy/etc/server.yml` | ntfy refuses any push whose `pushkey` does not start with the configured base URL, so a stale hostname here silently discards every chat notification. |
| Public DNS + tunnel for that hostname | Cloudflare | Phones are outside the tailnet; the whole chain is public by necessity. |
| `notification_push_path` at its default | `services/tuwunel/compose.yml` | The path is *appended* to the registered URL, so it cannot be configured away — the option only strips a suffix a client already supplied. |
| `push_everything = false` (default) | Tuwunel | Pushes respect each user's push rules instead of notifying on everything. |

### Platform support

- **Android — works.** Install Element X from **F-Droid** (`app-fdroid-*.apk`; the
  Play Store and "universal" builds are Google-signed and ship Firebase instead of
  UnifiedPush) plus the ntfy app, then disable battery optimisation for the ntfy app,
  or Android silently drops pushes once the phone is idle.
- **iOS — not possible self-hosted.** Apple only delivers notifications through a
  gateway signed with an Apple certificate, and a self-hosted gateway cannot be one.
  iPhone users get nothing while the app is closed; they can use Element Web.

### Verified on a real device (2026-09-12)

Proof rather than theory: an Android phone running Element X — the F-Droid /
UnifiedPush build — registered this pusher, and a message from another account
reached its **lock screen** with Element X in the background:

    pushkey   https://notification.alimunee.com/upv0WAywyM1YjV?up=1
    app_id    im.vector.app.android
    data.url  https://notification.alimunee.com/_matrix/push/v1/notify
    format    event_id_only

The shape is worth noting: the client registers the **full** gateway path rather
than a bare base URL, and appends `?up=1` to the push key. A bare base URL is
delivered too (proven with a simulated pusher), so both shapes work and a failing
push is a configuration problem, never a URL-shape problem. The one shape that
does fail is a *topic* sitting in the path — `…/<topic>/_matrix/push/v1/notify`
returns 404.

Sound the whole pipeline out in this order, because each step hides the next:

1. `sqlite3` on ntfy's cache — does an `up*` topic exist for the phone at all?
   No topic means the distributor never registered, and nothing downstream matters.
2. `GET /_matrix/client/v3/pushers` with the account's own token — is there a
   pusher, and does its `data.url` point at ntfy?
3. Send a real message and re-check the cache for that topic.
4. **Lock the screen and repeat.** This is the step a desktop simulation cannot
   cover: Doze is what drops a push the server delivered correctly, and it is the
   only failure mode left once steps 1-3 pass.

### Verifying the chain without a phone

```bash
# every topic ntfy has seen, newest first — a fresh up* topic means a device registered
sqlite3 -readonly /storage/data/ntfy/cache/cache.db \
  "select topic, count(*), datetime(max(time),'unixepoch','localtime') from messages group by topic order by max(time) desc limit 10;"

# reproduce the whole path with two throwaway accounts, then clean up
bash /HOMELAB/configs/scripts/test-matrix-push.sh
```

A `404` in Tuwunel's log with `retry_in_seconds` means the POST never reached ntfy;
a `{"rejected":[...]}` in the gateway's reply means the phone's push key is stale —
reinstalling the ntfy app issues a new topic, and Element X has to register its
pusher again before pushes resume.

## Monitoring

`check-messaging.sh` (every 5 minutes, `check-messaging.timer`) requests both
public endpoints **through Cloudflare**, exactly as a friend's phone does, so one
failure covers the whole path: DNS, the tunnel, TLS, Traefik, and the container.
An endpoint only counts as healthy if it returns `200` *and* the expected body
marker appears (`versions` for the homeserver, `Element` for the client).

It notifies through ntfy (`system-alerts`) **only on a state change** — one
message when an endpoint goes down, one when it recovers — so a weekend-long
outage produces two notifications, not five hundred. State lives in
`/var/lib/messaging-check/`, transitions in `/var/log/messaging-check.log`.

To exercise the alert path without bothering anyone, both the destination and the
state directory can be overridden:

```bash
STATE_DIR=/tmp/cmtest NTFY_URL=http://127.0.0.1:9999 /usr/local/bin/check-messaging.sh
```

## Backup

### Data to Backup

| Path | Contents | Backed up? |
| --- | --- | --- |
| `/storage/data/tuwunel/dumps/` | Managed RocksDB backup repository — the 7 most recent backups, written nightly by `tuwunel-dump.sh` | Yes (Kopia → B2 `redripper`, via the `/storage/data` scope) |
| `/storage/data/tuwunel/db/` | Live RocksDB database — accounts, rooms, message history, state, and the server's identity | Yes, but a copy taken while the server runs is not guaranteed consistent — **restore from `dumps/` instead** |
| `/storage/data/tuwunel/dumps/tuwunel.env` | Copy of the service `.env` (server name, invite token), mode 600, refreshed nightly | Yes |
| `/HOMELAB/services/tuwunel/.env` | The live service env | **No** — gitignored, and `/HOMELAB` is outside the `/storage/data` scope. The copy above is the backed-up one. |
| `/storage/data/tuwunel/.credentials` | Admin password and invite token in plain text, mode 600 — the copy to read when handing out invites; delete it once you have them stored somewhere else | Yes |
| `/storage/media/tuwunel/media/` | Attachments, images, video | **No** — deliberately excluded to keep backups small |

### How the nightly backup works

Kopia snapshots `/storage/data` already, but copying a live RocksDB directory is
not a consistent backup. Tuwunel therefore runs its own managed online backup,
which needs no downtime and is consistent by construction.

`compose.yml` sets three options, as `--option` on the command line because that
outranks both environment variables and config files:

| Option | Value | Effect |
| --- | --- | --- |
| `database_backup_path` | `/var/lib/tuwunel-backups` | Repository path, bind-mounted from `/storage/data/tuwunel/dumps` |
| `database_backups_to_keep` | `7` | RocksDB prunes the oldest after each successful backup |
| `admin_signal_execute` | `["server backup-database"]` | Runs that admin command when the server receives `SIGUSR2` |

`tuwunel-dump.sh` (timer at 23:45, just ahead of the 00:17 Kopia run so the same
night's off-site snapshot carries a fresh dump) then sends `SIGUSR2`, waits for a
new backup id under `dumps/private/`, refreshes the `.env` copy, and **fails
loudly** if no new backup appears — a silent signal handler is exactly the failure
this guards against. Retention was verified by pushing past the limit: the server
logged `Done. Currently have 7 backups` and the oldest directories were pruned.

The timer carries `Persistent=true`, so a boot after a missed 23:45 run triggers a
catch-up dump. That is intentional and harmless — the backup is repeatable.

### Restore Process

Restore from the **managed repository**, not from the live directory. The
procedure below was verified on 2026-09-12 by restoring the newest backup into a
scratch directory: it opened with `schema version 17` and reported
`Found 1 local user account(s): @ali:alimunee.com`.

1. Stop the server, and keep a copy of the current database for rollback:

   ```bash
   cd /HOMELAB/services/tuwunel && docker compose stop tuwunel
   sudo cp -a /storage/data/tuwunel/db /storage/data/tuwunel/db.pre-restore-$(date +%F)
   ```

2. Restore with a one-time container that uses the normal paths. `--restore-backup`
   takes the newest backup; `--restore-backup=N` selects a specific id.
   `--maintenance` keeps it off the network and `server shutdown` ends it.

   ```bash
   docker run --rm --network none \
     -v /storage/data/tuwunel/db:/var/lib/tuwunel \
     -v /storage/data/tuwunel/dumps:/var/lib/tuwunel-backups \
     -e TUWUNEL_SERVER_NAME=alimunee.com \
     -e TUWUNEL_DATABASE_PATH=/var/lib/tuwunel \
     -e TUWUNEL_DATABASE_BACKUP_PATH=/var/lib/tuwunel-backups \
     -e TUWUNEL_ROCKSDB_ALLOW_FALLOCATE=false \
     ghcr.io/matrix-construct/tuwunel:latest \
     --restore-backup --maintenance --execute "server shutdown"
   ```

   Tuwunel refuses this setting from config files, the environment and `-O`, so an
   old value cannot trigger a second, destructive restore on a later boot. Success
   looks like `Restored database backup backup_id=N` in the output.

3. Restore the `.env` from the copy that rode the backup — `dumps/tuwunel.env` —
   keeping the **same `MATRIX_SERVER_NAME`**: a different value against a restored
   database produces mismatched user IDs and a broken server.

4. `docker compose create && docker compose start` from
   `/HOMELAB/services/tuwunel/`, and confirm `server_name=` in the boot log.

5. Restore `/storage/media/tuwunel/media/` if you have a copy — message history
   returns without it, but attachments show as unavailable.

6. Re-publish the hostnames with `./scripts/flared add matrix` and
   `./scripts/flared add element` if the tunnel route was lost.

Members' existing sessions keep working after a restore, but E2EE history still
depends on each user's own recovery key — the server never holds it.
