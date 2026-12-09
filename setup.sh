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

ln -sf $PWD/zsh/* $HOME/
ln -sf $PWD/git $HOME/.config/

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


    mkdir -p $HOME/Library/LaunchAgents
    ln -sf $PWD/amp/* $HOME/.amp/
    ln -sf $PWD/LaunchAgents/* $HOME/Library/LaunchAgents/

    launchctl bootout "gui/$(id -u)/com.ampcode.runner" 2>/dev/null || true
    while launchctl print "gui/$(id -u)/com.ampcode.runner" >/dev/null 2>&1; do sleep 0.5; done
    launchctl enable "gui/$(id -u)/com.ampcode.runner"
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.ampcode.runner.plist"

    "$HOME/.amp/bin/amp" orb provider ensure --default erazemk-orbs
    launchctl bootout "gui/$(id -u)/com.ampcode.orbs" 2>/dev/null || true
    while launchctl print "gui/$(id -u)/com.ampcode.orbs" >/dev/null 2>&1; do sleep 0.5; done
    launchctl enable "gui/$(id -u)/com.ampcode.orbs"
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.ampcode.orbs.plist"

    mkdir -p $HOME/.local/bin

    if [[ ! -x "$HOME/.local/bin/code" ]]; then
        curl -fsSL 'https://code.visualstudio.com/sha/download?build=stable&os=cli-darwin-arm64' | tar -xf - -C $HOME/.local/bin
        chmod +x $HOME/.local/bin/code
    fi
    if [[ ! -f "$HOME/Library/LaunchAgents/com.visualstudio.code.tunnel.plist" ]]; then
        code tunnel service install --accept-server-license-terms --name eRMBP
        launchctl unload $HOME/com.visualstudio.code.tunnel.plist
        mv $HOME/com.visualstudio.code.tunnel.plist $HOME/Library/LaunchAgents/
        launchctl bootstrap gui/$(id -u) $HOME/Library/LaunchAgents/com.visualstudio.code.tunnel.plist
    fi

    if [ "$(pmset -g | awk '$1 == "SleepDisabled" {print $2}')" != 1 ]; then
        sudo pmset -c disablesleep 1
    fi
fi

if ! gh auth status --hostname github.com >/dev/null 2>&1; then
	gh auth login --hostname github.com --git-protocol https --web --clipboard
fi
