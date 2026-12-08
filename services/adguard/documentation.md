# AdGuard

**Purpose**: DNS server and network-wide ad blocking

**Configuration Details**:

- Image: adguard/adguardhome:latest
- Data Persistence:
  - `/storage/data/adguard/work`: Working directory
  - `/storage/data/adguard/conf`: Configuration files

**Network Configuration**:

- DNS Ports: 53 (TCP/UDP)
- Web Interface: Port 8989
- Setup Interface: Port 3333
- Domain: adguard.alimunee.com
- DoH Endpoint: doh.alimunee.com (see below)

**Capabilities**:

- NET_ADMIN for DNS functionality
- Integrated with Traefik for web access

**DNS-over-HTTPS for remote clients**: `https://doh.alimunee.com/dns-query`

Phones and laptops outside the house use this as their resolver, which means
they get the same filtering, Safe Search and logging as LAN clients. TLS is
terminated at the Cloudflare edge, so nothing on this host serves a certificate
for it.

- Request path: client → `https://doh.alimunee.com/dns-query` (TLS + HTTP/2 at
  Cloudflare) → tunnel → Traefik (the `adguard-doh` router, Host rule
  `doh.alimunee.com`) → `adguard:80` over plain HTTP.
- `http.doh.insecure_enabled: true` in `AdGuardHome.yaml` is what makes this
  work — without it AdGuard answers `404` to DoH over plain HTTP because it
  expects to own the TLS socket itself. This is a **file-only setting**: there
  is no toggle for it in the web UI, so a restore from backup must keep it.
- `dns.trusted_proxies` carries `172.16.0.0/12` (the Docker networks) in
  addition to loopback, so AdGuard reads `X-Forwarded-For` from Traefik and
  attributes tunneled queries to the real client IP. Verified in
  `querylog.json`: a query from outside arrives logged as the client's public
  IPv6, not as Traefik's container IP. Per-client stats, client rules and
  per-client rate limiting therefore work for DoH clients too.
- DoT (853) and DoQ are **not** published: the Cloudflare tunnel only forwards
  HTTP(S), so a public DoT endpoint would need port forwarding. Android's
  built-in "Private DNS" is DoT-only and cannot use this endpoint — use the
  AdGuard for Android app (DNS filtering → custom DoH server) or another DoH
  client instead. iOS supports it natively via a DNS settings profile.
- The endpoint is public: AdGuard does not reject unknown DoH client IDs in the
  path, so anyone who finds the hostname can resolve through it. Impact is
  limited (DoH needs a TCP+TLS handshake, so no amplification) and rate
  limiting is per real client IP; add a Cloudflare rate-limiting rule on the
  hostname if that ever becomes a problem.

Verify with a real query (a fabricated name must come back NXDOMAIN, and a
known ad domain must come back `0.0.0.0`, which proves filtering is applied):

```bash
# dns parameter is a base64url-encoded DNS query for cloudflare.com, type A
curl -s -o /tmp/doh.bin -w '%{http_code} %{content_type}\n' -A 'curl/8.9.1' \
  -H 'accept: application/dns-message' \
  'https://doh.alimunee.com/dns-query?dns=AAABAAABAAAAAAAACmNsb3VkZmxhcmUDY29tAAABAAE'
```

Revert: delete the two `adguard-doh` labels from `compose.yml`, `docker compose
up -d`, then `flared delete doh`.


**AdGuard Settings**

- Use AdGuard browsing security web service
- Use AdGuard parental control web service
- Use Safe Search for all available websites except YouTube because it disables comments
- Using the following lists:

| Filter Name                                      | URL                                                                  | Entries | Updated           |
| ------------------------------------------------ | -------------------------------------------------------------------- | ------- | ----------------- |
| AdGuard DNS filter                               | https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt  | 55,465  | February 22, 2025 |
| AdAway Default Blocklist                         | https://adguardteam.github.io/HostlistsRegistry/assets/filter_2.txt  | 0       | –                 |
| Phishing URL Blocklist (PhishTank and OpenPhish) | https://adguardteam.github.io/HostlistsRegistry/assets/filter_30.txt | 1,500   | February 22, 2025 |
| uBlock₀ filters – Badware risks                  | https://adguardteam.github.io/HostlistsRegistry/assets/filter_50.txt | 2,881   | February 22, 2025 |
| 1Hosts (Lite)                                    | https://adguardteam.github.io/HostlistsRegistry/assets/filter_24.txt | 92,033  | February 22, 2025 |
| AdGuard DNS Popup Hosts filter                   | https://adguardteam.github.io/HostlistsRegistry/assets/filter_59.txt | 1,431   | February 22, 2025 |
