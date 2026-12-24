#!/bin/bash
# Delegate to the project-wide packager.
exec /bin/bash "$(dirname "$0")/../package.sh" "$@"
