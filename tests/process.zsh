# Portable wall-clock guard: independent of Neovim's event loop.
zmodload zsh/zselect

run_with_timeout() {
  local limit=$1
  shift
  "$@" &
  local child=$! deadline=$((SECONDS + limit)) rc=0
  while kill -0 "$child" 2>/dev/null; do
    if ((SECONDS >= deadline)); then
      kill -TERM "$child" 2>/dev/null || true
      zselect -t 100 || true
      if kill -0 "$child" 2>/dev/null; then kill -KILL "$child" 2>/dev/null || true; fi
      wait "$child" 2>/dev/null || true
      print -u2 "Timed out after ${limit}s: $1"
      return 124
    fi
    zselect -t 10 || true
  done
  wait "$child" || rc=$?
  return "$rc"
}
