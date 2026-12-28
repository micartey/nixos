#!/usr/bin/env bash
set -euo pipefail

# Starting a Claude Agent chat refreshes OpenCode's cached model list.
exec opencode run \
    --archived \
    --title 'Refresh Claude Agent models' \
    --model claude-agent/opus \
    'Reply only OK. Do not use any tools.'
