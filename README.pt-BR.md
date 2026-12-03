# Print Local

[English](README.md) · [Español](README.es.md) · [繁體中文](README.zh-Hant.md)

App para o Mac que fica na barra de menus. Ele tira o print da tela onde o mouse está, deixa marcar e ofuscar o que não deve aparecer, e então salva um PNG ou copia a imagem. É para uso local: não vai para a App Store.

A interface abre em inglês. No ícone da barra, **Idioma** troca para English, Español, Português ou 繁體中文. A escolha fica gravada. As imagens abaixo mostram a interface em inglês. Com o idioma em português, os nomes do menu são os desta página.

## Requisitos

- macOS 14 ou mais novo
- Command Line Tools da Apple, para compilar (`xcode-select --install`)

## Instalar

Na pasta do projeto:

```sh
./build.sh
open "Print Local.app"
```

O `build.sh` gera o `Print Local.app` nessa mesma pasta. Para abrir pelo Finder, dê dois cliques nesse app. Se quiser deixá-lo com os outros programas, copie o `.app` para `Aplicativos`.

Na primeira abertura, o macOS pede permissão em **Ajustes do Sistema → Privacidade e Segurança → Gravação de Tela**. Marque o Print Local. Cada vez que o `build.sh` recompila o app, essa permissão pode precisar ser marcada de novo.

## Usar

O app não aparece no Dock. O ícone com a letra **P** fica na barra de menus. Clique nele e escolha **Novo print**, ou aperte **⌘⇧6**. O print é da tela em que o mouse está.

![Ícone na barra de menus](docs/images/11-menu-bar-icon.png)

![Ícone do aplicativo](docs/images/10-app-icon.png)

![Menu do Print Local](docs/images/12-menu.png)

O menu mostra a pasta atual dos arquivos, abre essa pasta, deixa trocar o destino, muda o idioma, reabre estas instruções em **Como usar** e encerra o app em **Sair**.

### Escolher a área

A tela escurece. Arraste para marcar o retângulo. O chip preto mostra o tamanho em pixels. **Esc** cancela sem salvar.

![Tela pronta para a seleção](docs/images/00-start.png)

![Seleção com o tamanho em pixels](docs/images/01-selection.png)

Solte o mouse. A área fica clara, com alças para ajustar o retângulo, e a barra de ferramentas aparece.

### Marcar

A barra tem as cores, a espessura, as ferramentas, desfazer, baixar e **OK**. A ferramenta ativa fica com fundo amarelo.

![Barra com retângulo, círculo, seta, caneta e texto](docs/images/02-toolbar.png)

| Ferramenta | Atalho | O que faz |
| --- | --- | --- |
| Retângulo | 1 | Contorno retangular |
| Círculo | 2 | Contorno oval |
| Seta | 3 | Seta do ponto inicial ao ponto final |
| Caneta | 4 | Traço livre |
| Texto | 5 | Um clique abre o campo. Enter confirma |
| Quadriculado | 6 | Cobre o texto com blocos. Clique de novo no botão para trocar para blur |
| Desfazer | ⌘Z | Remove a última marca |
| Baixar | ⌘S | Salva o PNG na pasta escolhida |
| OK | Enter | Copia a imagem e fecha |
| Cancelar | Esc | Fecha sem salvar |

A espessura do controle deslizante vale para o traço das marcas e para a largura da caneta de ofuscar.

![Retângulo](docs/images/03-rectangle.png)

![Círculo](docs/images/04-circle.png)

![Seta](docs/images/05-arrow.png)

![Caneta](docs/images/06-pen.png)

![Texto](docs/images/07-text.png)

### Ofuscar texto

A tecla **6**, ou o botão da grade, liga a caneta de quadriculado. Pinte em cima do que deve sumir. O efeito entra no PNG: não é uma camada por cima que dê para remover.

Clique outra vez no mesmo botão para usar blur. O ícone vira uma gota. Outro clique volta ao quadriculado.

![Documento coberto com quadriculado](docs/images/08-mosaic.png)

![Nome coberto com blur](docs/images/09-blur.png)

Para esconder número, nome ou outro texto, o quadriculado é o mais seguro. O blur só mancha o trecho.

### Guardar

**Baixar** grava um PNG. A pasta inicial é `~/Downloads/Prints`. O nome é `Print-yyyy-MM-dd_HHmmss.png`. Se já existir um arquivo com esse nome, o app acrescenta `-2`, `-3` e assim por diante.

**OK** copia a imagem para a área de transferência, em PNG e TIFF, e fecha a captura. A barra mostra “Copiado” por um instante.

No menu, **Escolher pasta de download…** troca o destino. A escolha fica gravada.

## Como funciona

O Print Local é um app nativo em Swift e AppKit, sem janela no Dock. O atalho **⌘⇧6** é registrado no sistema. A captura usa o ScreenCaptureKit na tela que está debaixo do ponteiro, sem incluir o cursor.

Depois da foto, uma janela cobre essa tela. Dá para escolher a área e desenhar por cima. **Baixar** e **OK** recortam só a seleção e gravam as marcas, inclusive o quadriculado e o blur, dentro do PNG.

## Download

Cada envio para a branch `main` compila um app universal, para Apple Silicon e Intel, e publica uma release no GitHub. O nome fica no formato `Print Local v1.0.3`, com o arquivo `Print.Local_1.0.3_macos_universal.dmg`.

O build tem assinatura local. Se o macOS bloquear a primeira abertura, clique no app com a tecla Control e escolha Abrir. Depois permita Gravação de Tela em Ajustes do Sistema → Privacidade e Segurança.
