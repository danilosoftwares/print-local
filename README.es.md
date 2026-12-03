# Print Local

[English](README.md) · [Português](README.pt-BR.md) · [繁體中文](README.zh-Hant.md)

App para el Mac que vive en la barra de menús. Captura la pantalla donde está el puntero, permite marcar y ocultar lo que no debe verse, y luego guarda un PNG o copia la imagen. Es para uso local: no se publica en la App Store.

La interfaz abre en inglés. En el icono de la barra, **Idioma** cambia a English, Español, Português o 繁體中文. La elección se recuerda. Las imágenes de abajo muestran la interfaz en inglés. Con el idioma en español, los nombres del menú son los de esta página.

## Requisitos

- macOS 14 o posterior
- Command Line Tools de Apple, para compilar (`xcode-select --install`)

## Instalar

En la carpeta del proyecto:

```sh
./build.sh
open "Print Local.app"
```

`build.sh` genera `Print Local.app` en esa misma carpeta. Para abrirlo desde el Finder, haz doble clic en la app. Si quieres dejarla con los demás programas, copia el `.app` a `Aplicaciones`.

En la primera apertura, macOS pide permiso en **Ajustes del Sistema → Privacidad y seguridad → Grabación de pantalla**. Activa Print Local. Cada vez que `build.sh` recompila la app, puede hacer falta activar el permiso otra vez.

## Usar

La app no aparece en el Dock. El icono con la letra **P** está en la barra de menús. Haz clic y elige **Nueva captura**, o pulsa **⌘⇧6**. La captura es la pantalla en la que está el puntero.

![Icono en la barra de menús](docs/images/11-menu-bar-icon.png)

![Icono de la aplicación](docs/images/10-app-icon.png)

![Menú de Print Local](docs/images/12-menu.png)

El menú muestra la carpeta actual de los archivos, abre esa carpeta, permite cambiar el destino, cambia el idioma, vuelve a mostrar estas instrucciones en **Cómo usar** y cierra la app en **Salir**.

### Elegir el área

La pantalla se oscurece. Arrastra para marcar el rectángulo. La etiqueta negra muestra el tamaño en píxeles. **Esc** cancela sin guardar.

![Pantalla lista para la selección](docs/images/00-start.png)

![Selección con el tamaño en píxeles](docs/images/01-selection.png)

Suelta el ratón. El área queda clara, con controles para ajustar el rectángulo, y aparece la barra de herramientas.

### Marcar

La barra tiene los colores, el grosor, las herramientas, deshacer, descargar y **OK**. La herramienta activa tiene fondo amarillo.

![Barra con rectángulo, círculo, flecha, lápiz y texto](docs/images/02-toolbar.png)

| Herramienta | Atajo | Qué hace |
| --- | --- | --- |
| Rectángulo | 1 | Contorno rectangular |
| Círculo | 2 | Contorno ovalado |
| Flecha | 3 | Flecha desde el punto inicial hasta el final |
| Lápiz | 4 | Trazo libre |
| Texto | 5 | Un clic abre el campo. Retorno lo confirma |
| Mosaico | 6 | Cubre el texto con bloques. Haz clic otra vez en el botón para pasar a desenfoque |
| Deshacer | ⌘Z | Quita la última marca |
| Descargar | ⌘S | Guarda el PNG en la carpeta elegida |
| OK | Retorno | Copia la imagen y cierra |
| Cancelar | Esc | Cierra sin guardar |

El control deslizante define el grosor del trazo y el ancho del pincel para ocultar.

![Rectángulo](docs/images/03-rectangle.png)

![Círculo](docs/images/04-circle.png)

![Flecha](docs/images/05-arrow.png)

![Lápiz](docs/images/06-pen.png)

![Texto](docs/images/07-text.png)

### Ocultar texto

La tecla **6**, o el botón de la cuadrícula, activa el pincel de mosaico. Pinta encima de lo que debe desaparecer. El efecto queda dentro del PNG: no es una capa que se pueda quitar después.

Haz clic otra vez en el mismo botón para usar desenfoque. El icono pasa a ser una gota. Otro clic vuelve al mosaico.

![Un número de documento cubierto con mosaico](docs/images/08-mosaic.png)

![Un nombre cubierto con desenfoque](docs/images/09-blur.png)

Para ocultar un número, un nombre u otro texto, el mosaico es lo más seguro. El desenfoque solo emborrona ese tramo.

### Guardar

**Descargar** graba un PNG. La carpeta inicial es `~/Downloads/Prints`. El nombre es `Print-yyyy-MM-dd_HHmmss.png`. Si ya existe un archivo con ese nombre, la app añade `-2`, `-3` y así sucesivamente.

**OK** copia la imagen al portapapeles, en PNG y TIFF, y cierra la captura. La barra muestra “Copiado” un instante.

En el menú, **Elegir carpeta de descarga…** cambia el destino. La elección se recuerda.

## Cómo funciona

Print Local es una app nativa en Swift y AppKit, sin ventana en el Dock. El atajo **⌘⇧6** se registra en el sistema. La captura usa ScreenCaptureKit en la pantalla que está bajo el puntero, sin incluir el cursor.

Después de la foto, una ventana cubre esa pantalla. Se puede elegir el área y dibujar encima. **Descargar** y **OK** recortan solo la selección y graban las marcas, incluido el mosaico y el desenfoque, dentro del PNG.

## Download

Cada envío a la rama `main` compila una app universal, para Apple Silicon e Intel, y publica una release en GitHub. El nombre queda como `Print Local v1.0.3`, con el archivo `Print.Local_1.0.3_macos_universal.dmg`.

La compilación tiene firma local. Si macOS bloquea la primera apertura, haz Control-clic en la app y elige Abrir. Después permite Grabación de pantalla en Ajustes del Sistema → Privacidad y seguridad.
