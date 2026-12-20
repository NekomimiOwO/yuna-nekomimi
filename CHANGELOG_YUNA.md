# Changelog — Yuna - The Nekomimi (Don't Starve Together)

> **Resumo:** Registro completo de todas as correções, melhorias, mecânicas novas, controles e ajustes visuais implementados no mod **Yuna - The Nekomimi** (`yuna_nekomimi`).
>
> **Pasta do mod no workspace:** `E:\Gemini\DST Mods\Yuna\yuna_nekomimi`  
> **Pasta instalada (Steam):** `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\yuna_nekomimi`  
> **Pacote atual** — [Yuna 1.5.9](versoes/yuna_nekomimi-1.5.9.zip)  
> **Estado atual:** `41/41` arquivos de runtime sincronizados (SHA-256 idênticos), `15/15` arquivos `.lua` validados sem erros de balanceamento léxico/blocos, `tools/verify_mod.py` OK.

---

## 1.5.9 — Laço, moletom e pés

- O [laço do cabelo](tools/yuna_corpo.png) fica escondido sob o capuz nas três direções e volta a aparecer ao abaixá-lo.
- A barra do moletom subiu 9 pixels. O bolso e o remendo acompanham a barra, enquanto a gola permanece no lugar.
- Os pés ficaram menores, com menos traços. Quatro poses da [corrida selvagem](tools/yuna_feral.gif) têm desenhos próprios para compensar a rotação e o alongamento dos pés.

## 1.5.8 — Capuz de perfil

- A [faixa marrom do capuz](tools/yuna_capuz_perfil.png) ficou mais fina de perfil, inclusive ao vestir e tirar o capuz.

## 1.5.7 — Pernas e folha de sprites

- As onze poses de perna usam o tom de pele das mãos e dos pés. O traço do pé fica aberto no tornozelo para se unir à canela. [Ver a Yuna de frente, perfil e costas](tools/yuna_corpo.png).
- A [folha de peças](tools/yuna_pecas.png) reúne 235 quadros visíveis da Yuna e 61 do fantasma. Cada grupo usa uma escala que facilita a leitura.
- O [PNG transparente](tools/yuna_pecas_transparente.png) mantém os pixels originais. No [mapa dos recortes](tools/yuna_pecas.json), `rect` indica x, y, largura e altura no PNG. `size` e `crop` registram o tamanho e a área visível de cada arquivo original. `pivot` usa as coordenadas do Spriter.
- Para atualizar as folhas depois de uma mudança nos sprites, execute `python tools/yuna_sheet.py` na pasta do projeto.

## 1.5.6 — Mãos, pés e vista de costas

- A coleira fica escondida de costas, com o capuz levantado ou abaixado. [Ver o modelo nas três direções](tools/yuna_corpo.png).
- As mãos têm dedos e polegar, e os pés descalços têm calcanhar e arco. Os retratos de seleção e as poses de corrida usam as novas peças.
- No modo selvagem, as unhas se alongam durante a [animação de ataque](tools/yuna_claws.gif). As regras de combate e o momento do acerto são os mesmos da versão 1.5.5.

## 1.5.5 — Capuz ligado à gola

- O capuz fecha nas bochechas e se une à gola sob o queixo. A franja continua sobre os olhos e o guizo aparece à frente. [Ver as três vistas](tools/yuna_capuz_gola.png).
- O tecido e as dobras foram ajustados na frente, no perfil, nas costas e no movimento de colocar e tirar o capuz. [Ver a animação](tools/yuna_hood.gif).
- A sobreposição das peças foi verificada em 327 quadros das poses de repouso, da corrida selvagem e da patada. Os scripts de jogabilidade permanecem os mesmos da versão 1.5.4.

## 1.5.4 — Patada selvagem e capuz de tecido

- Com o modo selvagem ativo e as mãos vazias, Yuna ergue a pata e ataca com três riscos de garra. [Ver a patada com e sem capuz](tools/yuna_claws.gif).
- O efeito acompanha a patada, inclusive quando o alvo escapa. O DST continua decidindo se houve acerto no quadro 8. A animação tem 31 quadros a 30 fps e respeita o intervalo original do soco. Dano, estamina e Garras Sangrentas permanecem iguais.
- Na vista de frente, o tecido acompanha as orelhas, forma dobras nas bochechas e cai sobre a franja. [Ver a troca do capuz](tools/yuna_hood.gif).
- Os testes usaram os estados de ataque do servidor e do cliente em Lua 5.1, com componentes simulados. A reprodução em uma partida real ainda precisa de confirmação.

