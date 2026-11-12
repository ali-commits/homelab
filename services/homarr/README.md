# Homarr

Dashboard for every homelab service.

## URL

https://alimunee.com

The apex domain is shared with Matrix discovery. Tuwunel keeps
`/.well-known/matrix/*` at Traefik priority 100; Homarr owns everything else
at priority 1. Do not remove the Matrix router.

## Admin

Username: `ali`

The password was set during onboarding. Change it under Profile after first
login.

## Board

The `home` board is the default for desktop and mobile:

- 41 app tiles grouped into Media, Gaming, Files & Documents, Productivity
  and Infrastructure.
- Overview widgets: clock, weather, qBittorrent downloads, Seerr requests,
  Jellyfin streams and the Sonarr/Radarr calendar.
- App status pings are disabled because many services are Sablier on-demand;
  pinging them would keep waking them.
- Glance is intentionally not on the board. LobeChat was removed from the host.

Integrations configured: Sonarr, Radarr, Prowlarr, qBittorrent, Seerr,
Jellyfin and Bazarr. Integration URLs use Docker service names; external URLs
point at the public `*.alimunee.com` hostnames.

## Data

`/storage/data/homarr/appdata` contains the SQLite database and configuration.
Back this up together with `SECRET_ENCRYPTION_KEY` from `.env`.

## Start

```sh
cd /HOMELAB/services/homarr
docker compose up -d
```
