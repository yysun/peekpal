#!/bin/bash
# Make a Finder launcher for this staged viewer. Isolate trial preferences from the released app.
set -eu
project=$(cd "${1:?workspace required}" && pwd -P)
cd "$(dirname "$0")"
test -f .run/mac/main.tscn
test -x /Applications/Godot.app/Contents/MacOS/Godot
umask 077
mkdir -p .run/preferences
osacompile -o PeekPal.app -e 'on run
    set resources to POSIX path of (path to resource "launch")
    do shell script "/bin/bash " & quoted form of resources
end run'
{
  printf '#!/bin/bash\n'
  printf 'exec /usr/bin/open -n /Applications/Godot.app --args --path %q --log-file %q -- %q %q\n' "$PWD/.run/mac" "$PWD/.run/desktop.log" "--project=$project" "--history-home=$PWD/.run/preferences"
} > PeekPal.app/Contents/Resources/launch
codesign --force --sign - PeekPal.app
