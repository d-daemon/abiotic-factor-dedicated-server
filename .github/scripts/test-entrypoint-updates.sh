#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
entrypoint="$root/entrypoint.sh"
bash_bin="$(command -v bash)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/game/AbioticFactor/Binaries/Win64"
touch "$tmp/game/AbioticFactor/Binaries/Win64/AbioticFactorServer-Win64-Shipping.exe"

cat > "$tmp/bin/steamcmd.sh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$STEAM_LOG"
EOF
cat > "$tmp/bin/wine64" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$WINE_LOG"
exit 0
EOF
chmod +x "$tmp/bin/steamcmd.sh" "$tmp/bin/wine64"

run_entrypoint() {
  local mode=$1
  rm -f "$tmp/steam.log" "$tmp/wine.log"
  env -i \
    PATH="$tmp/bin:/usr/bin:/bin" \
    HOME="$tmp" \
    AUTO_UPDATE="$mode" \
    STEAMCMD_BIN="$tmp/bin/steamcmd.sh" \
    GAME_DIR="$tmp/game" \
    STEAM_LOG="$tmp/steam.log" \
    WINE_LOG="$tmp/wine.log" \
    "$bash_bin" "$entrypoint" > "$tmp/output.log" 2>&1
}

run_entrypoint true
grep -Fq '+app_update 2857200 validate +quit' "$tmp/steam.log"
test -f "$tmp/wine.log"

run_entrypoint false
test ! -e "$tmp/steam.log"
grep -Fq 'AUTO_UPDATE=false: skipping SteamCMD game-file update.' "$tmp/output.log"
test -f "$tmp/wine.log"

if run_entrypoint not-a-boolean; then
  echo "Expected invalid AUTO_UPDATE to fail" >&2
  exit 1
fi
grep -Fq "AUTO_UPDATE must be true or false" "$tmp/output.log"
test ! -e "$tmp/wine.log"

echo "Startup update switch tests passed."
