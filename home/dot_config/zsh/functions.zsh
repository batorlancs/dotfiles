# Functions that change the current shell or wrap a command. Anything that can
# be a script is one, in ~/.local/bin.

# Refuse bare `claude`: always pick a profile via claudew / claudep.
claude() {
  if [[ -z "$CLAUDE_CONFIG_DIR" ]]; then
    print -u2 -P "%F{yellow}Bare 'claude' is disabled. Use %F{cyan}claudew%F{yellow} (work) or %F{cyan}claudep%F{yellow} (personal).%f"
    return 1
  fi
  # My own slash commands are a local plugin, passed when it is there
  # (docs/agents.md).
  local plugin=~/.config/claude-plugins/x
  if [[ -d $plugin ]]; then
    command claude --plugin-dir "$plugin" "$@"
  else
    command claude "$@"
  fi
}

# Get the IPv4 address of a Multipass VM
mpip() {
  # Check if a VM name was provided
  if [ -z "$1" ]; then
    echo "Usage: mpip <vm_name>"
    return 1
  fi
  
  # Run the command with the provided VM name ($1)
  mp info "$1" | grep "IPv4" | awk '{print $2}'
}

# connect to existing opencode instance
opca() {
  local username=$(whoami)
  local ownip=$(tailscale ip -4)
  local password="$(
    security find-generic-password \
      -a "$username" \
      -s "opencode-server" \
      -w
  )" || return 1

  export OPENCODE_SERVER_USERNAME="$username"
  export OPENCODE_SERVER_PASSWORD="$password"

  opencode attach "http://$ownip:4096"
}

# opencode remote control
opcweb() {
  local username=$(whoami)
  local ownip=$(tailscale ip -4)
  local password

  password="$(
    security find-generic-password \
      -a "$username" \
      -s "opencode-server" \
      -w
  )" || return 1

  export OPENCODE_SERVER_USERNAME="$username"
  export OPENCODE_SERVER_PASSWORD="$password"

  opencode web --hostname "$ownip"  --port 4096
}
