#!/bin/bash
# Terminal approvals have been retired. Open the workspace shortcut for on-screen pairing.
set -eu
cd "$(dirname "$0")"
echo 'Use Pair iPhone in the PeekPal window and compare the code on both devices.'
open PeekPal.app
