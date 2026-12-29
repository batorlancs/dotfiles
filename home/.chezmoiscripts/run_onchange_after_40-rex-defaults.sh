#!/bin/sh
# Rex keeps its settings in user defaults, not in a file, so they are written
# here. chezmoi runs this again whenever the file changes. Rex picks up the
# window settings on its next start.
#
# The window settings need Advanced customization (Settings > Appearance),
# which is still an experiment. The interface style is blendTheme, glass that
# keeps the theme's colours (useTheme is opaque), but with transparency at 0
# the window shows nothing of the desktop: an opaque window in the theme's
# colours, and plain panes (no pane glass).
#
# If the desktop should show through again: transparency well above 10 percent
# (Rex shows little at that), blur from 0 (sharp) through 100 (the system's)
# to 200, and brightness below 0 to darken the desktop behind the window (see
# docs/rex.md, for what was measured).
set -eu

domain=com.superlogical.rex

defaults write "$domain" Workspace.experiments.isAdvancedAppearanceEnabled -bool true
defaults write "$domain" Workspace.usesAdvancedCustomization -bool true
defaults write "$domain" Workspace.interfaceStyle -string blendTheme
defaults write "$domain" Workspace.usesPaneGlass -bool false
defaults write "$domain" Workspace.windowTransparencyPercent -float 0
defaults write "$domain" Workspace.windowBlurPercent -float 20
defaults write "$domain" Workspace.windowBrightnessPercent -float 1
defaults write "$domain" Workspace.windowSaturationPercent -float 0

# The terminal font. OpenMono Nerd Condensed is OpenMono Nerd (the terminal
# cut, with Nerd Font icons one cell wide) squeezed horizontally to OpenMono's
# Condensed cell width (525/600), close to Iosevka's 500. Official OpenMono
# Nerd only comes at Normal width (600), so the condensed family is generated
# from OpenMono Nerd 1.002 and installed in ~/Library/Fonts beside it.
defaults write "$domain" Workspace.terminalFontName -string "OpenMono Nerd Condensed"
defaults write "$domain" Workspace.terminalFontPointSize -float 13

# No contrast correction: Rex otherwise raises any text colour close to the
# background, so Neovim's dim comments and line numbers (comment and ghost in
# colors.toml) all came out as the same mid grey.
defaults write "$domain" Workspace.terminalImproveTextContrast -bool false

# Padding stays the theme's background: no Fill Padding with Program Colors
# (background is off, extend automatic, extend-always always). Filled, Neovim's
# edge cells stretched into the padding on every side; Rex can't fill only the
# top and bottom.
defaults write "$domain" Workspace.terminalPaddingColor -string background