## 1.5.3 — Colocar e tirar o capuz

- A tecla `H` inicia um gesto silencioso. Yuna leva as mãos à cabeça, puxa o tecido pelas laterais e volta à postura normal. Cada sentido tem 25 quadros a 30 fps, com vistas de frente, perfil e costas. [Ver a prévia](tools/yuna_hood.gif).
- O servidor muda o capuz e a proteção contra chuva após 0,4 segundo. Uma interrupção anterior mantém a posição original. Equipar um chapéu continua tendo prioridade sobre o capuz.
- Montada, meditando, com carga pesada ou com chapéu, Yuna mantém a pose em uso e a troca é imediata. Carregar o mundo também aplica a posição salva diretamente.
- Para recompilar as peças e os movimentos, use `python tools/build_quad_anims.py` na pasta do projeto. A validação incluiu os 150 quadros compilados e testes em Lua 5.1. A reprodução dentro do jogo ainda precisa de confirmação.

## 1.5.2 — Fantasma nekomimi e ataque sem arma

- A projeção, o fantasma e o avatar da Yuna agora usam uma silhueta clara com orelhas de gato, franja sobre os olhos e quatro expressões. O movimento da barra acompanha a flutuação. Para recompilar as peças e a prévia, execute `python tools/yuna_ghost.py` na pasta do projeto.
- Com as mãos e o cursor livres, o clique esquerdo da Yuna oferece o ataque em criaturas neutras válidas quando não há outra interação. A escolha respeita os filtros de ação do DST, os aliados e a tecla de examinar. O cliente e o servidor aplicam a mesma regra.
- No modo selvagem (`Z` por padrão), três acertos diretos de mãos vazias com até 3,5 segundos entre eles ativam Garras Sangrentas. O terceiro golpe causa 15 de dano extra, recupera 8 de estamina e aplica mais 6 de dano por segundo durante 4 segundos. Trocar de postura reinicia a contagem.
- Validação local em Lua 5.1 e prévia com os movimentos do DST. O teste dentro do jogo e em sessão multijogador ainda está pendente.

## 1.5.1 — Cursor da Yuna fantasma

Corrigida a falha `variable 'GetHoverTarget' is not declared` ao atualizar o cursor após a morte. A função local que identifica o alvo agora é declarada antes de `ShouldSuppressGhostRMB`. A verificação em Lua 5.1 reproduziu o erro na 1.5.0 e passou em 14 cenários simulados na 1.5.1.

## 1.5.0 — Yuna em camadas

- A personagem, as patinhas, a cauda, o capuz e os retratos usam desenhos feitos em código. A franja cobre os olhos em todas as vistas.
- O [projeto Spriter](yuna_nekomimi/exported/yuna/yuna.scml) abre com a entidade `Yuna`. Os seis clipes mostram frente, perfil e costas com o capuz abaixado e levantado. Cada orelha, a franja, o cabelo, o rosto, o rubor, o capuz e o laço têm peças próprias.
- As [35 expressões](tools/yuna_expressions.png) incluem 29 quadros de frente e 6 de perfil. A animação do jogo escolhe o quadro durante a corrida, o ataque, as falas, a alimentação, a meditação e as reações.
- [Poses no jogo renderizadas pelo código](tools/yuna_poses.png) · [Poses com capuz](tools/yuna_hood.png) · [Versão anterior](versoes/yuna_nekomimi-1.4.0.zip)

## Controles e Atalhos Padrão

