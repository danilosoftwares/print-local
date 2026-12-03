# Print Local

[Português](README.pt-BR.md) · [Español](README.es.md) · [繁體中文](README.zh-Hant.md)

A Mac menu-bar app. It captures the screen under the pointer, lets you mark it up and hide text, then saves a PNG or copies the image. It stays on your machine and is not published to the App Store.

The interface opens in English. From the menu bar icon, **Language** switches to English, Español, Português, or 繁體中文. The choice is remembered. The pictures below use a sample document.

## Requirements

- macOS 14 or later
- Apple Command Line Tools, to build (`xcode-select --install`)

## Install

From the project folder:

```sh
./build.sh
open "Print Local.app"
```

`build.sh` writes `Print Local.app` in that same folder. Double-click it in Finder to launch it. To keep it with your other apps, copy the `.app` into `Applications`.

The first launch asks for permission in **System Settings → Privacy & Security → Screen Recording**. Enable Print Local. After each `build.sh` rebuild, macOS may ask you to enable it again.

## Use

The app does not show in the Dock. The icon with the letter **P** sits in the menu bar. Click it and choose **New Screenshot**, or press **⌘⇧6**. The capture is the screen that currently contains the pointer.

![Menu-bar icon](docs/images/11-menu-bar-icon.png)

![Application icon](docs/images/10-app-icon.png)

![Print Local menu](docs/images/12-menu.png)

The menu shows the current save folder, opens that folder, changes the destination, switches the language, shows these instructions again with **How to Use**, and quits with **Quit**.

### Choose the area

The screen dims. Drag a rectangle. The black chip shows the size in pixels. **Esc** cancels without saving.

![Screen waiting for a selection](docs/images/00-start.png)

![Selection with the pixel size](docs/images/01-selection.png)

Release the mouse. The area stays bright, with handles to resize it, and the toolbar appears.

### Annotate

The toolbar has colors, stroke width, the tools, undo, download, and **OK**. The active tool has a yellow background.

![Toolbar with rectangle, ellipse, arrow, pen, and text](docs/images/02-toolbar.png)

| Tool | Shortcut | What it does |
| --- | --- | --- |
| Rectangle | 1 | Rectangular outline |
| Ellipse | 2 | Oval outline |
| Arrow | 3 | Arrow from the start point to the end point |
| Pen | 4 | Freehand stroke |
| Text | 5 | One click opens the field. Return confirms it |
| Pixelate | 6 | Covers text with blocks. Click the same button again to switch to blur |
| Undo | ⌘Z | Removes the last mark |
| Download | ⌘S | Saves the PNG to the chosen folder |
| OK | Return | Copies the image and closes |
| Cancel | Esc | Closes without saving |

The slider sets the stroke width of the marks and the width of the redaction brush.

![Rectangle](docs/images/03-rectangle.png)

![Ellipse](docs/images/04-circle.png)

![Arrow](docs/images/05-arrow.png)

![Pen](docs/images/06-pen.png)

![Text](docs/images/07-text.png)

### Hide text

Press **6**, or click the grid button, to use the pixelate brush. Paint over whatever should disappear. The effect is baked into the PNG. It is not a layer you can peel off later.

Click that button again to switch to blur. The icon becomes a drop. Another click returns to pixelate.

![A document number covered with pixelation](docs/images/08-mosaic.png)

![A name covered with blur](docs/images/09-blur.png)

Pixelate is the safer choice for a number, a name, or any other text. Blur only smears that spot.

### Save

**Download** writes a PNG. The default folder is `~/Downloads/Prints`. The file name is `Print-yyyy-MM-dd_HHmmss.png`. If that name already exists, the app appends `-2`, `-3`, and so on.

**OK** copies the image to the clipboard as PNG and TIFF, then closes the capture. The menu bar briefly says “Copied”.

**Choose Download Folder…** in the menu changes the destination. The choice is remembered.

## How it works

Print Local is a native Swift and AppKit app with no Dock window. The **⌘⇧6** shortcut is registered with the system. Capture uses ScreenCaptureKit on the display under the pointer, and the cursor is left out of the image.

After the shot, a window covers that screen so you can crop and draw. Download and **OK** export only the selection and flatten the marks, including pixelate and blur, into the PNG.

## Download

A push to the `main` branch builds a universal Mac app, for Apple Silicon and Intel, and publishes a GitHub Release. The release is named like `Print Local v1.0.3` and includes `Print.Local_1.0.3_macos_universal.dmg`.

The build is ad-hoc signed. If macOS blocks the first launch, Control-click the app and choose Open. Then allow Screen Recording in System Settings → Privacy & Security.
