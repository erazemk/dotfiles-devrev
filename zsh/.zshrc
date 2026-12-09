alias mv='mv -iv'
alias rm='rm -Iv'
alias cp='cp -Riv'
alias mkdir='mkdir -p'
alias cdtmp='cd $(mktemp -d)'
alias update='brew update && brew upgrade && brew autoremove && brew cleanup'

jwt() {
  jq -R 'split(".") | .[1] | @base64d | fromjson' <<< $1
}