| Tecla / Botão | Ação | Observações |
| :--- | :--- | :--- |
| **`X`** | Projeção Espiritual / Voltar ao Corpo | Deixa o corpo no chão e flutua como espírito (`>= 5` de mana). Pressionar novamente volta ao corpo. |
| **`Z`** | Modo Selvagem (4 Patas) | Velocidade extra, **`1.5x` de dano** e combo de sangramento. Exige `>= 15` de estamina e espaço livre se estiver segurando item. |
| **`H`** | Capuz de Gatinho | Coloca/tira o capuz. Levantado (sem chapéu): **100% de proteção contra chuva** + habilita **Caça Furtiva** à noite/cavernas. |
| **`Mouse3`** (Botão do Meio) | Rolamento Felino / Blink | Na Yuna: rolamento com i-frames. Em animal possuído: **Blink** (teleporte curto com i-frames). Custa `10` de mana, cooldown `1.5s`. Configurável. |
| **`V`** | Meditação | Senta e recupera **`+3.5` mana/s**, **`+2.5` sanidade/min**, **`+0.5` vida/s** e **`+10` estamina/s**, consumindo **`-0.5` fome/s**. |
| **`Shift`** (possuindo animal) | Correr / Acelerar | Multiplica velocidade (`1.55x` terrestre / `13.0` voo de pássaro) e animação (`1.45x`). |
| **`Espaço`** (possuindo animal) | Habilidade Especial | Decolar/pousar (pássaro), emergir/esconder (toupeira), casco (slurtle/snurtle/rocky/spider_hider), isca (worm) ou ataques especiais de `CREATURE_SPECIALS`. |
| **`Botão Esq.`** | Atacar | Na Yuna: garras rápidas desarmada (`34` base / `51` no modo selvagem). No animal: ataque básico do monstro. |
| **`Botão Dir.`** | Possuir / Soltar / Reviver | Como espírito ou fantasma: possui animal próximo ou **próprio esqueleto (`10` de mana → revive com `1` HP)**. Dentro de um animal: solta. |

---

## Correções Críticas (Bugfixes)

### 1. Projeção Espiritual & RPC no DST (`yuna_projection.lua`, `yuna_spirit_controls.lua`)
- **Problema:** No DST, `SendModRPCToServer` codifica `false` e `nil` com a mesma tag binária (`0x00`), chegando como `nil` no servidor. A checagem `type(attacking) ~= "boolean"` descartava pacotes válidos em `Spirit.Drive`.
- **Correção:**
  - Aceitação segura de `nil`/`boolean` nos RPCs `drive` (normalizados com `== true`).
  - Substituição do gating frágil por `EntityScript` pelo contador monotônico `net_ushortint` (`_yuna_vessel_seq`).
  - Fallback por posição do clique no chão (`FindAnimalNearPoint`) e fallback de `IsControlPressed` nos eixos de movimento.

### 2. Gamma Alto da Yuna em Luz Diurna (`tools/generate_yuna_sprites.py`, `anim/yuna.zip`)
- **Problema:** Os sprites da Yuna estavam pintados muito mais claros que os personagens oficiais do DST (`FILL p90=219 / p98=224`, contra Wilson `157`, Willow `97–133` e Wendy `179`). A iluminação diurna e o colourcube do jogo estouravam o brilho da personagem, parecendo normal apenas sob a sombra de árvores.
- **Correção:**
  - Adicionada função `calibrate_dst_gamma(im, gamma=1.30, gain=0.74)` em `write_frame` de `tools/generate_yuna_sprites.py` (preservando alfa e os masters originais em `tools/art/`).
  - Evitada dupla calibração em `add_run_frames` (`calibrate=False`) e mantido o ícone de UI `SWAP_ICON` com brilho original (`calibrate=False`).
  - Recompilado `yuna_nekomimi/anim/yuna.zip` via `buildanimation.py` oficial da Klei.
  - **Resultado medido no KTEX DXT5:** `FILL p90=155.1 / p98=162.7` (`hand-4`: `mean=115.9`, `yuna_run_hand-4`: `mean=119.5`).

### 3. Estouro de Brilho na Meditação (`yuna_skills.lua`, `yuna_meditate_fx.lua`)
- **Problema:** `inst.components.colouradder:PushColour("yuna_meditate", 0.04, 0.14, 0.22, 0)` somava brilho aditivo em cima do sprite inteiro, estourando a personagem durante a meditação.
- **Correção:** Removido o `colouradder` e substituído por partículas azuis/ciano flutuantes via `VFXEffect` (`yuna_meditate_fx`), sem som repetitivo e com limpeza garantida no `onexit`.

