# FlareSolverr

**Purpose**: Proxy service to bypass Cloudflare protection

| Configuration Setting | Value                                      |
| --------------------- | ------------------------------------------ |
| Image                 | `ghcr.io/flaresolverr/flaresolverr:latest` |
| Port                  | `8191`                                     |

**Configuration Details**:

| Configuration     | Details                               |
|-------------------|---------------------------------------|
| External Access   | Disabled (internal only)              |
| Cookie Domain     | Not explicitly configured             |
| TLS               | Disabled internally (handled by Cloudflare) |
| Bootstrap Admin   | Not applicable                                |

## Access (2026-11-09)

The public Traefik route is disabled. Prowlarr reaches FlareSolverr at
http://flaresolverr:8191 over the proxy network. The container still has a
healthcheck on http://localhost:8191/.

Prowlarr's proxy assignment is tag-scoped. The FlareSolverr proxy has the
flaresolverr tag (tag 2); indexers carrying that tag, including 1337x, route
through FlareSolverr. An indexer without the tag bypasses it.
