# Cheese Clicker - Guía de Arte y Audio (Para @aliemgamedev-dot)

Este archivo indica qué texturas y efectos de sonido necesitamos integrar en el proyecto, y cómo nos dividimos el trabajo.

## División de Audio y Arte
* **Arte y Texturas (@aliemgamedev-dot):** Todos los sprites, fondos e iconos del juego.
* **Efectos de sonido / SFX (@aliemgamedev-dot):** Buscar efectos cortos en **itch.io** (por ejemplo, paquetes gratuitos CC0 de clics, cortes o monedas).
* **Música de fondo (@nose670972mm-oss):** Yo me encargo de componer y producir la música original en **LMMS**.

## Dónde subir tus archivos
* Guarda todas las imágenes y sprites dentro de la carpeta **`texturas/`**.
* Crea una carpeta llamada **`sonidos/`** en la raíz del proyecto y guarda ahí los SFX que descargues de itch.io.

## Lista de cosas por cambiar y añadir

### 1. Rueda de queso principal (Prioridad alta)
* **Qué reemplazar:** Actualmente estamos usando `icon.svg` como marcador temporal.
* **Qué necesitamos:** Un PNG cuadrado (ideal `256x256` o `512x512` con fondo transparente) de una rueda de queso.
* **Nombre sugerido:** `texturas/queso_principal.png`

### 2. Fondo del juego
* **Qué reemplazar:** Ahora mismo es un color crema sólido (`ColorRect`).
* **Qué necesitamos:** Un fondo de mesa de madera, cocina o tabla de quesos (`1280x720` o `1920x1080`).
* **Nombre sugerido:** `texturas/fondo_mesa.png`

### 3. Efectos de sonido desde itch.io (SFX)
* Un sonido corto y satisfactorio al hacer clic/cortar el queso (`sonidos/clic_queso.wav` o `.ogg`).
* Un sonido de moneda o caja registradora al comprar en la tienda (`sonidos/compra.wav` o `.ogg`).

### 4. Iconos para la tienda (Segunda fase)
* Icono para **Cuchillo** (mejora de clic).
* Icono para **Rallador manual** (Generador 1).
* Icono para **Ratón becario** (Generador 2).
* Icono para **Vaca feliz** (Generador 3).

## Flujo de trabajo en Git
1. Antes de empezar, ejecuta `git pull` para bajar los últimos cambios de código.
2. Añade tus archivos en `texturas/` o `sonidos/`.
3. Sube tus cambios con `git add .`, `git commit -m "Agregados assets y sfx"` y `git push`.
4. Avisa por Discord para conectarlos en las escenas de Godot.
