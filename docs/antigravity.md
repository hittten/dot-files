# Antigravity Desktop en Ubuntu WSL 2

Esta guía explica cómo aprovisionar y ejecutar **Google Antigravity Desktop** (la aplicación gráfica independiente, no la CLI) de forma nativa dentro de **Ubuntu en WSL 2** utilizando **WSLg**.

---

## 1. ¿Por qué ejecutarlo nativamente en WSL?

Al trabajar en desarrollo dentro de WSL, mantener tanto el editor/agente como el código en el mismo entorno de Linux evita:
* **Latencia de I/O de disco:** Evita cruzar la frontera del sistema de archivos entre Windows y Linux (`\\wsl.localhost\...`).
* **Conflictos de permisos y terminales:** Permite al agente interactuar directamente con `bash`, compiladores, `docker`, entornos virtuales de Python y gestores de paquetes nativos de Ubuntu.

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

El script `install_antigravity.sh` automatiza toda la configuración del sistema, dependencias, enlace con el navegador de Windows y accesos directos.

### Opción A: Modo interactivo
Simplemente ejecuta el script sin parámetros:
```bash
./install_antigravity.sh
```
El script te pedirá que vayas a la web oficial:
1. Abre en tu navegador: [https://antigravity.google/download?os=linux](https://antigravity.google/download?os=linux)
2. Haz clic derecho sobre el botón de descarga del archivo **`.tar.gz`** (Linux x64).
3. Selecciona **Copiar enlace**.
4. Pégalo en la terminal cuando te lo solicite y pulsa `Enter`.

### Opción B: Modo directo (Línea de comandos)
Pasa la URL del archivo `.tar.gz` como primer argumento:
```bash
./install_antigravity.sh "https://storage.googleapis.com/.../Antigravity.tar.gz"
```

---

## 4. Problemas específicos de WSLg que resuelve el script

El script incluye configuraciones específicas descubiertas para garantizar estabilidad:

| Problema | Causa en WSLg / Ubuntu 24.04 | Solución aplicada por el script |
| :--- | :--- | :--- |
| **Error SUID / Sandbox** | En Ubuntu 24.04+, AppArmor restringe por defecto los *unprivileged user namespaces* en binarios de Electron sin empaquetar. | Crea un wrapper en `/usr/local/bin/antigravity` que inyecta automáticamente `--no-sandbox`. |
| **Ventana negra / no se dibuja** | El driver de GPU virtual de WSLg falla esporádicamente (`Failed to send GpuControl.CreateCommandBuffer`). | Inyecta la bandera `--disable-gpu` para forzar renderizado por software fluido y sin parpadeos. |
| **Fallo en "Sign in" (Login)** | `xdg-open` no existe o no sabe comunicarse con el navegador de Windows. | Instala `xdg-utils` y `wslu`, configurando `wslview` como navegador predeterminado para abrir el login en Windows. |
| **Conflicto con la app de Windows** | Ambos se llamaban "Antigravity", por lo que el buscador de Windows siempre abría la versión instalada en Windows. | Registra la aplicación como **`Antigravity WSL`** en `/usr/share/applications/` y sincroniza el acceso directo en el Menú Inicio de Windows. |

---

## 5. Modo de Uso

Una vez instalado, tienes dos formas independientes de abrir la aplicación:

### Desde Windows:
* Presiona la tecla <kbd>Inicio</kbd>, escribe **`Antigravity WSL`** y pulsa <kbd>Enter</kbd>.
* *Nota:* Para abrir la versión de Windows, busca simplemente `Antigravity`.

### Desde la terminal de Ubuntu:
```bash
antigravity &
```
*(El `&` al final envía el proceso a segundo plano para que la terminal quede libre).*

---

## 6. Recomendaciones Post-Instalación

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
