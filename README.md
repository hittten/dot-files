# Dot files

Pretty bash terminal (windows: git-bash) with git and more.

## Install

- bash: `./install.sh`
- windows: (git-bash) `./install_win.sh`

After install please update `~/.gitconfig` with your name and email 

## Features

### Scripts (`bin/`)
- `ws-backup`: Respalda `~/Workspace` en `~/Backups/workspace-YYYYMMDD-HHMMSS.tar.gz` excluyendo `node_modules` a cualquier profundidad y ejecutando `git fetch --all -p` previo en cada proyecto (`ws-backup --help` para ver opciones como `--no-fetch`, `--clean`, `--dry-run` y `-o`).

### Bash aliases
```bash
alias ll='ls -lF'
alias la='ls -AlF'
alias l='ls -CF'
alias sl='ls'
alias cd..='cd ..'
alias gti='git'
alias gz='tar czvf'
alias ugz='tar xzvf'
alias update='sudo apt-get update && sudo apt-get upgrade && sudo apt-get dist-upgrade'
alias gdeploy='git push origin dev && git co pre && git merge dev && git push origin pre && git co main && git merge pre && git push origin main && git co dev'
```

### Git config

```
[alias]
    st = status -sb
    ci = commit
    co = checkout
    br = branch
    df = diff
    pr = pull --rebase --stat
    lg = log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %Cblue<%an>%Creset' --abbrev-commit --date=relative --all
[color]
    ui = always
[core]
    editor = vim
    excludesfile = ~/.gitignore
    autocrlf = input
[user]
    name = usuario
    email = usuario@email.com
```
