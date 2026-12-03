import Foundation

enum AppLanguage: String, CaseIterable {
    case english = "en"
    case spanish = "es"
    case portuguese = "pt-BR"
    case traditionalChinese = "zh-Hant"

    var nativeName: String {
        switch self {
        case .english: return "English"
        case .spanish: return "Español"
        case .portuguese: return "Português"
        case .traditionalChinese: return "繁體中文"
        }
    }
}

enum LanguageStore {
    static let didChange = Notification.Name("PrintLocalLanguageDidChange")
    private static let key = "appLanguage"

    /// Process-only language for documentation shots. It does not change the saved choice.
    static var forced: AppLanguage?

    static var current: AppLanguage {
        get {
            if let forced { return forced }
            guard let raw = UserDefaults.standard.string(forKey: key),
                  let language = AppLanguage(rawValue: raw) else {
                return .english
            }
            return language
        }
        set {
            guard newValue != current else { return }
            UserDefaults.standard.set(newValue.rawValue, forKey: key)
            NotificationCenter.default.post(name: didChange, object: nil)
        }
    }
}

enum L10n {
    enum Text {
        case statusTooltip
        case newCapture
        case folderLine
        case openFolder
        case chooseFolder
        case language
        case howToUse
        case quit
        case copied
        case choose
        case chooseFolderMessage
        case welcomeTitle
        case welcomeBody
        case gotIt
        case captureFailedTitle
        case captureFailedBody
        case openSettings
        case close
        case couldNotSave
        case mosaicTip
        case blurTip
        case color
        case thickness
        case cancelTip
        case rectangleTip
        case circleTip
        case arrowTip
        case penTip
        case textTip
        case undoTip
        case downloadTip
        case copyTip
        case saved
        case textPlaceholder
        case dragHint
        case couldNotCreateFolder
        case couldNotWriteFile
        case couldNotMakePNG
        case noScreen
        case noDisplay
        case permissionDenied
        case hotkeyFailed
        case shotPageFailed
        case shotFailed
        case shotMenuMissing
        case sampleOrder
        case sampleCustomer
        case sampleDocument
        case sampleAmount
        case sampleStatus
        case sampleNote
        case sampleNoteShort
        case sampleTop
        case sampleBottom
        case selfTestCreateFailed
        case selfTestExportFailed
        case renderIconsUsage
    }

    static func string(_ text: Text) -> String {
        strings[LanguageStore.current]?[text] ?? strings[.english]?[text] ?? ""
    }

    static func string(_ text: Text, _ pairs: (String, String)...) -> String {
        var result = string(text)
        for (token, value) in pairs {
            result = result.replacingOccurrences(of: token, with: value)
        }
        return result
    }

