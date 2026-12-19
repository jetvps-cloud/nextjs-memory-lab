#!/bin/bash
# One isolated cgroup per run, with a scratch database reachable only via a private socket.
set -euo pipefail
export NEXT_TELEMETRY_DISABLED=1
case "${1:-}" in 1|2) workers=$1;; *) exit 2;; esac
base=$PWD
root=$(mktemp -d)
export PGHOST=$root PGDATABASE=postgres
trap 'pg_ctl -D "$root/db" -m fast -w stop >/dev/null 2>&1 || true; if [[ -d "$root" ]]; then node -e "require(\"node:fs\").rmSync(process.argv[1],{recursive:true})" "$root"; fi' EXIT
initdb -U "$(id -un)" -D "$root/db" -A trust --no-locale -E UTF8 > "$root/init.log"
pg_ctl -D "$root/db" -l "$root/pg.log" -o "-c listen_addresses='' -k $root -c shared_buffers=128MB" -w start
psql -X -v ON_ERROR_STOP=1 -c "CREATE TABLE products AS SELECT i AS id, (i-1)/100+1 AS category, 'item-'||i AS title FROM generate_series(1,9600) AS i; CREATE INDEX ON products(category); ANALYZE products"
for i in $(seq "$workers");do
  mkdir "$root/$i"
  cp -R app package.json next.config.mjs check.mjs "$root/$i/"
  ln -s "$base/node_modules" "$root/$i/node_modules"
done
pids=()
t0=$(date +%s%N)
for i in $(seq "$workers");do
  (cd "$root/$i"; node node_modules/next/dist/bin/next build --webpack && node check.mjs) > "$root/$i.log" 2>&1 &
  pids+=("$!")
done
rc=0
for pid in "${pids[@]}";do wait "$pid" || rc=1;done
t1=$(date +%s%N)
group="/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup)"
printf 'RESULT %s %s %s %s %s\n' "$(cat "$group/memory.max")" "$workers" "$(((t1-t0)/1000000))" "$(cat "$group/memory.peak")" "$rc"
if ((rc)); then tail -n 40 "$root"/*.log;exit 1;fi
