#!/usr/bin/env bash
# ==============================================================================
# Script de instalación automatizada de Antigravity Desktop para Ubuntu WSL 2
# Formato: AppImage Oficial con auto-actualización nativa
# Repositorio: dot-files
# ==============================================================================
set -euo pipefail

APP_DIR="$HOME/Applications"
APP_FILE="$APP_DIR/Antigravity.AppImage"
WRAPPER_PATH="/usr/local/bin/antigravity"
DESKTOP_ENTRY_PATH="/usr/share/applications/antigravity.desktop"

# Ayuda
if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    echo "Uso: $0 [URL_DESCARGA_APPIMAGE_O_TARGZ]"
    echo ""
    echo "Parámetros:"
    echo "  URL (Opcional): Enlace directo de descarga del archivo .AppImage (o .tar.gz)"
    echo ""
    echo "Ejemplo:"
    echo "  $0 https://storage.googleapis.com/.../Antigravity.AppImage"
    echo ""
    echo "Si no se especifica el parámetro, el script te solicitará la URL de forma interactiva."
    exit 0
fi

# 1. Obtener la URL de descarga
ANTIGRAVITY_URL="${1:-}"

if [[ -z "$ANTIGRAVITY_URL" ]]; then
    echo "===================================================================="
    echo "  Instalación de Antigravity Desktop para Ubuntu WSL 2 (AppImage)"
    echo "===================================================================="
    echo ""
    echo "Para obtener el enlace de descarga oficial de Google:"
    echo "  1. Entra en tu navegador a: https://antigravity.google/download?os=linux"
    echo "  2. Haz clic derecho sobre el botón de descarga (.AppImage o .tar.gz)"
    echo "  3. Selecciona 'Copiar enlace'"
    echo "===================================================================="
    echo ""
    read -rp "Pega aquí la URL de descarga: " ANTIGRAVITY_URL
    echo ""
fi

# Si el usuario pegó el enlace del tar.gz por error, convertir automáticamente a AppImage oficial
if [[ "$ANTIGRAVITY_URL" =~ Antigravity\.tar\.gz ]]; then
    echo "Detectado enlace .tar.gz. Convirtiendo automáticamente al paquete oficial .AppImage..."
    ANTIGRAVITY_URL="${ANTIGRAVITY_URL/Antigravity.tar.gz/Antigravity.AppImage}"
elif [[ "$ANTIGRAVITY_URL" =~ \.tar\.gz$ ]]; then
    echo "Detectado enlace .tar.gz. Cambiando extensión a .AppImage..."
    ANTIGRAVITY_URL="${ANTIGRAVITY_URL/%.tar.gz/.AppImage}"
fi

# Validar formato
if [[ -z "$ANTIGRAVITY_URL" || ! "$ANTIGRAVITY_URL" =~ ^https?:// ]]; then
    echo "[ERROR] La URL proporcionada no es válida. Debe comenzar por http:// o https://" >&2
    exit 1
fi

echo "======================================================"
echo "  Iniciando instalación con el paquete AppImage:"
echo "  $ANTIGRAVITY_URL"
echo "======================================================"

# 2. Instalar dependencias del sistema, FUSE (libfuse2t64) y utilidades de escritorio
echo ""
echo "--> [1/5] Instalando dependencias del sistema y FUSE (libfuse2t64, xdg-utils, wslu)..."
sudo apt-get update -y
sudo apt-get install -y \
    wget \
    curl \
    gpg \
    tar \
    libfuse2t64 \
    libsecret-1-0 \
    libnss3 \
    libasound2t64 \
    libatk-bridge2.0-0 \
    libgtk-3-0 \
    xdg-utils \
    wslu

# 3. Configurar xdg-open para delegar enlaces al navegador de Windows
echo ""
echo "--> [2/5] Vinculando xdg-open con el navegador de Windows..."
xdg-settings set default-web-browser wslview.desktop 2>/dev/null || true
sudo update-alternatives --install /usr/bin/x-www-browser x-www-browser /usr/bin/wslview 100 2>/dev/null || true
sudo update-alternatives --set x-www-browser /usr/bin/wslview 2>/dev/null || true

# 4. Descargar y ubicar el paquete oficial AppImage en ~/Applications/
echo ""
echo "--> [3/5] Descargando Antigravity.AppImage en $APP_FILE..."
mkdir -p "$APP_DIR"
TMP_APPIMAGE="/tmp/Antigravity.AppImage"
wget -q --show-progress "$ANTIGRAVITY_URL" -O "$TMP_APPIMAGE"

mv -f "$TMP_APPIMAGE" "$APP_FILE"
chmod +x "$APP_FILE"

# Limpieza opcional de instalaciones antiguas en /opt/antigravity
if [ -d "/opt/antigravity" ]; then
    echo "Limpiando instalación previa no-AppImage en /opt/antigravity..."
    sudo rm -rf "/opt/antigravity"
fi

# 5. Crear script envoltorio optimizado para WSLg
echo ""
echo "--> [4/5] Creando script de arranque en $WRAPPER_PATH..."
sudo rm -f "$WRAPPER_PATH"
sudo tee "$WRAPPER_PATH" > /dev/null << 'EOF'
#!/bin/bash
TARGET_APPIMAGE="${HOME}/Applications/Antigravity.AppImage"
if [ ! -f "$TARGET_APPIMAGE" ]; then
    # Fallback si se ejecuta desde otro contexto
    TARGET_APPIMAGE=$(find /home -maxdepth 3 -name "Antigravity.AppImage" 2>/dev/null | head -n 1)
fi
exec "$TARGET_APPIMAGE" --no-sandbox --disable-gpu "$@"
EOF
sudo chmod +x "$WRAPPER_PATH"

# 6. Crear el lanzador gráfico (.desktop) para Windows Search y WSLg
echo ""
echo "--> [5/5] Registrando acceso directo 'Antigravity WSL'..."
sudo tee "$DESKTOP_ENTRY_PATH" > /dev/null << 'EOF'
[Desktop Entry]
Name=Antigravity WSL
Comment=Google Antigravity Desktop App (WSL)
Exec=/usr/local/bin/antigravity --no-sandbox --disable-gpu %U
Type=Application
Terminal=false
Categories=Development;
StartupWMClass=Antigravity
EOF

# Sincronizar acceso directo con la raíz del Menú Inicio de Windows (vía interop)
if command -v powershell.exe >/dev/null 2>&1; then
    powershell.exe -NoProfile -Command "
        \$src = \"\$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Ubuntu\Antigravity WSL (Ubuntu).lnk\"
        \$dst = \"\$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Antigravity WSL.lnk\"
        if (Test-Path \$src) { Copy-Item -Path \$src -Destination \$dst -Force }
    " 2>/dev/null || true
fi

echo ""
echo "======================================================"
echo "  ¡Instalación completada con éxito!"
echo ""
echo "  * Para iniciar desde Ubuntu:"
echo "      antigravity &"
echo ""
echo "  * Para iniciar desde Windows:"
echo "      Abre Inicio y busca 'Antigravity WSL'"
echo ""
echo "  [AUTO-ACTUALIZACIONES]:"
echo "  Las actualizaciones automáticas nativas están 100% activadas."
echo "  Cuando haya una nueva versión, la app la descargará sola y"
echo "  mostrará el botón 'Restart to update' en la interfaz."
echo ""
echo "  [RECOMENDACIÓN]: Al abrir la aplicación, ve a:"
echo "  Settings -> App Settings -> Desactiva 'Run in background'"
echo "  para evitar que la app quede residente al cerrar la ventana."
echo "======================================================"