### 4. Dano em Ataques Especiais e Criaturas de Duas Armas (`yuna_projection.lua`)
- **Problema 1:** `MakeStateSpecial` só chamava `FaceAndSetTarget` quando `opts.face == true`. Vários stategraphs nativos (`merm`/`mermguard` `tri_attack`, `catcoon` `pounceattack`, `mossling` `spin_loop`, `buzzard` `flamethrower_pre`, etc.) leem `combat.target` no frame de impacto — sem `SetTarget(target)`, podiam causar **0 de dano**.
- **Problema 2:** Criaturas com duas armas ocultas (`spat` e `monkey`) só trocam entre ataque corpo a corpo e à distância dentro do *brain*, que fica parado durante a possessão.
- **Correção:**
  - `MakeStateSpecial` agora sempre trava `FaceAndSetTarget(animal, target, session)` quando há alvo (atualizando `session.lastattack`).
  - Aplicado também explicitamente em `catcoon`, `buzzard`, `squid`, `knight`, `shark`, `tri_attack` (`need_target = true`) e `mossling` (`range = 10` opcional).
  - Adicionada função `EquipWeaponItem(animal, key)` para equipar `snotbomb`/`thrower` nos especiais à distância e `meleeweapon`/`hitter` no ataque básico (`DriveAnimal`).

### 5. Auditoria de Armadura do Animal Possuído (Confirmada)
- Verificado contra `combat.lua` (`GetAttacked_Internal`) e `health.lua` (`DoDelta`) do DST:
  - Armadura equipada no inventário (ex.: capacete de Merm Guard), absorção de casco (`Slurtle`/`Snurtle`/`Rocky`/`Spider Hider`), sela e defesa planar funcionam **100% normalmente**.
  - A tag temporária `character` usada para aggro **não** ignora armadura nem ativa escala de dano contra jogador (`CanApplyPlayerDamageMod` checa apenas `isplayer` ou `player_damagescale`).
  - O choque espiritual de **50% da vida máxima** na Yuna só dispara se o animal morrer *após* toda a defesa dele ser aplicada.

### 6. Animais Fugindo da Yuna Fantasma (`yuna.lua`, `yuna_projection.lua`)
- **Problema:** Fantasmas no DST mantêm a tag `scarytoprey` e não possuem `notarget`, fazendo presas (`rabbit`, `bird`, `mole`, `perd`, `catcoon`, `pig`, `koalefant`) fugirem via `RunAway`.
- **Correção:**
  - Em `onbecameghost`: remove `scarytoprey` e adiciona `notarget`.
  - Em `onbecamehuman`: restaura `scarytoprey` e remove `notarget`.
  - Em `EndProjection`: só remove `notarget` se foi adicionado pela própria possessão (`session.added_notarget`), preservando a invisibilidade social do fantasma ao soltar um animal.

### 7. Sobreposição entre "Examinar" e "Possuir" no Hover Morto (`modmain.lua`, `yuna_spirit_controls.lua`)
- **Problema:** Como fantasma, a ação nativa de botão direito (`LOOKAT`/Examinar) conflitava com a mensagem de possessão do mod no `hoverer`.
- **Correção:**
  - Hook em `playercontroller:GetRightMouseAction` suprime a ação nativa de botão direito quando o fantasma da Yuna mira um animal possuível ou seu próprio esqueleto.
  - Função `PositionSecondaryBelowPrimary(hoverer)` posiciona dinamicamente o texto secundário sempre abaixo do texto principal (restaurando `(0, -30, 0)` fora desses alvos).

---

## Novas Mecânicas e Sistemas Adicionados

### Projeção Espiritual & Possessão Completa
- Animações de saída e retorno (`death2` → `death2_idle`, `yuna_spirit:Dissipate()`, `lavaarena_player_revive_from_corpse_fx`, `corpse_revive`).
- Visão espiritual com highlight colorido (**coral** para criaturas com ataque / **ciano** para pacíficas) e HUD dinâmico de 2 linhas mostrando controles específicos da criatura.
- **Pássaros:** estado customizado `yuna_bird_fly` com voo livre, pouso e modo de andar/pular no chão alternável com `Espaço`.
- **Toupeira:** emerge automaticamente ao ser possuída e alterna enterrar/emergir com `Espaço` ou `F`.
- **Sprint animal (`Shift`):** `1.55x` velocidade (`13.0` voando) + `AnimState:SetDeltaTimeMultiplier(1.45)`.
- **Adaptador Multi-Ataque (`CREATURE_SPECIALS` + `SPECIAL_LABELS`):** especiais mapeados para aranhas (`warrior`, `dropper`, `spitter`, `moon`, `healer`, `hider`), `catcoon`, `squid`, `spat`, `walrus`, `knight`, `crabking_mob`, `birchnutdrake`, `bird_mutant`, `buzzard`, `gnarwail`, `monkey`, `merm`/`mermguard`, `mossling`, `mushgnome`, `shark`, `hound`s, `warglet`, `werepig`, `moonpig`, `fruitdragon`, `cave_vent_mite`, `archive_centipede`, `molebat`, `grassgator`, `beefalo`, `koalefant`, `slurtle`/`snurtle`, `rocky`, `worm` e `mole`.
- **Aggro e regras de segurança:** inimigos continuam hostis ao animal possuído (tag `yuna_possessed` + tag temporária `character` + scan de aggro `0.5s`); jogadores (`isplayer`) e chefes nunca podem ser possuídos; morte do animal enquanto Yuna está viva causa choque espiritual de **50% da vida máxima**.

