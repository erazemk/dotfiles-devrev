#!/usr/bin/env bash

set -euo pipefail
shopt -s dotglob

export HOMEBREW_NO_ENV_HINTS=1

eWMBP=false
eRMBP=false

if [[ $(scutil --get ComputerName) == "eWMBP" ]]; then
    eWMBP=true
fi
if [[ $(scutil --get ComputerName) == "eRMBP" ]]; then
    eRMBP=true
fi
if [[ $eWMBP == false ]] && [[ $eRMBP == false ]]; then
    echo "Can't setup dotfiles on this machine"
    exit 1
fi

if [[ ! -x /opt/homebrew/bin/brew ]]; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

ln -sf $PWD/zsh/* ~/
ln -sf $PWD/git ~/.config/

if [[ $eWMBP == true ]]; then
    brew install --cask ampcode/tap/amp@beta pearcleaner rectangle visual-studio-code
    brew install --formulae gh
fi

if [[ $eRMBP == true ]]; then
    brew install awscli gh go jq tmux

    if [[ ! -x "$HOME/.amp/bin/amp" ]]; then
    curl -fsSL https://ampcode.com/install.sh | bash
    fi

    if [[ "$("$HOME/.amp/bin/amp" account list)" == "No saved accounts." ]]; then
        "$HOME/.amp/bin/amp" login
    fi


    mkdir -p ~/Library/LaunchAgents
    ln -sf $PWD/amp/* ~/.amp/
    ln -sf $PWD/LaunchAgents/* ~/Library/LaunchAgents/

    launchctl bootout "gui/$(id -u)/com.ampcode.runner" 2>/dev/null || true
    while launchctl print "gui/$(id -u)/com.ampcode.runner" >/dev/null 2>&1; do sleep 0.5; done
    launchctl enable "gui/$(id -u)/com.ampcode.runner"
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.ampcode.runner.plist"

    launchctl bootout "gui/$(id -u)/com.ampcode.orbs" 2>/dev/null || true
    while launchctl print "gui/$(id -u)/com.ampcode.orbs" >/dev/null 2>&1; do sleep 0.5; done
    launchctl enable "gui/$(id -u)/com.ampcode.orbs"
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.ampcode.orbs.plist"
fi

if ! gh auth status --hostname github.com >/dev/null 2>&1; then
	gh auth login --hostname github.com --git-protocol https --web --clipboard
fi
