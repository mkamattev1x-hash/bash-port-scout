#!/usr/bin/env bash

VERSION="0.1.0"
DEFAULT_HOST="127.0.0.1"
DEFAULT_PORTS="22,80,443,3000,5000,8000,8080"
TIMEOUT_SECONDS=1
DEMO=0
QUIET=0

usage() {
  cat <<'USAGE'
Usage: ./port_scout.sh [options]
Scan a small list of localhost ports with Bash /dev/tcp.
Options:
  -h, --host HOST       Host to scan (default: 127.0.0.1)
  -p, --ports LIST      Comma or space separated ports
  -t, --timeout SEC     Per-port timeout in seconds (default: 1)
  -d, --demo            Use built-in sample results, no network needed
  -q, --quiet           Print only open ports
  -V, --version         Print version
      --help            Show this help
USAGE
}

fail() {
  printf 'port-scout: %s\n' "$*" >&2
  exit 2
}

normalize_ports() {
  printf '%s\n' "$1" | tr ',[:space:]' '\n' | sed '/^$/d'
}

valid_port() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "$1" -ge 1 ] 2>/dev/null && [ "$1" -le 65535 ] 2>/dev/null
}

tcp_probe() {
  host=$1
  port=$2

  if command -v timeout >/dev/null 2>&1; then
    timeout "$TIMEOUT_SECONDS" bash -c '</dev/tcp/"$1"/"$2"' _ "$host" "$port" \
      >/dev/null 2>&1
  else
    bash -c '</dev/tcp/"$1"/"$2"' _ "$host" "$port" >/dev/null 2>&1
  fi
}

demo_status() {
  case "$1" in
    22|5432|8000) printf 'open' ;;
    80|443|3000|5000|8080) printf 'closed' ;;
    *) printf 'filtered' ;;
  esac
}

status_note() {
  case "$1" in
    open) printf 'accepting TCP connections' ;;
    closed) printf 'no listener responded' ;;
    filtered) printf 'not reachable in demo data' ;;
    skipped) printf 'invalid port' ;;
  esac
}

print_header() {
  [ "$QUIET" -eq 1 ] && return
  printf 'Port Scout %s\n' "$VERSION"
  printf 'Target: %s\n' "$1"
  printf '%-8s %-9s %s\n' "PORT" "STATUS" "NOTE"
  printf '%-8s %-9s %s\n' "----" "------" "----"
}

print_result() {
  port=$1
  status=$2

  if [ "$QUIET" -eq 1 ]; then
    [ "$status" = "open" ] && printf '%s\n' "$port"
    return
  fi

  printf '%-8s %-9s %s\n' "$port" "$status" "$(status_note "$status")"
}

parse_args() {
  HOST=$DEFAULT_HOST
  PORTS=$DEFAULT_PORTS

  while [ "$#" -gt 0 ]; do
    case "$1" in
      -h|--host)
        [ "$#" -ge 2 ] || fail "$1 requires a value"; HOST=$2; shift 2 ;;
      -p|--ports)
        [ "$#" -ge 2 ] || fail "$1 requires a value"; PORTS=$2; shift 2 ;;
      -t|--timeout)
        [ "$#" -ge 2 ] || fail "$1 requires a value"; TIMEOUT_SECONDS=$2; shift 2 ;;
      -d|--demo) DEMO=1; shift ;;
      -q|--quiet) QUIET=1; shift ;;
      -V|--version)
        printf '%s\n' "$VERSION"
        exit 0
        ;;
      --help) usage; exit 0 ;;
      *) fail "unknown option: $1" ;;
    esac
  done
}

main() {
  parse_args "$@"
  case "$TIMEOUT_SECONDS" in
    ''|*[!0-9]*) fail "timeout must be a positive integer" ;;
  esac
  [ "$TIMEOUT_SECONDS" -ge 1 ] || fail "timeout must be at least 1"

  print_header "$HOST"
  normalize_ports "$PORTS" | while IFS= read -r port; do
    if ! valid_port "$port"; then
      print_result "$port" skipped
    elif [ "$DEMO" -eq 1 ]; then
      print_result "$port" "$(demo_status "$port")"
    elif tcp_probe "$HOST" "$port"; then
      print_result "$port" open
    else
      print_result "$port" closed
    fi
  done
}

main "$@"
