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
if ! command -v nvm &> /dev/null; then
  echo "Installing nvm..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
else
  echo "nvm is already installed."
fi

for cmd in node npm npx; do
  sudo tee "/usr/local/bin/$cmd" > /dev/null << 'EOF'
#!/usr/bin/env bash
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
exec "$NVM_BIN/$(basename "$0")" "$@"
EOF
  sudo chmod +x "/usr/local/bin/$cmd"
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
echo "Copying configuration files (new files only)..."
# -r: recursive, -v: verbose, --ignore-existing: don't overwrite
rsync -rv --ignore-existing files/ ~/

# macOS specific files
if [ "$(uname -s)" = "Darwin" ]; then
  echo "Copying macOS specific configuration files (new files only)..."
  rsync -rv --ignore-existing mac_files/ ~/
fi

# Binaries
echo "Copying binary files (new files only)..."
mkdir -p ~/.local/bin/
rsync -rv --ignore-existing bin/ ~/.local/bin/

echo "------------------------------------------------"
echo "Installation complete!"
echo "Please close and reopen your terminal."
echo "If zsh doesn't start, you may need to log out and log back in."
echo "Run 'p10k configure' to customize your prompt."
echo "------------------------------------------------"
