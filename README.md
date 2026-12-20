# Yuna — The Nekomimi

Mod de personagem para *Don't Starve Together*. Yuna pode correr de quatro, atacar com as garras, projetar o espírito e tomar o controle de animais. O capuz protege da chuva.

![Yuna de frente, de perfil e de costas, com e sem capuz](tools/yuna_corpo.png)

## Instalação da versão 1.5.9

1. Abra o [ZIP instalável da Yuna](versoes/yuna_nekomimi-1.5.9.zip) e clique em **Download raw file**.
2. Extraia a pasta `yuna_nekomimi` em `Don't Starve Together/mods/`. Confira se o arquivo `mods/yuna_nekomimi/modinfo.lua` está diretamente nessa pasta.
3. Ative **Yuna - The Nekomimi** nos mods do servidor antes de iniciar o mundo.

O ZIP da versão contém os 41 arquivos usados pelo jogo. O botão **Code → Download ZIP** do GitHub baixa o projeto completo, incluindo as ferramentas de desenvolvimento.

## Arquivos do projeto

- [Código e recursos do mod](yuna_nekomimi/) · [Histórico e controles](CHANGELOG_YUNA.md)
- [Yuna no Spriter](yuna_nekomimi/exported/yuna/yuna.scml) · [Fantasma no Spriter](yuna_nekomimi/exported/ghost_yuna_build/ghost_yuna_build.scml)
- [Folha de peças](tools/yuna_pecas.png) · [PNG transparente](tools/yuna_pecas_transparente.png) · [Mapa de recortes](tools/yuna_pecas.json)
- [Corrida selvagem](tools/yuna_feral.gif) · [Golpe de garra](tools/yuna_claws.gif) · [Animação do capuz](tools/yuna_hood.gif)

## Desenvolvimento

Os [scripts em Python](tools/) usam Pillow e NumPy. Para atualizar as folhas a partir dos projetos do Spriter, execute `python tools/yuna_sheet.py` na raiz deste repositório.

A geração completa usa também o modelo local `dummy_template` em uma pasta irmã deste repositório. As rotinas de compilação e prévia procuram o jogo e as ferramentas da Klei na instalação local da Steam. Esses recursos externos ficam fora deste repositório. O ZIP instalável já contém os recursos compilados.

Veja o [guia de desenvolvimento](GUIA_MODDING_DST_YUNA.md).
