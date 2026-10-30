#!/bin/bash
# start-all.sh
# Starts all homelab services. Traefik and infrastructure go first,
# everything else follows in alphabetical order.
#
# Usage: start-all.sh [-e service1,service2,...]
#   -e   Comma-separated list of services to exclude

SERVICES_DIR="/HOMELAB/services"
FAILED=()
EXCLUDE=()

while getopts "e:" opt; do
    case $opt in
        e) IFS=',' read -ra EXCLUDE <<< "$OPTARG" ;;
    esac
done

# Retired services: the directory is kept (and documented) but nothing starts.
# Seerr was replaced by SeerrNG, which now answers request.alimunee.com.
RETIRED_SERVICES=(seerr)

is_excluded() {
    local name="$1"
    for ex in "${EXCLUDE[@]}"; do
        [[ "$name" == "$ex" ]] && return 0
    done
    return 1
}

is_retired() {
    local name="$1"
    for r in "${RETIRED_SERVICES[@]}"; do
        [[ "$name" == "$r" ]] && return 0
    done
    return 1
}

start() {
    local name="$1"
    local dir="$SERVICES_DIR/$name"
    echo "▶ Starting $name..."
    if cd "$dir" && docker compose up -d --quiet-pull 2>&1; then
        echo "  ✓ $name"
    else
        echo "  ✗ $name (failed)"
        FAILED+=("$name")
    fi
}

echo "========================================"
echo "  Starting all homelab services"
echo "  $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================"
echo ""

# Infrastructure first — everything else depends on these
for svc in traefik postfix cloudflared adguard; do
    start "$svc"
done

echo ""
echo "--- Application services ---"
echo ""

# Everything else alphabetically
for dir in "$SERVICES_DIR"/*/; do
    name=$(basename "$dir")
    [ -f "$dir/compose.yml" ] || continue
    case "$name" in
        traefik|postfix|cloudflared|adguard) continue ;;
    esac
    is_excluded "$name" && { echo "  ⊘ $name (excluded)"; continue; }
    is_retired "$name" && { echo "  ⊘ $name (retired)"; continue; }
    start "$name"
done

echo ""
echo "--- Scaling to Zero (Sablier managed) ---"
echo ""
SABLIER_SERVICES=(affine chartdb drawdb excalidraw glance it-tools linkwarden lobe-chat outline paperless-gpt paperless-ngx pdfcraft stirling-pdf)
for svc in "${SABLIER_SERVICES[@]}"; do
    is_excluded "$svc" && continue
    if [ -d "$SERVICES_DIR/$svc" ]; then
        echo "▶ Stopping $svc for Sablier wake-on-demand..."
        if cd "$SERVICES_DIR/$svc" && docker compose stop >/dev/null 2>&1; then
            echo "  ✓ $svc (stopped)"
        else
            echo "  ✗ $svc (failed to stop)"
        fi
    fi
done

echo ""
echo "========================================"
if [ ${#FAILED[@]} -eq 0 ]; then
    echo "  All services started successfully"
else
    echo "  Failed services (${#FAILED[@]}):"
    for f in "${FAILED[@]}"; do
        echo "    - $f"
    done
fi
echo "  $(date '+%Y-%m-%d %H:%M:%S')"
echo "========================================"
