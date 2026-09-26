# Antigravity Desktop en Ubuntu WSL 2 (AppImage)

Esta guía explica cómo aprovisionar y ejecutar **Google Antigravity Desktop** de forma nativa en **Ubuntu WSL 2** utilizando el formato oficial **`.AppImage`** con **auto-actualizaciones automáticas activas**.

---

## 1. ¿Por qué ejecutarlo en WSL y por qué en formato AppImage?

### Rendimiento y Entorno Nativo
Al desarrollar en WSL, mantener tanto el editor/agente como el código en el mismo entorno de Linux evita:
* **Latencia de I/O de disco:** Elimina el cuello de botella al evitar cruzar la frontera del sistema de archivos entre Windows y Linux (`\\wsl.localhost\...`).
* **Conflictos de permisos y terminales:** Permite al agente interactuar directamente con `bash`, compiladores, `docker`, entornos virtuales de Python y gestores de paquetes nativos de Ubuntu.

### Auto-actualizaciones Nativas de Electron
Electron (`electron-updater`) en Linux **solo permite actualizarse directamente desde la interfaz gráfica si la aplicación corre como un `.AppImage`**.
* Al instalarse en `~/Applications/Antigravity.AppImage`, la aplicación tiene permisos de usuario para actualizarse sin requerir `sudo`.
* Cuando Google publica una nueva versión (ej. de 2.12 a 2.14), la app la descarga en segundo plano y muestra el botón azul **"Restart to update"** para actualizarse automáticamente en un clic.

---

## 2. Requisitos Previos

* **Windows 11** o **Windows 10 (Build 19044+)** con WSL 2 y **WSLg** (soporte para aplicaciones gráficas GUI).
* Distribución **Ubuntu** en WSL 2 (probado y optimizado para Ubuntu 24.04 LTS).

Verifica que el soporte gráfico esté activo en tu terminal de Ubuntu:
```bash
echo $WAYLAND_DISPLAY
# Debe devolver: wayland-0
```

---

## 3. Instalación

El script `install_antigravity.sh` se encarga de instalar FUSE (`libfuse2t64`), dependencias del sistema, herramientas de enlace con Windows y configurar los accesos directos.

### Opción A: Modo interactivo
```bash
./install_antigravity.sh
```
El script solicitará el enlace de descarga:
1. Abre en tu navegador: [https://antigravity.google/download?os=linux](https://antigravity.google/download?os=linux)
2. Copia el enlace de descarga del archivo **`.AppImage`** (o `.tar.gz`).
3. Pégalo en la terminal y pulsa `Enter`. *(Si pegas el enlace `.tar.gz`, el script lo convertirá automáticamente al `.AppImage` oficial).*

### Opción B: Modo directo (Línea de comandos)
Pasa la URL oficial de Google como primer argumento:
```bash
./install_antigravity.sh "https://storage.googleapis.com/.../Antigravity.AppImage"
```

---

## 4. Problemas específicos de WSLg que resuelve el script

| Característica / Problema | Causa en WSLg / Ubuntu 24.04 | Solución aplicada por el script |
| :--- | :--- | :--- |
| **Soporte para AppImage** | Ubuntu 24.04 no incluye por defecto la librería FUSE clásica para montar AppImages. | Instala automáticamente `libfuse2t64`. |
| **Auto-actualizaciones** | Las instalaciones en `/opt` o `.tar.gz` bloquean el actualizador interno de Electron. | Ubica el AppImage en `~/Applications/Antigravity.AppImage` con la variable `APPIMAGE` activa. |
| **Error SUID / Sandbox** | AppArmor restringe en Ubuntu 24.04 los *unprivileged user namespaces* en binarios externos. | Crea el wrapper `/usr/local/bin/antigravity` con `--no-sandbox`. |
| **Fallo gráfico de GPU** | El driver virtual de WSLg falla ocasionalmente con `Failed to send GpuControl.CreateCommandBuffer`. | Inyecta `--disable-gpu` para forzar renderizado por software estable y sin parpadeos. |
| **Fallo en "Sign in" (Login)** | `xdg-open` no sabe cómo comunicarse con el navegador predeterminado de Windows. | Instala `xdg-utils` y `wslu`, configurando `wslview` para abrir el navegador de Windows. |
| **Conflicto con la app de Windows** | Ambas apps se llamaban igual y Windows Search priorizaba la versión nativa de Windows. | Registra la aplicación como **`Antigravity WSL`** en el Menú Inicio de Windows. |

---

## 5. Modo de Uso

### Desde Windows:
* Presiona la tecla <kbd>Inicio</kbd>, escribe **`Antigravity WSL`** y pulsa <kbd>Enter</kbd>.

### Desde la terminal de Ubuntu:
```bash
antigravity &
```

---

## 6. Recomendaciones Importantes

1. **Desactivar "Run in background":**
   * En Antigravity, ve a: **Settings** ➔ **App Settings**.
   * Desmarca la casilla **"Run in background"** (o *"Keep running in background"*).
   * *Motivo:* Como WSLg no tiene barra de bandeja del sistema (*system tray*) en Windows, si esta opción está activa, al pulsar la **X** de la ventana el proceso no se cierra realmente y puede bloquear inicios posteriores.
2. **Cerrar la aplicación limpiamente:**
   * Usa el atajo de teclado `Ctrl + Q` o el menú `File ➔ Exit`.
3. **Liberar procesos si se queda colgado:**
   * Si alguna vez necesitas forzar el cierre de procesos huérfanos:
     ```bash
     killall -9 antigravity language_server
     rm -f ~/.config/Antigravity/Singleton*
     ```
