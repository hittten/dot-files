#!/usr/bin/env bash

# Exit immediately if a command exits with a non-zero status.
set -e

# --- Helper Functions ---
install_package() {
    if [ "$(uname)" == "Darwin" ]; then
        if ! command -v brew &> /dev/null; then
            echo "Homebrew not found. Please install it first."
            exit 1
        fi
        brew install "$1"
    else
        sudo apt-get update
        sudo apt-get install -y "$1"
    fi
}

sync_files() {
    local src_dir="$1" dest_dir="$2"
    mkdir -p "$dest_dir"
    shopt -s dotglob nullglob
    for src in "$src_dir"/*; do
        [ -f "$src" ] || continue
        local dest="$dest_dir/$(basename "$src")"
        if [ ! -e "$dest" ]; then
            cp -a "$src" "$dest"
            echo "[NUEVO] $dest"
        elif ! cmp -s "$src" "$dest"; then
            while true; do
                read -rp "[DIFERENTE] $dest — ¿[N]o tocar / [d]iff / [y] sobrescribir / [m]ezclar (vimdiff)?: " opt
                case "$opt" in
                    [dD]) diff -u --color=auto "$dest" "$src" || true ;;
                    [yY]) cp -a "$src" "$dest"; echo " -> Sobrescrito."; break ;;
                    [mM]) vim -d "$dest" "$src"; break ;;
                    *)    echo " -> Conservado el actual."; break ;;
                esac
            done
        fi
    done
    shopt -u dotglob nullglob
}

# --- Zsh Installation ---
if ! command -v zsh &> /dev/null; then
    echo "zsh could not be found, installing..."
    install_package zsh
fi

# TODO: fix autocomplete for installs CLI's

# --- Set zsh as default shell ---
# Check if the user's login shell is already zsh
if ! getent passwd "$USER" | cut -d: -f7 | grep -q "zsh"; then
    echo "Setting zsh as default shell..."
    # This command usually requires user password
    chsh -s "$(which zsh)"
    echo "Default shell changed to zsh. You may need to log out and log back in for the change to take effect."
else
    echo "zsh is already the default shell."
fi

# --- Powerlevel10k Installation ---
if [ ! -d "$HOME/powerlevel10k" ]; then
  echo "Instalando Powerlevel10k..."
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ~/powerlevel10k
  echo 'source ~/powerlevel10k/powerlevel10k.zsh-theme' >>~/.zshrc
else
  echo "Powerlevel10k is already installed."
fi

# --- nvm Installation ---
if [ ! -d "$HOME/.nvm" ]; then
  echo "Installing nvm..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
else
  echo "nvm is already installed."
fi

for cmd in node npm npx; do
  if [ ! -f "/usr/local/bin/$cmd" ]; then
    sudo tee "/usr/local/bin/$cmd" > /dev/null << 'EOF'
#!/usr/bin/env bash
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
exec "$NVM_BIN/$(basename "$0")" "$@"
EOF
    sudo chmod +x "/usr/local/bin/$cmd"
  fi
done

# --- Terraform Installation ---
if ! command -v terraform &> /dev/null; then
    echo "Terraform not found, installing..."
    if [ "$(uname)" == "Darwin" ]; then
        echo "Installing Terraform for macOS..."
        brew tap hashicorp/tap
        brew install hashicorp/tap/terraform
    else
        echo "Installing Terraform for Linux..."
        
        wget -O - https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release || lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
        sudo apt update && sudo apt install terraform
    fi
else
    echo "Terraform is already installed."
fi

# --- File Synchronization ---
echo "Synchronizing configuration files..."
sync_files files "$HOME"

# macOS specific files
if [ "$(uname -s)" = "Darwin" ]; then
  echo "Synchronizing macOS configuration files..."
  sync_files mac_files "$HOME"
fi

# Binaries
echo "Synchronizing binary files..."
sync_files bin "$HOME/.local/bin"

echo "------------------------------------------------"
echo "Installation complete!"
echo "Please close and reopen your terminal."
echo "If zsh doesn't start, you may need to log out and log back in."
echo "Run 'p10k configure' to customize your prompt."
echo "------------------------------------------------"
