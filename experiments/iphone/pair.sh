#!/bin/bash
# Local approval only. Never take a pairing code from the network.
set -eu
umask 077
cd "$(dirname "$0")/.run"
read -rp "Code shown on your iPhone: " code
code=${code//-/}
code=${code// /}
[[ $code =~ ^[[:xdigit:]]{12}$ ]] || { echo "Expected 12 hex digits"; exit 1; }
printf '%s' "$code" >approval.tmp
mv -f approval.tmp approval
