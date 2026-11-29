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
| `MobileControls.hx` | Hitboxes da PlayState: modo **Classic** (colunas visíveis) e **Modern** (toque direto nas colunas das setas) |
| `MobileHitbox.hx` | Hitbox/botão desenhado 100% por código (sem assets) |
| `MobileInput.hx` | Estado das hitboxes lido pelo `Controls.hx` |
| `MobileButton.hx`, `TouchUtil.hx` | Botão de toque e utilitários de toque (tap, arrastar, quique) |

### Mobile Settings (Options → Mobile Settings)
- **Controls Classic / Modern** – estilo dos controles.
- **Hitbox Opacity** – Low / Medium / High / Max (vale para o modo Classic).

O mod não tem dodge nem shaders, então não existem opções para isso.

## Build-only (nada disso é commitado)
- `.github/scripts/convert_shaders.py` converte `.frag`/`.vert` de PC para GLSL ES. Se não houver nenhum, não faz nada.
- PNGs são otimizados sem perda (opcional, `optimize_assets`) – só na cópia do runner.

## Testar controles de toque no PC
Compile com `-DMOBILE_CONTROLS` para ver as hitboxes usando o mouse.

## Limitação conhecida: ASTC / ETC2
Texturas ASTC/ETC2 de verdade exigem um carregador próprio no jogo (o Flixel/OpenFL carrega PNG
como bitmap normal). Isso **ainda não está implementado**; hoje o build só otimiza os PNGs.
