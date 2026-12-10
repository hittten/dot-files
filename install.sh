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

get_login_shell() {
    local login_shell=""
    if [ "$(uname -s)" = "Darwin" ]; then
        login_shell=$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}') || true
    elif command -v getent &> /dev/null; then
        login_shell=$(getent passwd "$USER" 2>/dev/null | cut -d: -f7) || true
    fi
    echo "${login_shell:-$SHELL}"
}

install_meslo_fonts() {
    local font_dir
    if [ "$(uname -s)" = "Darwin" ]; then
        font_dir="$HOME/Library/Fonts"
    else
        font_dir="$HOME/.local/share/fonts"
    fi

    local base_url="https://github.com/romkatv/powerlevel10k-media/raw/master"
    local fonts=(
        "MesloLGS NF Regular.ttf"
        "MesloLGS NF Bold.ttf"
        "MesloLGS NF Italic.ttf"
        "MesloLGS NF Bold Italic.ttf"
    )

    local downloaded=0
    for font in "${fonts[@]}"; do
        if [ ! -f "$font_dir/$font" ]; then
            if [ "$downloaded" -eq 0 ]; then
                echo "Installing MesloLGS NF fonts..."
                mkdir -p "$font_dir"
            fi
            local encoded_font="${font// /%20}"
            curl -fsSL "$base_url/$encoded_font" -o "$font_dir/$font.tmp"
            mv "$font_dir/$font.tmp" "$font_dir/$font"
            downloaded=1
        fi
    done

    if [ "$downloaded" -eq 1 ]; then
        if [ "$(uname -s)" != "Darwin" ] && command -v fc-cache &> /dev/null; then
            fc-cache -f "$font_dir"
        fi
        echo "MesloLGS NF fonts installed in $font_dir."
    else
        echo "MesloLGS NF fonts are already installed."
    fi
}

python_is_supported() {
    local py="$1"
    [ -n "$py" ] && [ -x "$py" ] && "$py" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' 2>/dev/null
}

install_gcloud() {
    if command -v gcloud &> /dev/null && gcloud --version &> /dev/null; then
        echo "gcloud is already installed."
        return
    fi

    if [ "$(uname -s)" = "Darwin" ] && [ -x "$HOME/google-cloud-sdk/bin/gcloud" ] \
        && "$HOME/google-cloud-sdk/bin/gcloud" --version &> /dev/null \
        && grep -q "google-cloud-sdk/path.zsh.inc" "$HOME/.zshrc" 2>/dev/null; then
        echo "gcloud is already installed."
        return
    fi

    echo "gcloud not found, installing..."
    if [ "$(uname -s)" = "Darwin" ]; then
        local gcloud_python=""
        if python_is_supported "${CLOUDSDK_PYTHON:-}"; then
            gcloud_python="$CLOUDSDK_PYTHON"
        elif python_is_supported "$(command -v python3 2>/dev/null || true)"; then
            gcloud_python="$(command -v python3)"
        else
            local brew_prefix
            brew_prefix="$(brew --prefix)"
            if ! python_is_supported "$brew_prefix/bin/python3"; then
                echo "Python 3.10+ not found, installing Python via Homebrew..."
                brew install python
            fi
            gcloud_python="$brew_prefix/bin/python3"
        fi

        if ! python_is_supported "$gcloud_python"; then
            echo "Error: Compatible Python 3.10+ interpreter not found for gcloud."
            exit 1
        fi

        if [ ! -x "$HOME/google-cloud-sdk/install.sh" ]; then
            local arch url tmpdir
            arch="$(uname -m)"
            case "$arch" in
                arm64)  url="https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-darwin-arm.tar.gz" ;;
                x86_64) url="https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-darwin-x86_64.tar.gz" ;;
                *)
                    echo "Unsupported macOS architecture for gcloud: $arch"
                    exit 1
                    ;;
            esac

            echo "Installing Google Cloud CLI for macOS ($arch)..."
            tmpdir="$(mktemp -d)"
            curl -fsSL "$url" -o "$tmpdir/google-cloud-cli.tar.gz"
            rm -rf "$HOME/google-cloud-sdk"
            tar -xf "$tmpdir/google-cloud-cli.tar.gz" -C "$HOME"
            rm -rf "$tmpdir"
        else
            echo "Completing Google Cloud CLI setup in $HOME/google-cloud-sdk..."
        fi

        CLOUDSDK_PYTHON="$gcloud_python" "$HOME/google-cloud-sdk/install.sh" \
            --quiet \
            --path-update=true \
            --command-completion=true \
            --rc-path="$HOME/.zshrc"

        if ! grep -q "CLOUDSDK_PYTHON" "$HOME/.zshrc" 2>/dev/null; then
            echo "export CLOUDSDK_PYTHON=\"$gcloud_python\"" >> "$HOME/.zshrc"
        fi
    else
        echo "Installing Google Cloud CLI for Linux (APT)..."
        sudo apt-get update
        sudo apt-get install -y apt-transport-https ca-certificates gnupg curl
        sudo install -m 0755 -d /etc/apt/keyrings
        curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --dearmor --yes -o /etc/apt/keyrings/cloud.google.gpg
        echo "deb [signed-by=/etc/apt/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list > /dev/null
        sudo apt-get update
        sudo apt-get install -y google-cloud-cli
    fi
}

# --- Homebrew Installation (macOS) ---
if [ "$(uname -s)" = "Darwin" ]; then
    if ! command -v brew &> /dev/null && [ ! -x /opt/homebrew/bin/brew ] && [ ! -x /usr/local/bin/brew ]; then
        echo "Homebrew not found, installing..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    else
        echo "Homebrew is already installed."
    fi

    if ! command -v brew &> /dev/null; then
        if [ -x /opt/homebrew/bin/brew ]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [ -x /usr/local/bin/brew ]; then
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi
fi

# --- Zsh Installation ---
if ! command -v zsh &> /dev/null; then
    echo "zsh could not be found, installing..."
    install_package zsh
fi

# TODO: fix autocomplete for installs CLI's

# --- Set zsh as default shell ---
# Check if the user's login shell is already zsh
if ! get_login_shell | grep -q "zsh"; then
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

install_meslo_fonts

# --- nvm Installation ---
if [ ! -d "$HOME/.nvm" ]; then
  echo "Installing nvm..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
else
  echo "nvm is already installed."
fi

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

if [ ! -d "$NVM_DIR/versions/node" ] || [ -z "$(ls -A "$NVM_DIR/versions/node")" ]; then
  echo "No Node.js version found, installing LTS..."
  nvm install --lts
else
  echo "Node.js is already installed ($(nvm current))."
fi

for cmd in node npm npx; do
  if [ ! -f "/usr/local/bin/$cmd" ]; then
    [ -d "/usr/local/bin" ] || sudo mkdir -p /usr/local/bin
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

# --- Google Cloud CLI Installation ---
install_gcloud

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
echo "Set your terminal font to 'MesloLGS NF' to display Powerlevel10k icons."
echo "------------------------------------------------"
