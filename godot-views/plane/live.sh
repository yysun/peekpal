#!/bin/bash
# Start the project skill from the viewer source directory.
exec /bin/bash "$(dirname "$0")/../../.agents/skills/peekpal/live.sh" plane