### Possessão como Fantasma & Reviver pelo Próprio Esqueleto (`10` de Mana → `1` HP)
- Rastreamento automático do esqueleto da Yuna (`skeleton_player` / `shallow_grave_player`) via `_yuna_skeleton`.
- Destaque dourado no esqueleto quando a mana está `>= 10` e banner no topo informando o status da mana.
- Clicar com o **Botão Direito** perto do próprio esqueleto (`<= 5` unidades) gastando **`10` de mana** revive a Yuna com **`1` de vida** (reaplicado após o estado de renascimento).
- *(Nota: a versão intermediária com "pontos espirituais" separados foi removida completamente — agora tudo usa a **Mana** existente.)*

### Sistema de Mana (`0–100`) & `YunaManaBadge`
- Barra azul vertical (**top-down**, `circular_meter = false`) ao lado dos status padrão, com ícone e setas de taxa.
- **Recuperação:** `+1.0/s` parada (viva ou fantasma), **`+3.5/s`** meditando.
- **Dreno na projeção:** `-1.0/s` em espírito livre, `-2.0/s` em animal pacífico, `-3.5/s` em animal de combate.
- Salva e restaura em `OnSave`/`OnLoad`.

### Meditação (`V`)
- Estado `yuna_meditate` (`emote_pre_sit2` → `emote_loop_sit2`).
- Efeitos simultâneos (tick `0.2s`):
  - **`+3.5` mana/s**
  - **`+2.5` sanidade/min**
  - **`+0.5` vida/s** *(enquanto houver fome `> 0`)*
  - **`-0.5` fome/s** *(drena enquanto houver fome `> 0`)*
  - **`+10.0` estamina/s**
- Partículas azuis/ciano (`yuna_meditate_fx`).

### Rolamento Felino & Blink em Animais (`Mouse3`)
- Custo: **`10` de mana** | Recarga: **`1.5s`** | Padrão: **`MOUSEBUTTON_MIDDLE` (`Mouse3`)**.
- **Yuna:** rolamento direcional rápido (`yuna_dodge`) com i-frames e puff de poeira.
- **Animal possuído (`Spirit.BlinkAnimal`):** teleporte direcional (tenta `5.5` → `4.5` → `3.5` → `2.5` → `1.5`), respeitando *tether* e terreno (chão passável, oceano para aquáticos, tile válido para pássaros voando), com puffs, som e `0.4s` de i-frames (restaurando `SetInvincible` com segurança ao soltar o animal).

### Estamina (`0–100`), `YunaStaminaBadge` & Modo Selvagem `1.5x`
- Inspirado no multiplicador do *red mode* do mod de referência **芒伊木** (`3027486043`).
- `externaldamagemultipliers:SetModifier(inst, 1.5, "yuna_quad_dmg")` no modo de 4 patas (`34` → **`51`** nas garras, período `0.28s`).
- Exige **`>= 15`** de estamina para entrar no modo selvagem; ao zerar, sai automaticamente.
- **Dreno no modo selvagem:** `-5.5/s` correndo, `-3.5/s` atacando, `+2.0/s` parado.
- **Recuperação fora do modo selvagem:** `+10.0/s` meditando, `+7.5/s` parado/em projeção, `+4.5/s` andando.
- Badge dourado posicionado logo abaixo da **Mana** (oculto durante possessão de animal e em modo fantasma).

### HUD de Vida do Animal Possuído (`YunaAnimalHealthBadge`)
- Ao possuir um animal, os medidores pessoais da Yuna (`heart`, `stomach`, `brain`, `moisturemeter`, `boatmeter`, `yuna_stamina`) ficam ocultos e o badge **`YunaAnimalHealthBadge`** aparece no lugar do coração, mantendo a **Mana** visível.
- Sincronizado via netvars `_yuna_animal_hp` e `_yuna_animal_maxhp` (`healthdelta` + dedupe no `UpdateProjection`), com rótulo `HP/Max` (ou `∞` para peixes sem vida), pulsos de dano/cura e alerta abaixo de `25%`.

