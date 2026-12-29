# Everyday commands for this repository. `just` alone lists them.
# The chezmoi ones name this checkout as the source, so they also work in a
# copy of the repository that chezmoi does not point at.

src := justfile_directory()

_default:
    @just --list --unsorted

# What `chezmoi apply` would change in $HOME
diff:
    chezmoi --source "{{src}}" diff

# Which files differ between $HOME and the repository
status:
    chezmoi --source "{{src}}" status

# Write the repository to $HOME
apply:
    chezmoi --source "{{src}}" apply

# Everything below: run it before a commit
check: check-templates check-shell check-plists check-private

# Every template renders
check-templates:
    @chezmoi --source "{{src}}" diff > /dev/null && echo "templates: ok"

# shellcheck, errors only, on every sh and bash script (templates are rendered first), and a syntax check of the zsh files
check-shell:
    #!/bin/sh
    set -eu
    cd "{{src}}"
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    fail=0 count=0
    for f in install $(git ls-files tools home); do
      [ -f "$f" ] || continue
      case "$f" in
        home/.chezmoitemplates/*) continue ;;
        *.tmpl) out="$tmp/$(echo "$f" | tr '/ ' '__')"
                chezmoi --source "{{src}}" execute-template < "$f" > "$out" 2>/dev/null || continue ;;
        *) out=$f ;;
      esac
      case "$(head -c 64 "$out" | head -n 1)" in
        '#!/bin/sh'*|'#!/bin/bash'*|'#!/usr/bin/env bash'*|'#!/usr/bin/env sh'*) ;;
        *) continue ;;
      esac
      count=$((count + 1))
      shellcheck --severity=error "$out" || { echo "^ $f"; fail=1; }
    done
    if command -v zsh > /dev/null; then
      for f in home/dot_zshrc home/dot_config/zsh/*.zsh; do
        zsh -n "$f" || fail=1
      done
    fi
    [ "$fail" = 0 ] && echo "shell: ok ($count scripts)"
    exit "$fail"

# The LaunchAgents are valid property lists (macOS only)
check-plists:
    #!/bin/sh
    set -eu
    cd "{{src}}"
    command -v plutil > /dev/null || { echo "plists: skipped, no plutil"; exit 0; }
    plutil -lint -s home/private_Library/LaunchAgents/*.plist && echo "plists: ok"

# No value of private.toml is written in a tracked file
check-private:
    #!/bin/sh
    set -eu
    cd "{{src}}"
    [ -f home/.chezmoidata/private.toml ] || { echo "private: skipped, no private.toml"; exit 0; }
    fail=0
    # Every string in private.toml of three characters or more, except the
    # placeholders that private.example.toml has too.
    chezmoi --source "{{src}}" data --format json \
      | jq -r '.private | .. | strings | select(length >= 3)' | sort -u > "${TMPDIR:-/tmp}/private-values.$$"
    while IFS= read -r value; do
      grep -qF -- "$value" home/.chezmoidata/private.example.toml && continue
      if git ls-files -z | xargs -0 grep -nwIF -- "$value" /dev/null; then
        fail=1
      fi
    done < "${TMPDIR:-/tmp}/private-values.$$"
    rm -f "${TMPDIR:-/tmp}/private-values.$$"
    [ "$fail" = 0 ] && echo "private: ok" || echo "private: the lines above hold a value from private.toml"
    exit "$fail"