    private static let strings: [AppLanguage: [Text: String]] = [
        .english: [
            .statusTooltip: "Print Local (⌘⇧6)",
            .newCapture: "New Screenshot",
            .folderLine: "Folder: {path}",
            .openFolder: "Open Screenshots Folder",
            .chooseFolder: "Choose Download Folder…",
            .language: "Language",
            .howToUse: "How to Use",
            .quit: "Quit",
            .copied: "Copied",
            .choose: "Choose",
            .chooseFolderMessage: "PNGs from the Download button will be saved in this folder.",
            .welcomeTitle: "Print Local is in the menu bar",
            .welcomeBody: """
            The P icon stays at the top of the screen.

            ⌘⇧6 captures the display under the pointer.
            Drag to choose an area, then mark it with a rectangle, circle, arrow, pen, or text.
            Press 6 for the redaction pen: mosaic, or blur if you click the button again.

            Download saves a PNG to {path}.
            OK copies the image.
            Esc cancels.
            """,
            .gotIt: "Got It",
            .captureFailedTitle: "Couldn’t take the screenshot",
            .captureFailedBody: """
            Allow Print Local in System Settings → Privacy & Security → Screen Recording. If it is already listed, turn it on. If it still fails, quit the app from the menu bar and open it again.

            {error}
            """,
            .openSettings: "Open Settings",
            .close: "Close",
            .couldNotSave: "Couldn’t save",
            .mosaicTip: "Mosaic (6) — click again for blur",
            .blurTip: "Blur (6) — click again for mosaic",
            .color: "Color",
            .thickness: "Thickness",
            .cancelTip: "Cancel (Esc)",
            .rectangleTip: "Rectangle (1)",
            .circleTip: "Circle (2)",
            .arrowTip: "Arrow (3)",
            .penTip: "Pen (4)",
            .textTip: "Text (5)",
            .undoTip: "Undo (⌘Z)",
            .downloadTip: "Download PNG",
            .copyTip: "Copy (Return)",
            .saved: "Saved",
            .textPlaceholder: "text",
            .dragHint: "Drag to select the area    ·    Esc cancels",
            .couldNotCreateFolder: "Couldn’t create the folder {path}.",
            .couldNotWriteFile: "Couldn’t write {name}.",
            .couldNotMakePNG: "Couldn’t create the PNG.",
            .noScreen: "No display found.",
            .noDisplay: "Couldn’t access the display.",
            .permissionDenied: "Screen Recording permission has not been granted yet.",
            .hotkeyFailed: "Couldn’t register ⌘⇧6",
            .shotPageFailed: "Couldn’t draw the page.",
            .shotFailed: "Couldn’t render {name}.",
            .shotMenuMissing: "Menu capture is missing.",
            .sampleOrder: "Order 1042",
            .sampleCustomer: "Customer: Marina Costa",
            .sampleDocument: "Document: 123-45-6789",
            .sampleAmount: "Amount: $240.00",
            .sampleStatus: "Status: paid",
            .sampleNote: "review this passage",
            .sampleNoteShort: "review",
            .sampleTop: "Top",
            .sampleBottom: "Bottom",
            .selfTestCreateFailed: "self-test: couldn’t create the image",
            .selfTestExportFailed: "self-test: couldn’t export",
            .renderIconsUsage: "usage: render-icons Resources"
        ],
        .spanish: [
            .statusTooltip: "Print Local (⌘⇧6)",
            .newCapture: "Nueva captura",
            .folderLine: "Carpeta: {path}",
            .openFolder: "Abrir carpeta de capturas",
            .chooseFolder: "Elegir carpeta de descarga…",
            .language: "Idioma",
            .howToUse: "Cómo usar",
            .quit: "Salir",
            .copied: "Copiado",
            .choose: "Elegir",
            .chooseFolderMessage: "Los PNG del botón Descargar se guardarán en esta carpeta.",
            .welcomeTitle: "Print Local está en la barra de menús",
            .welcomeBody: """
            El icono con la letra P está en la parte superior de la pantalla.

            ⌘⇧6 captura la pantalla donde está el puntero.
            Arrastra para elegir el área y márcala con un rectángulo, un círculo, una flecha, un lápiz o texto.
            La tecla 6 activa el lápiz para ocultar: mosaico, o desenfoque si vuelves a hacer clic en el botón.

            Descargar guarda un PNG en {path}.
            OK copia la imagen.
            Esc cancela.
            """,
            .gotIt: "Entendido",
            .captureFailedTitle: "No se pudo capturar la pantalla",
            .captureFailedBody: """
            Activa Print Local en Ajustes del Sistema → Privacidad y seguridad → Grabación de pantalla. Si ya está en la lista, marca la casilla. Si sigue fallando, sal de la app desde la barra de menús y ábrela de nuevo.

            {error}
            """,
            .openSettings: "Abrir Ajustes",
            .close: "Cerrar",
            .couldNotSave: "No se pudo guardar",
            .mosaicTip: "Mosaico (6) — haz clic de nuevo para desenfoque",
            .blurTip: "Desenfoque (6) — haz clic de nuevo para mosaico",
            .color: "Color",
            .thickness: "Grosor",
            .cancelTip: "Cancelar (Esc)",
            .rectangleTip: "Rectángulo (1)",
            .circleTip: "Círculo (2)",
            .arrowTip: "Flecha (3)",
            .penTip: "Lápiz (4)",
            .textTip: "Texto (5)",
            .undoTip: "Deshacer (⌘Z)",
            .downloadTip: "Descargar PNG",
            .copyTip: "Copiar (Retorno)",
            .saved: "Guardado",
            .textPlaceholder: "texto",
            .dragHint: "Arrastra para seleccionar el área    ·    Esc cancela",
            .couldNotCreateFolder: "No se pudo crear la carpeta {path}.",
            .couldNotWriteFile: "No se pudo guardar {name}.",
            .couldNotMakePNG: "No se pudo generar el PNG.",
            .noScreen: "No se encontró ninguna pantalla.",
            .noDisplay: "No se pudo acceder a la pantalla.",
            .permissionDenied: "Todavía no se ha concedido el permiso de grabación de pantalla.",
            .hotkeyFailed: "No se pudo registrar ⌘⇧6",
            .shotPageFailed: "No se pudo dibujar la página.",
            .shotFailed: "No se pudo generar {name}.",
            .shotMenuMissing: "No se encontró el menú.",
            .sampleOrder: "Pedido 1042",
            .sampleCustomer: "Cliente: Marina Costa",
            .sampleDocument: "Documento: 123.456.789",
            .sampleAmount: "Importe: 240,00 €",
            .sampleStatus: "Estado: pagado",
            .sampleNote: "revisar este fragmento",
            .sampleNoteShort: "revisar",
            .sampleTop: "Arriba",
            .sampleBottom: "Abajo",
            .selfTestCreateFailed: "self-test: no se pudo crear la imagen",
            .selfTestExportFailed: "self-test: no se pudo exportar",
            .renderIconsUsage: "uso: render-icons Resources"
        ],
        .portuguese: [
            .statusTooltip: "Print Local (⌘⇧6)",
            .newCapture: "Novo print",
            .folderLine: "Pasta: {path}",
            .openFolder: "Abrir pasta dos prints",
            .chooseFolder: "Escolher pasta de download…",
            .language: "Idioma",
            .howToUse: "Como usar",
            .quit: "Sair",
            .copied: "Copiado",
            .choose: "Escolher",
            .chooseFolderMessage: "Os PNGs do botão Baixar serão salvos nesta pasta.",
            .welcomeTitle: "Print Local está na barra de menus",
            .welcomeBody: """
            O ícone com a letra P fica no topo da tela.

            ⌘⇧6 tira o print da tela onde o mouse está.
            Arraste para escolher a área e marque com retângulo, círculo, seta, caneta ou texto.
            A tecla 6 liga a caneta de ofuscar: quadriculado, ou blur se clicar de novo no botão.

            Baixar salva um PNG em {path}.
            OK copia a imagem.
            Esc cancela.
            """,
            .gotIt: "Entendi",
            .captureFailedTitle: "Não foi possível tirar o print",
            .captureFailedBody: """
            Ative o Print Local em Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela. Se ele já estiver na lista, marque a caixa. Se ainda falhar, saia do app pela barra de menus e abra de novo.

            {error}
            """,
            .openSettings: "Abrir Ajustes",
            .close: "Fechar",
            .couldNotSave: "Não foi possível salvar",
            .mosaicTip: "Quadriculado (6) — clique de novo para blur",
            .blurTip: "Blur (6) — clique de novo para quadriculado",
            .color: "Cor",
            .thickness: "Espessura",
            .cancelTip: "Cancelar (Esc)",
            .rectangleTip: "Retângulo (1)",
            .circleTip: "Círculo (2)",
            .arrowTip: "Seta (3)",
            .penTip: "Caneta (4)",
            .textTip: "Texto (5)",
            .undoTip: "Desfazer (⌘Z)",
            .downloadTip: "Baixar PNG",
            .copyTip: "Copiar (Enter)",
            .saved: "Salvo",
            .textPlaceholder: "texto",
            .dragHint: "Arraste para selecionar a área    ·    Esc cancela",
            .couldNotCreateFolder: "Não foi possível criar a pasta {path}.",
            .couldNotWriteFile: "Não foi possível gravar {name}.",
            .couldNotMakePNG: "Não foi possível gerar o PNG.",
            .noScreen: "Nenhuma tela encontrada.",
            .noDisplay: "Não foi possível acessar o monitor.",
            .permissionDenied: "Permissão de Gravação de Tela ainda não foi concedida.",
            .hotkeyFailed: "não foi possível registrar ⌘⇧6",
            .shotPageFailed: "Falha ao desenhar a página.",
            .shotFailed: "Falha em {name}.",
            .shotMenuMissing: "Menu ausente.",
            .sampleOrder: "Pedido 1042",
            .sampleCustomer: "Cliente: Marina Costa",
            .sampleDocument: "Documento: 123.456.789-00",
            .sampleAmount: "Valor: R$ 240,00",
            .sampleStatus: "Status: pago",
            .sampleNote: "revisar este trecho",
            .sampleNoteShort: "revisar",
            .sampleTop: "Topo",
            .sampleBottom: "Base",
            .selfTestCreateFailed: "self-test: falha ao criar imagem",
            .selfTestExportFailed: "self-test: falha ao exportar",
            .renderIconsUsage: "uso: render-icons Resources"
        ],
        .traditionalChinese: [
            .statusTooltip: "Print Local (⌘⇧6)",
            .newCapture: "新截圖",
            .folderLine: "資料夾：{path}",
            .openFolder: "打開截圖資料夾",
            .chooseFolder: "選擇下載資料夾…",
            .language: "語言",
            .howToUse: "使用方式",
            .quit: "結束",
            .copied: "已複製",
            .choose: "選擇",
            .chooseFolderMessage: "「下載」按鈕產生的 PNG 會儲存在此資料夾。",
            .welcomeTitle: "Print Local 已在選單列",
            .welcomeBody: """
            字母 P 的圖示在螢幕上方。

            ⌘⇧6 會截取指標所在的螢幕。
            拖曳以選取區域，再用矩形、圓形、箭頭、畫筆或文字標記。
            按 6 可使用遮蓋筆：馬賽克；再按一次按鈕則改為模糊。

            下載會將 PNG 儲存到 {path}。
            OK 會複製影像。
            Esc 取消。
            """,
            .gotIt: "知道了",
            .captureFailedTitle: "無法截圖",
            .captureFailedBody: """
            請在「系統設定」→「隱私權與安全性」→「螢幕錄製」中允許 Print Local。若已在列表裡，請勾選。若仍然失敗，請從選單列結束 App 後再打開。

            {error}
            """,
            .openSettings: "打開設定",
            .close: "關閉",
            .couldNotSave: "無法儲存",
            .mosaicTip: "馬賽克 (6) — 再按一次改為模糊",
            .blurTip: "模糊 (6) — 再按一次改為馬賽克",
            .color: "顏色",
            .thickness: "粗細",
            .cancelTip: "取消 (Esc)",
            .rectangleTip: "矩形 (1)",
            .circleTip: "圓形 (2)",
            .arrowTip: "箭頭 (3)",
            .penTip: "畫筆 (4)",
            .textTip: "文字 (5)",
            .undoTip: "還原 (⌘Z)",
            .downloadTip: "下載 PNG",
            .copyTip: "複製 (Return)",
            .saved: "已儲存",
            .textPlaceholder: "文字",
            .dragHint: "拖曳以選取區域    ·    Esc 取消",
            .couldNotCreateFolder: "無法建立資料夾 {path}。",
            .couldNotWriteFile: "無法寫入 {name}。",
            .couldNotMakePNG: "無法產生 PNG。",
            .noScreen: "找不到螢幕。",
            .noDisplay: "無法存取顯示器。",
            .permissionDenied: "尚未允許螢幕錄製。",
            .hotkeyFailed: "無法註冊 ⌘⇧6",
            .shotPageFailed: "無法繪製頁面。",
            .shotFailed: "無法產生 {name}。",
            .shotMenuMissing: "找不到選單。",
            .sampleOrder: "訂單 1042",
            .sampleCustomer: "客戶：Marina Costa",
            .sampleDocument: "證件：123-45-6789",
            .sampleAmount: "金額：$240.00",
            .sampleStatus: "狀態：已付款",
            .sampleNote: "檢查這一段",
            .sampleNoteShort: "檢查",
            .sampleTop: "頂部",
            .sampleBottom: "底部",
            .selfTestCreateFailed: "self-test：無法建立影像",
            .selfTestExportFailed: "self-test：無法匯出",
            .renderIconsUsage: "用法：render-icons Resources"
        ]
    ]
}
