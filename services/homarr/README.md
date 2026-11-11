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

## Data

`/storage/data/homarr/appdata` contains the SQLite database and configuration.
Back this up together with `SECRET_ENCRYPTION_KEY` from `.env`.

## Start

```sh
cd /HOMELAB/services/homarr
docker compose up -d
```
