# Google Antigravity en WSL 2

Esta guia detalla las dos arquitecturas de ejecucion de **Google Antigravity** en entornos de desarrollo con **Windows y WSL 2 (Ubuntu)**, con especial enfasis en la configuracion de Node.js, NVM y servidores MCP (Model Context Protocol).

---

## 1. Arquitectura Recomendada: Windows Desktop con Conexion Remota a WSL 2

En esta modalidad, la interfaz grafica de Antigravity corre de forma nativa en Windows (`Antigravity IDE.exe`) y se conecta directamente a la distribucion Ubuntu en WSL 2 mediante una conexion remota cliente-servidor.

### 1.1 Funcionamiento Interno del Modo Remoto

Cuando abres un directorio o proyecto de WSL desde Antigravity en Windows:
- Windows invoca el daemon backend en WSL: `~/.antigravity-server/bin/<version>/language_server`.
- El daemon arranca directamente a traves de la capa de interconexion de WSL (`/init`), sin instanciar una shell de login ni cargar archivos de configuracion interactivos como `~/.zshrc`.
- El daemon hereda unicamente el `$PATH` base del sistema (`/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin`) y las rutas transferidas de Windows.
- Los servidores MCP (como StitchMCP, Cloud Run, Chrome DevTools) se ejecutan como subprocesos lanzados por este daemon.

### 1.2 Problema de Resolucion con NVM y MCPs

Por defecto, NVM instala Node.js dentro del directorio de usuario (`~/.nvm/versions/node/vX.Y.Z/bin`) y se carga unicamente en shells interactivas. Como consecuencia:
- El daemon de Antigravity no encuentra `node`, `npm` ni `npx` en su `$PATH`.
- Las llamadas internas para inicializar servidores MCP fallan con el error:
  `Error: exec: "npx": executable file not found in $PATH`.
- Los scripts no interactivos de Bash (`bash -c`) tampoco encuentran `node` debido a la guarda de salida interactiva de `~/.bashrc`.

### 1.3 Solucion Implementada en dot-files

En `install.sh` se crean tres wrappers ligeros en `/usr/local/bin/{node,npm,npx}` que cargan `~/.nvm/nvm.sh` y delegan la ejecucion a `$NVM_BIN`:

```bash
for cmd in node npm npx; do
  sudo tee "/usr/local/bin/$cmd" > /dev/null << 'EOF'
#!/usr/bin/env bash
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
exec "$NVM_BIN/$(basename "$0")" "$@"
EOF
  sudo chmod +x "/usr/local/bin/$cmd"
done
```

Ventajas de este enfoque:
- En terminales interactivas (Zsh), NVM antepone su propia ruta al principio de `$PATH`, por lo que `nvm use` sigue funcionando de forma nativa.
- En procesos sin shell interactiva (como `language_server` y los servidores MCP), `/usr/local/bin` resuelve automaticamente la version por defecto configurada en NVM.
- Si instalas o cambias la version de Node en NVM en el futuro, no necesitas actualizar enlaces simbolicos ni volver a ejecutar `sudo`.

### 1.4 Credenciales para Servidores MCP de Google Cloud

Si utilizas servidores MCP integrados que interactuan con Google Cloud (por ejemplo, `cloud-cli-execution`), estos requieren que las Application Default Credentials (ADC) esten configuradas en WSL:
```bash
gcloud auth application-default login
```

---

## 2. Arquitectura Alternativa: Antigravity Desktop Nativo en Ubuntu WSL 2 (AppImage)

Esta modalidad ejecuta la aplicacion Electron completa dentro de Linux utilizando **WSLg** para renderizado grafico.

### 2.1 Requisitos Previos

- Windows 11 o Windows 10 (Build 19044+) con WSL 2 y WSLg.
- Distribucion Ubuntu en WSL 2.
- Soporte grafico activo en terminal:
  ```bash
  echo $WAYLAND_DISPLAY
  # Debe devolver: wayland-0
  ```

### 2.2 Instalacion de la Version AppImage

El script `install_antigravity.sh` automatiza las dependencias, FUSE (`libfuse2t64`) y los accesos directos:

```bash
# Modo interactivo
./install_antigravity.sh

# O pasando la URL de descarga directa
./install_antigravity.sh "https://storage.googleapis.com/.../Antigravity.AppImage"
```

### 2.3 Aspectos Resueltos por `install_antigravity.sh`

| Caracteristica / Problema | Causa en WSLg / Ubuntu 24.04 | Solucion aplicada por el script |
| :--- | :--- | :--- |
| Soporte para AppImage | Ubuntu 24.04 no incluye por defecto la libreria FUSE clasica para montar AppImages. | Instala automaticamente `libfuse2t64`. |
| Auto-actualizaciones | Instalaciones en `/opt` o `.tar.gz` bloquean el actualizador interno de Electron. | Ubica el AppImage en `~/Applications/Antigravity.AppImage` con la variable `APPIMAGE` activa. |
| Error SUID / Sandbox | AppArmor restringe en Ubuntu 24.04 los unprivileged user namespaces en binarios externos. | Crea el wrapper `/usr/local/bin/antigravity` con `--no-sandbox`. |
| Fallo grafico de GPU | El driver virtual de WSLg falla ocasionalmente con fallos en `CreateCommandBuffer`. | Inyecta `--disable-gpu` para forzar renderizado por software estable. |
| Fallo en Sign in (Login) | `xdg-open` no delega al navegador de Windows. | Instala `xdg-utils` y `wslu`, configurando `wslview`. |
| Conflicto de nombres | Ambas apps se llamaban igual en el menu de Windows. | Registra la aplicacion como `Antigravity WSL` en Windows. |

### 2.4 Modo de Uso en WSLg

- Desde Windows: Inicio -> Escribir `Antigravity WSL` -> Enter.
- Desde Ubuntu: `antigravity &`

### 2.5 Recomendaciones para WSLg

1. Desactivar "Run in background":
   - En Antigravity: `Settings -> App Settings`.
   - Desmarcar `Run in background` (evita procesos huerfanos al cerrar la ventana).
2. Cerrar con atajo de teclado: `Ctrl + Q` o `File -> Exit`.
3. Forzar detencion de procesos si queda bloqueado:
   ```bash
   killall -9 antigravity language_server
   rm -f ~/.config/Antigravity/Singleton*
   ```
