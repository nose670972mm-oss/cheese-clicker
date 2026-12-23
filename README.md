# Cheese Clicker - Guía de Arte y Recursos (Para @aliemgamedev-dot)

Este archivo indica qué texturas, sonidos y ajustes visuales necesitamos integrar en el proyecto.

## Dónde subir tus archivos
* Guarda todas las imágenes y sprites dentro de la carpeta **`texturas/`**.
* (Opcional) Si haces sonidos o música, crea una carpeta **`sonidos/`** en la raíz y súbelos ahí.

## Lista de cosas por cambiar y añadir

### 1. Rueda de queso principal (Prioridad alta)
* **Qué reemplazar:** Actualmente estamos usando `icon.svg` como marcador temporal.
* **Qué necesitamos:** Un PNG cuadrado (ideal `256x256` o `512x512` con fondo transparente) de una rueda de queso.
* **Nombre sugerido:** `texturas/queso_principal.png`

### 2. Fondo del juego
* **Qué reemplazar:** Ahora mismo es un color crema sólido (`ColorRect`).
* **Qué necesitamos:** Un fondo de mesa de madera, cocina o tabla de quesos (`1280x720` o `1920x1080`).
* **Nombre sugerido:** `texturas/fondo_mesa.png`

### 3. Iconos para la tienda (Opcional / Segunda fase)
* Icono para **Cuchillo** (mejora de clic).
* Icono para **Rallador manual** (Generador 1).
* Icono para **Ratón becario** (Generador 2).
* Icono para **Vaca feliz** (Generador 3).

### 4. Efectos de sonido (Opcional)
* Un sonido corto al hacer clic/cortar el queso (`clic_queso.wav` o `.ogg`).
* Un sonido de caja registradora o moneda al comprar en la tienda (`compra.wav` o `.ogg`).

## Flujo de trabajo en Git
1. Antes de empezar, ejecuta `git pull` para bajar los últimos cambios de código.
2. Añade tus archivos en `texturas/`.
3. Sube tus cambios con `git add .`, `git commit -m "Agregada textura de queso"` y `git push`.
4. Avisa por Discord para conectarlo en las escenas de Godot.
