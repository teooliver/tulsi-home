#!/usr/bin/env bash
# Start, stop and inspect Tulsi's local services.
#
#   scripts/services.sh <up|down|restart|status|logs> <service|all>
#
# Services, in start order:
#   db             Postgres (5432), test Postgres (5433), Redis (6379) via the backend's docker compose
#   observability  Grafana, Prometheus, Tempo, Loki, OTel Collector, Promtail via docker compose
#   backend        `cargo run -p server` on :8080 (background process)
#   web            `pnpm dev` on :5173 (background process)
#
# Background processes keep their PID in .run/<service>.pid and log to
# .run/logs/<service>.log. When observability is running, the backend also
# exports OTLP to the collector, logs JSON, and writes its log where Promtail
# reads it (observability/logs/backend.log).
set -euo pipefail

HOME_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT="$(dirname "$HOME_DIR")"
BACKEND_DIR="$ROOT/backend/tulsi-rust-backend"
WEB_DIR="$ROOT/clients/tulsi-web"
OBS_DIR="$ROOT/observability"
RUN_DIR="$HOME_DIR/.run"
LOG_DIR="$RUN_DIR/logs"

BACKEND_PORT="${PORT:-8080}"
WEB_PORT=5173
BACKEND_TIMEOUT="${BACKEND_TIMEOUT:-600}" # first `cargo run` compiles, so allow time
WEB_TIMEOUT="${WEB_TIMEOUT:-60}"

