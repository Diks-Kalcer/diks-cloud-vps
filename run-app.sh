#!/bin/bash
# Runner script/aplikasi user. Dijalankan otomatis saat container start (lihat CMD di Dockerfile).
# Config datang dari variabel Railway yang diatur lewat bot:
#   APP_CMD          perintah yang dijalankan di /app
#   APP_SCRIPT_NAME  nama file script yang diupload lewat bot
#   APP_SCRIPT_B64   isi file (base64)
#   APP_ENV_NAMA     env untuk script (script membacanya sebagai NAMA)
#   APP_AUTORESTART  0 = jangan restart otomatis saat script berhenti (default 1)
LOG=/var/log/app.log
mkdir -p /app && cd /app || exit 0
[ -n "$APP_CMD" ] || exit 0
touch "$LOG"

# tulis file script
if [ -n "$APP_SCRIPT_B64" ] && [ -n "$APP_SCRIPT_NAME" ]; then
  echo "$APP_SCRIPT_B64" | base64 -d > "/app/$APP_SCRIPT_NAME"
  chmod +x "/app/$APP_SCRIPT_NAME"
fi

# env user: APP_ENV_NAMA=nilai -> NAMA=nilai
while IFS='=' read -r k val; do
  [ -n "$k" ] && export "${k#APP_ENV_}=$val"
done < <(env | grep '^APP_ENV_')

# script Node.js: pasang otomatis modul npm yang dipakai (require/import), sekali sebelum loop
case "$APP_SCRIPT_NAME" in
  *.js|*.cjs|*.mjs)
    mods=$(node - "/app/$APP_SCRIPT_NAME" <<'JS'
const fs = require("fs"), builtin = new Set(require("module").builtinModules);
const src = fs.readFileSync(process.argv[2], "utf8");
const found = new Set();
for (const m of src.matchAll(/(?:require\(\s*|from\s+|import\s+)["']([^"']+)["']/g)) {
  let n = m[1];
  if (n.startsWith(".") || n.startsWith("/") || n.startsWith("node:") || builtin.has(n.split("/")[0])) continue;
  n = n.startsWith("@") ? n.split("/").slice(0, 2).join("/") : n.split("/")[0];
  found.add(n);
}
console.log([...found].join(" "));
JS
    )
    if [ -n "$mods" ]; then
      echo "[$(date '+%F %T')] npm install: $mods" >> "$LOG"
      npm install --no-audit --no-fund --prefix /app $mods >> "$LOG" 2>&1
    fi
    ;;
esac

while true; do
  [ "$(stat -c %s "$LOG" 2>/dev/null || echo 0)" -gt 5242880 ] && : > "$LOG"
  echo "[$(date '+%F %T')] mulai: $APP_CMD" >> "$LOG"
  env -u ROOT_PASSWORD -u APP_SCRIPT_B64 bash -c "$APP_CMD" >> "$LOG" 2>&1
  echo "[$(date '+%F %T')] berhenti (kode $?)" >> "$LOG"
  [ "${APP_AUTORESTART:-1}" = "0" ] && exit 0
  sleep 5
done
