#!/bin/sh
{{- /*
  Loads one LaunchAgent. Every 20-service script is only a call of this:

    {{ template "launch-agent.sh" (dict "name" "macbar") }}

  name   the command in ~/.local/bin; the agent is com.gergelybator.<name> and
         its plist is home/private_Library/LaunchAgents/com.gergelybator.<name>.plist
  watch  optional, more source files whose change loads the agent again

  The hashes make chezmoi run the script again when the plist or a watched
  file changes. Each agent has its own script so that a change to one does not
  restart the others.
*/}}
# Load the {{ .name }} LaunchAgent, which starts it at login and keeps it alive.
# plist sha256: {{ include (printf "private_Library/LaunchAgents/com.gergelybator.%s.plist" .name) | sha256sum }}
{{- range (get . "watch" | default list) }}
# {{ . }} sha256: {{ include . | sha256sum }}
{{- end }}
set -eu

BIN="$HOME/.local/bin/{{ .name }}"
LABEL="com.gergelybator.{{ .name }}"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

if [ ! -x "$BIN" ]; then
  echo "{{ .name }}: $BIN is missing; build it with its ./run, which also starts it"
  exit 0
fi

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "{{ .name }}: LaunchAgent loaded"