ALL_SERVICES=(db observability backend web)

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m  ✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m  !\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m  ✗\033[0m %s\n' "$*" >&2; exit 1; }

require_dir() { [[ -d "$1" ]] || die "$2 not found at $1 (see README.md for clone commands)"; }

require_docker() {
  docker info >/dev/null 2>&1 || die "Docker isn't running. Start Docker Desktop and try again."
}

# --- background process helpers -------------------------------------------

pid_file() { echo "$RUN_DIR/$1.pid"; }

running_pid() {
  local f; f="$(pid_file "$1")"
  [[ -f "$f" ]] || return 1
  local pid; pid="$(cat "$f")"
  if kill -0 "$pid" 2>/dev/null; then echo "$pid"; else rm -f "$f"; return 1; fi
}

port_pid() { lsof -nP -tiTCP:"$1" -sTCP:LISTEN 2>/dev/null | head -n1; }

# Run a command in the background in its own process group, so stopping it
# also stops its children (cargo -> server, pnpm -> vite).
spawn() {
  local name="$1" dir="$2" log="$3"; shift 3
  mkdir -p "$RUN_DIR" "$LOG_DIR"
  : >"$log"
  set -m
  (cd "$dir" && exec "$@") >>"$log" 2>&1 &
  local pid=$!
  set +m
  echo "$pid" >"$(pid_file "$name")"
}

stop_process() {
  local name="$1" port="$2" pid
  if pid="$(running_pid "$name")"; then
    kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null || true
    for _ in $(seq 1 20); do kill -0 "$pid" 2>/dev/null || break; sleep 0.5; done
    kill -KILL -- "-$pid" 2>/dev/null || true
    rm -f "$(pid_file "$name")"
    ok "$name stopped"
  elif pid="$(port_pid "$port")"; then
    warn "$name wasn't started by this script, but PID $pid is listening on :$port. Leaving it alone."
  else
    ok "$name not running"
  fi
}

wait_until() {
  local name="$1" timeout="$2" check="$3" log="$4" elapsed=0
  while ! eval "$check" >/dev/null 2>&1; do
    if ! running_pid "$name" >/dev/null; then
      tail -n 30 "$log" >&2 || true
      die "$name exited during startup. Full log: $log"
    fi
    (( elapsed >= timeout )) && die "$name not ready after ${timeout}s. Log: $log"
    sleep 2; elapsed=$((elapsed + 2))
  done
}

observability_running() {
  [[ "$(docker inspect -f '{{.State.Running}}' otel-collector 2>/dev/null)" == "true" ]]
}

# --- db ---------------------------------------------------------------------

db_up() {
  info "Starting db (Postgres, test Postgres, Redis)"
  require_dir "$BACKEND_DIR" "tulsi-rust-backend"; require_docker
  (cd "$BACKEND_DIR" && docker compose up -d --wait db db-test redis)
  ok "db ready (5432, 5433, 6379)"
}
db_down() {
  info "Stopping db"
  require_dir "$BACKEND_DIR" "tulsi-rust-backend"; require_docker
  (cd "$BACKEND_DIR" && docker compose stop db db-test redis)
  ok "db stopped (data volumes kept)"
}
db_status() { container_status tulsi-postgres tulsi-postgres-test tulsi-redis; }
db_logs() { (cd "$BACKEND_DIR" && docker compose logs -f --tail=100 db db-test redis); }

# --- observability ----------------------------------------------------------

observability_up() {
  info "Starting observability"
  require_dir "$OBS_DIR" "observability"; require_docker
  (cd "$OBS_DIR" && docker compose up -d)
  ok "observability up — Grafana http://localhost:3001"
}
observability_down() {
  info "Stopping observability"
  require_dir "$OBS_DIR" "observability"; require_docker
  (cd "$OBS_DIR" && docker compose stop)
  ok "observability stopped"
}
observability_status() { container_status grafana prometheus tempo loki otel-collector promtail; }
observability_logs() { (cd "$OBS_DIR" && docker compose logs -f --tail=100); }

container_status() {
  local c state
  for c in "$@"; do
    state="$(docker inspect -f '{{.State.Status}}' "$c" 2>/dev/null)" || state="absent"
    printf '    %-22s %s\n' "$c" "$state"
  done
}

# --- backend ----------------------------------------------------------------

backend_log() {
  if observability_running; then echo "$OBS_DIR/logs/backend.log"; else echo "$LOG_DIR/backend.log"; fi
}

backend_up() {
  info "Starting backend"
  require_dir "$BACKEND_DIR" "tulsi-rust-backend"
  if pid="$(running_pid backend)"; then ok "backend already running (PID $pid)"; return; fi
  if pid="$(port_pid "$BACKEND_PORT")"; then die "port $BACKEND_PORT is taken by PID $pid"; fi

  local log; log="$(backend_log)"
  local -a env=(COOKIE_SECURE="${COOKIE_SECURE:-false}")
  if observability_running; then
    mkdir -p "$OBS_DIR/logs"
    env+=(OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:14317 LOG_FORMAT=json)
    ok "observability detected: exporting OTLP and logging JSON for Promtail"
  fi
  spawn backend "$BACKEND_DIR" "$log" env "${env[@]}" cargo run -p server
  echo "    waiting for http://localhost:$BACKEND_PORT/health (compiles on first run; log: $log)"
  wait_until backend "$BACKEND_TIMEOUT" "curl -fsS http://localhost:$BACKEND_PORT/health" "$log"
  ok "backend ready — http://localhost:$BACKEND_PORT/swagger-ui/"
}
backend_down() { info "Stopping backend"; stop_process backend "$BACKEND_PORT"; }
backend_status() { process_status backend "$BACKEND_PORT"; }
backend_logs() { tail -n 100 -f "$(backend_log)"; }

# --- web --------------------------------------------------------------------

web_up() {
  info "Starting web"
  require_dir "$WEB_DIR" "tulsi-web"
  if pid="$(running_pid web)"; then ok "web already running (PID $pid)"; return; fi
  if pid="$(port_pid "$WEB_PORT")"; then die "port $WEB_PORT is taken by PID $pid"; fi
  if [[ ! -d "$WEB_DIR/node_modules" ]]; then
    echo "    installing dependencies"; (cd "$WEB_DIR" && pnpm install)
  fi
  local log="$LOG_DIR/web.log"
  spawn web "$WEB_DIR" "$log" pnpm dev
  wait_until web "$WEB_TIMEOUT" "curl -fsS http://localhost:$WEB_PORT" "$log"
  ok "web ready — http://localhost:$WEB_PORT"
}
web_down() { info "Stopping web"; stop_process web "$WEB_PORT"; }
web_status() { process_status web "$WEB_PORT"; }
web_logs() { tail -n 100 -f "$LOG_DIR/web.log"; }

process_status() {
  local name="$1" port="$2" pid
  if pid="$(running_pid "$name")"; then
    printf '    %-22s running (PID %s, :%s)\n' "$name" "$pid" "$port"
  elif pid="$(port_pid "$port")"; then
    printf '    %-22s :%s in use by PID %s (not started here)\n' "$name" "$port" "$pid"
  else
    printf '    %-22s stopped\n' "$name"
  fi
}

# --- dispatch ---------------------------------------------------------------

usage() {
  sed -n '2,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 1
}

valid_service() { [[ " ${ALL_SERVICES[*]} " == *" $1 "* ]]; }

main() {
  local action="${1:-}" target="${2:-all}"
  [[ -n "$action" ]] || usage
  [[ "$target" == all ]] || valid_service "$target" || die "unknown service '$target' (expected: ${ALL_SERVICES[*]} or all)"

  local -a services=("${ALL_SERVICES[@]}") reversed=()
  [[ "$target" == all ]] || services=("$target")
  for (( i=${#services[@]}-1; i>=0; i-- )); do reversed+=("${services[i]}"); done

  case "$action" in
    up)      for s in "${services[@]}"; do "${s}_up"; done ;;
    down)    for s in "${reversed[@]}"; do "${s}_down"; done ;;
    restart) for s in "${reversed[@]}"; do "${s}_down"; done
             for s in "${services[@]}"; do "${s}_up"; done ;;
    status)  for s in "${services[@]}"; do echo "$s"; "${s}_status"; done ;;
    logs)    [[ "$target" != all ]] || die "pick one service: logs <${ALL_SERVICES[*]// /|}>"
             "${target}_logs" ;;
    *)       usage ;;
  esac
}

main "$@"
