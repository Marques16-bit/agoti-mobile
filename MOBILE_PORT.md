# Port mobile (Android) – guia rápido

Tudo é feito pelo celular, usando só o GitHub.

## Como compilar o APK
1. Aba **Actions** → **Android Build (APK)** → **Run workflow**.
2. Espere terminar. O APK aparece em **Releases** do repositório (download direto, mais rápido) e também em **Artifacts → AgotiMobile-APK**. Os logs ficam em **build-logs**.
3. Se der erro no build, baixe `build-logs` e mande o `build.log`. Se o jogo der erro no celular, ele mostra uma tela com o erro (tire um print) e salva `crash.txt`.

## Como atualizar o projeto com um zip
1. Envie o `.zip` para a raiz do repositório (**Add file → Upload files**).
2. **Actions → Extrair ZIP na raiz do repositorio → Run workflow**.
3. Os arquivos são extraídos por cima, o zip é apagado e o commit é feito sozinho.
   - O GitHub não deixa o token padrão alterar `.github/workflows/`. Esses arquivos do zip são
     pulados (aparece um aviso no log). Para atualizá-los junto, crie o segredo `PUSH_TOKEN`
     (Personal Access Token com permissão de *workflow*).

## O que existe no código (source/)
| Arquivo | Para que serve |
|---|---|
| `MobileSettings.hx` | Opções do menu **Mobile Settings** (salvas no `FlxG.save`) |
| `MobileOptions.hx` | As opções que aparecem no menu (usa a classe `Option` do Kade) |
| `MobileControls.hx` | Colunas de toque da PlayState (invisíveis; acendem ao tocar). Modo **Classic** e **Modern** |
| `MobileBeam.hx` | Visual da coluna: "feixe de luz" desenhado por código (sem assets) |
| `MobileHitbox.hx` | Botão desenhado por código (Voltar, Pausa) |
| `CompressedTextures.hx` | Carrega texturas **ASTC 6x6** na GPU (só no celular) |
| `MobileInput.hx` | Estado das hitboxes lido pelo `Controls.hx` |
| `MobileButton.hx`, `TouchUtil.hx` | Botão de toque e utilitários de toque (tap, arrastar, quique) |

### Controles
- As colunas ficam **invisíveis**; ao tocar, a coluna acende (feixe de luz, forte perto das setas).
- **Deslizar o dedo** pega as setas do lado (mesmo deslizando rápido): todas as colunas atravessadas contam.
- As zonas de toque são coladas (sem buracos) e **tocar em qualquer ponto da coluna funciona**.
  A posição do toque é convertida com o mesmo offset/escala que o Flixel usa para desenhar a tela
  (`TouchUtil.init()`), então a área de toque sempre coincide com o que aparece.
- **Classic**: 4 colunas iguais na tela, layout normal do Kade.
- **Modern**: setas do jogador **centralizadas** e mais espaçadas, rolagem para baixo, setas do oponente
  pequenas no canto superior esquerdo (as notas dele ficam fora da tela). Cada coluna de toque é centrada na sua seta.

### Mobile Settings (Options → Mobile Settings)
- **Controls Classic / Modern** – estilo dos controles.
- **Hitbox Opacity** – Low / Medium / High / Max (brilho da coluna ao tocar).
- **Modern Scroll Down / Up** – rolagem no layout Moderno (a opção de downscroll normal é devolvida ao sair da música).
- **Textures ASTC / PNG** – só faz efeito se o APK ainda tiver os PNGs (APK só-ASTC ignora a opção). Vale a partir da próxima tela.

O mod não tem dodge nem shaders, então não existem opções para isso.

## Texturas ASTC 6x6
No build (workflow **Android Build**, opção `astc`), cada PNG de uma pasta `images/` com pelo menos 64 px
vira um `.astc` e, por padrão (`astc_remove_png` ligado), **o PNG é removido do APK: o APK sai só com ASTC**
(imagens pequenas ou fora de `images/` continuam em PNG). O jogo carrega o `.astc` direto na GPU
(`CompressedTextures.hx`). Os dados são pré-multiplicados pelo alpha.
- Ganho: **memória de vídeo** (um atlas 4096×4096 cai de ~64 MB para ~7,5 MB) e carregamento mais rápido.
- Sem PNG não há plano B: se a GPU não suportar ASTC, aparece um aviso. Para ter plano B, rode o build com
  `astc_remove_png` **desligado** (o APK leva PNG + ASTC e a opção *Textures PNG* do menu passa a valer).
- Bloco fixo **6x6**. ETC2 fica para depois (o carregador será estendido para escolher o formato).
- Textura preta/errada? Rode o build com `astc` desligado.

## Build-only (nada disso é commitado)
- `.github/scripts/convert_shaders.py` converte `.frag`/`.vert` de PC para GLSL ES. Se não houver nenhum, não faz nada.
- PNGs são otimizados sem perda (opcional, `optimize_assets`) – só na cópia do runner.

## Testar controles de toque no PC
Compile com `-DMOBILE_CONTROLS` para ver as hitboxes usando o mouse.