### Capuz Impermeável
- Quando `inst._yuna_hood_up` está ativo e não há chapéu equipado (`EQUIPSLOTS.HEAD == nil`), aplica `moisture.waterproofnessmodifiers:SetModifier(inst, 1.0, "yuna_hood")`, garantindo **100% de imunidade à chuva**. Ao equipar chapéu ou abaixar o capuz, o modificador é removido.

### Dieta Nekomimi Aprimorada
- Lista `FISH_PREFABS` expandida com `unagi`, `lobsterbisque`, `lobsterdinner`, `barnaclestuffedfishhead` e `frogfishbowl`.
- Bônus ampliado para qualquer peixe ou fruto do mar:
  - **Vida:** `1.35x + 15` (quando positivo)
  - **Fome / Saturação:** `1.50x + 20` (quando positivo)
  - **Sanidade:** `1.35x + 20` (quando positivo)

### Passivas Felinas de Combate (`yuna_skills.lua`)
- **Garras Sangrentas (combo de 3 golpes no modo selvagem):** desarmada em 4 patas, o **3º acerto** dentro de `3.5s` causa **`+15`** de dano instantâneo, aplica sangramento (**`6` dano/s por `4s` = `24` total**, FX `minotaur_blood1`), `shadowstrike_slash_fx` e recupera **`+8` de estamina**.
- **Caça Furtiva (emboscada noturna com capuz):** com capuz levantado (sem chapéu), à noite ou em cavernas, fora de combate há `>= 8s` e fora de recarga (`10s`), partículas vermelhas (**`yuna_ambush_fx`**) ficam ativas ao redor da Yuna e o primeiro golpe causa **`+75%` de dano bônus** (mínimo `15`, FX `shadowstrike_slash2_fx`).

---

## Arquivos Principais Criados / Modificados

- `yuna_nekomimi/modinfo.lua` — configurações de teclas (`Mouse3` padrão em `KEY_DODGE`, `KEY_MEDITATE`, etc.) e descrição atualizada.
- `yuna_nekomimi/modmain.lua` — registro de prefabs/stategraphs/RPCs, hooks de `skeleton_player`, `shallow_grave_player`, `playercontroller`, `hoverer`, `statusdisplays` e handlers de `Mouse3`.
- `yuna_nekomimi/scripts/prefabs/yuna.lua` — Mana, Estamina, netvars (`_yuna_vessel`, `_yuna_animal_hp`, `_yuna_skeleton`), capuz impermeável, dieta de peixes, `1.5x` dano selvagem, anti-fuga fantasma, revive `1` HP.
- `yuna_nekomimi/scripts/yuna_projection.lua` — projeção, possessão, `CREATURE_SPECIALS`, `EquipWeaponItem`, `BlinkAnimal`, `SyncAnimalHealth`, revive pelo esqueleto (`10` mana), aggro e choque psíquico.
- `yuna_nekomimi/scripts/yuna_skills.lua` — `Dodge`/Blink, `ToggleMeditate` (+partículas +HP/fome), `AttachCombatPassives` (Garras Sangrentas + Caça Furtiva + FX vermelho).
- `yuna_nekomimi/scripts/yuna_spirit_controls.lua` — controles cliente, hoverer sem sobreposição, highlights de visão espiritual/esqueleto, banner de fantasma/mana, labels de especiais e `Mouse3 blink`.
- `yuna_nekomimi/scripts/prefabs/yuna_spirit.lua` — entidade do espírito projetado + `Dissipate()`.
- `yuna_nekomimi/scripts/prefabs/yuna_meditate_fx.lua` — partículas azuis `VFXEffect` da meditação.
- `yuna_nekomimi/scripts/prefabs/yuna_ambush_fx.lua` — partículas vermelhas `VFXEffect` da Caça Furtiva.
- `yuna_nekomimi/scripts/widgets/yuna_mana_badge.lua` — HUD de Mana top-down.
- `yuna_nekomimi/scripts/widgets/yuna_stamina_badge.lua` — HUD de Estamina top-down.
- `yuna_nekomimi/scripts/widgets/yuna_animal_health_badge.lua` — HUD de Vida do animal possuído.
- `tools/generate_yuna_sprites.py` — calibração `calibrate_dst_gamma`.
- `tools/verify_mod.py` — lista de arquivos obrigatórios e validação binária atualizada.
