# Print Local

[English](README.md) · [Português](README.pt-BR.md) · [Español](README.es.md)

這是一個放在選單列的 Mac App。它會截取指標所在的螢幕，讓你標記並遮蓋不該出現的內容，然後儲存 PNG 或複製影像。它只在這台電腦上使用，不會上架 App Store。

介面預設為英文。在選單列圖示中，**語言**可切換為 English、Español、Português 或 繁體中文。選擇會被記住。下面的圖片是英文介面。切換到繁體中文後，選單名稱與此頁相同。

## 需求

- macOS 14 或更新版本
- Apple Command Line Tools，用來編譯（`xcode-select --install`）

## 安裝

在專案資料夾中：

```sh
./build.sh
open "Print Local.app"
```

`build.sh` 會在同一個資料夾產生 `Print Local.app`。在 Finder 中連按兩下即可打開。若要和其他程式放在一起，把這個 `.app` 複製到「應用程式」。

第一次打開時，macOS 會在**系統設定 → 隱私權與安全性 → 螢幕錄製**要求權限。請允許 Print Local。每次用 `build.sh` 重新編譯後，可能需要再允許一次。

## 使用

App 不會出現在 Dock。帶有字母 **P** 的圖示在選單列。點它並選擇**新截圖**，或按 **⌘⇧6**。截取的是指標目前所在的螢幕。

![選單列圖示](docs/images/11-menu-bar-icon.png)

![應用程式圖示](docs/images/10-app-icon.png)

![Print Local 選單](docs/images/12-menu.png)

選單會顯示目前的儲存資料夾、打開該資料夾、更換目的地、切換語言，並用**使用方式**再次顯示這些說明，用**結束**關閉 App。

### 選取區域

螢幕會變暗。拖曳以畫出矩形。黑色標籤顯示像素大小。**Esc** 會取消且不儲存。

![等待選取的畫面](docs/images/00-start.png)

![顯示像素大小的選取範圍](docs/images/01-selection.png)

放開滑鼠。區域會變亮，並出現調整矩形的控制點和工具列。

### 標記

工具列有顏色、粗細、工具、還原、下載和 **OK**。使用中的工具以黃色底顯示。

![含矩形、圓形、箭頭、畫筆和文字的工具列](docs/images/02-toolbar.png)

| 工具 | 快捷鍵 | 作用 |
| --- | --- | --- |
| 矩形 | 1 | 矩形外框 |
| 圓形 | 2 | 橢圓外框 |
| 箭頭 | 3 | 從起點到終點的箭頭 |
| 畫筆 | 4 | 自由筆畫 |
| 文字 | 5 | 按一下打開輸入框。Return 確認 |
| 馬賽克 | 6 | 用方塊蓋住文字。再按一次按鈕改為模糊 |
| 還原 | ⌘Z | 移除最後一個標記 |
| 下載 | ⌘S | 把 PNG 存到所選資料夾 |
| OK | Return | 複製影像並關閉 |
| 取消 | Esc | 關閉且不儲存 |

滑桿同時決定標記的筆畫粗細和遮蓋筆的寬度。

![矩形](docs/images/03-rectangle.png)

![圓形](docs/images/04-circle.png)

![箭頭](docs/images/05-arrow.png)

![畫筆](docs/images/06-pen.png)

![文字](docs/images/07-text.png)

### 遮蓋文字

按 **6**，或按格子按鈕，即可使用馬賽克筆。在要消失的內容上塗抹。效果會寫進 PNG，不是事後可以撕掉的圖層。

再按一次同一個按鈕會改用模糊。圖示變成水滴。再按一次回到馬賽克。

![用馬賽克蓋住的證件號碼](docs/images/08-mosaic.png)

![用模糊蓋住的姓名](docs/images/09-blur.png)

若要藏起號碼、姓名或其他文字，馬賽克比較安全。模糊只會把那一段塗糊。

### 儲存

**下載**會寫入一個 PNG。預設資料夾是 `~/Downloads/Prints`。檔名是 `Print-yyyy-MM-dd_HHmmss.png`。若已有同名檔案，App 會加上 `-2`、`-3`，依此類推。

**OK** 會把影像以 PNG 和 TIFF 複製到剪貼簿，然後關閉截圖。選單列會短暫顯示「已複製」。

選單中的**選擇下載資料夾…**會更換目的地。這個選擇會被記住。

## 運作方式

Print Local 是用 Swift 和 AppKit 寫成的原生 App，Dock 裡沒有視窗。**⌘⇧6** 快捷鍵向系統註冊。擷取使用 ScreenCaptureKit，針對指標所在的顯示器，而且不會把游標拍進去。

拍照之後，一個視窗會蓋住該螢幕。可以選取區域並在上面繪製。**下載**和 **OK** 只匯出選取範圍，並把標記（包括馬賽克和模糊）併進 PNG。

## 下載

每次推送到 `main` 分支都會編譯一個通用 Mac App，同時支援 Apple Silicon 和 Intel，並在 GitHub 發布一個 Release。名稱格式為 `Print Local v1.0.3`，檔案是 `Print.Local_1.0.3_macos_universal.dmg`。

這個組建使用本機簽名。如果 macOS 在第一次打開時攔截，請按住 Control 點擊 App 並選擇「打開」。然後到「系統設定 → 隱私權與安全性」允許「螢幕錄製」。
