# Short names for commands.

alias ls="eza --icons=auto"
alias mp="multipass"
alias pn="pnpm"
alias copilot="copilot --banner"
alias cl="clear"
alias weather="curl wttr.in/budapest"
alias vim="nvim"
alias opencode="opencode --auto"
alias openc="opencode"
alias lazycmd="procui"
alias cdobsidianvault='cd "$HOME/Library/Mobile Documents/com~apple~CloudDocs/bator-obsidian-vault-synced"'
alias lg="lazygit"
alias ld="lazydocker"
alias clod="claude --dangerously-skip-permissions"
alias tailscale="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
alias j="just"

# Claude Code profiles; both go through claude() in functions.zsh.
alias claudew='CLAUDE_CONFIG_DIR=~/.claude-work claude'
alias claudep='CLAUDE_CONFIG_DIR=~/.claude-personal claude'
