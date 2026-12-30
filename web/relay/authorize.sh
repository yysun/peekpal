#!/bin/sh
# Run once in the workspace, with the publisher credential on hidden stdin.
# A request ID isolates a short-lived Sites handoff from legacy temporary access.
set -eu
set +x
umask 077
origin=${1:?Pass your private relay HTTPS origin}
origin=${origin%/}
if ! printf '%s' "$origin" | /usr/bin/grep -Eq '^(https://[A-Za-z0-9.-]+|http://127\.0\.0\.1)(:[0-9]{1,5})?$' || [ "$(printf '%s' "$origin" | wc -l)" -ne 0 ]; then
  echo "Use the relay HTTPS origin, or http://127.0.0.1:8787 for local testing." >&2
  exit 2
fi
case "$origin" in
  *.chatgpt.site) target=${origin#https://} ;;
  *) target=$origin ;;
esac
shift
request=
if [ "$#" -gt 0 ] && [ "$1" != --history-home ]; then request=$1; shift; fi
if [ "$#" -eq 0 ]; then
  history=$(node -p 'require("node:os").homedir() + "/.peekpal"')
elif [ "$#" -eq 2 ] && [ "$1" = --history-home ]; then
  history=$2
else
  exit 2
fi
case "$history" in /*) ;; *) echo "Use an absolute history directory." >&2; exit 2 ;; esac
dir=$history/plane-web
mkdir -p "$dir"
[ "$(/usr/bin/stat -f '%u %Op' "$dir")" = "$(id -u) 40700" ] || exit 1
ttl=86400
if [ -n "$request" ]; then
  [ "$target" != "$origin" ] && [ "${#request}" -eq 16 ] || exit 2
  case "$request" in *[!0-9a-f]*) exit 2 ;; esac
  ttl=300
fi
key=$(printf '%s' "$request$(pwd -P)" | /usr/bin/shasum -a 256 | cut -d' ' -f1)
socket=$dir/$(printf '%.16s' "$key").sock
if [ -t 0 ]; then
  stty -echo
  trap 'stty echo' EXIT
fi
printf 'Ready for private access to %s on stdin.\n' "$origin" >&2
IFS= read -r access
[ -n "$access" ] || exit 1
if [ "$target" = "$origin" ]; then
  printf '%s' "$access" | /usr/bin/grep -Eq '^[a-f0-9]{64}$' || { echo "Invalid publisher key." >&2; exit 2; }
fi
if [ -S "$socket" ]; then
  printf 'protocol=https\nhost=peekpal.local\npath=%s\n\n' "$key" | /usr/bin/git credential-cache --socket "$socket" erase
fi
expiry=$(($(date +%s) + ttl))
{
  printf 'protocol=https\nhost=peekpal.local\npath=%s\n' "$key"
  printf 'username=%s\n' "$target"
  printf 'password=%s\npassword_expiry_utc=%s\n\n' "$access" "$expiry"
} | /usr/bin/perl -MPOSIX -e 'POSIX::setsid() >= 0 or die; exec "/usr/bin/git", @ARGV' credential-cache --socket "$socket" --timeout "$ttl" store
[ -S "$socket" ]
