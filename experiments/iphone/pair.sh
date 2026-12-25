#!/bin/bash
# Provision the already installed app through the trusted device channel.
set -eu
cd "$(dirname "$0")/.run"
xcrun devicectl device copy to --device "$PHONE" --domain-type appDataContainer --domain-identifier com.yysun.peekpal.demo --source "${1:-$PWD/ticket.json}" --destination Documents/ticket.json
xcrun devicectl device process launch --device "$PHONE" --terminate-existing com.yysun.peekpal.demo
