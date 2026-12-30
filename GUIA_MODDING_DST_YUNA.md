# Guia de modding do DST para Yuna - Gata Espiritual

Este guia consolida tudo que foi descoberto, auditado nos scripts nativos do **Don't Starve Together** (`scripts.zip`), comparado com mods de referência (como **芒伊木** `3027486043`) e implementado no mod **Yuna - Gata Espiritual**.

---

## 1. Estrutura do Projeto & Pipeline de Sincronização

```text
Yuna/
├── yuna_nekomimi\                  # Fonte do mod (e runtime)
│   ├── modinfo.lua                 # Metadados e configuration_options
│   ├── modmain.lua                 # Registro de Prefabs, SGs, RPCs, hooks de HUD/Input
│   ├── anim\
│   │   ├── yuna.zip                # Build compilado (build.bin + atlas-0.tex)
│   │   ├── yuna_bird_flight.zip    # Animações de voo durante a posse
│   │   ├── yuna_spirit_bell.zip    # Guizo no chão
│   │   └── ghost_yuna_build.zip    # Build do fantasma/espírito
│   ├── bigportraits\, images\, modicon.{tex,xml}
│   ├── exported\yuna\              # PNGs intermediários + yuna.scml (não vão para a Steam)
│   └── scripts\
│       ├── prefabs\                # yuna.lua, yuna_none.lua, yuna_spirit.lua, yuna_spirit_bell.lua e efeitos de meditação e Blink
│       ├── widgets\                # yuna_mana_badge.lua, yuna_stamina_badge.lua, yuna_animal_health_badge.lua, yuna_action_bar.lua
│       ├── yuna_strings.lua        # Interface e falas em inglês, pt-BR e chinês simplificado
│       ├── speech_yuna.lua         # Falas e inspeções
│       ├── yuna_bell.lua           # Guizo, recarga, ressurreição e exaustão
│       ├── yuna_feral.lua          # Stategraph da corrida de 4 patas
│       ├── yuna_projection.lua     # Servidor: projeção, possessão, especiais, Blink e armadilhas
│       ├── yuna_blink.lua          # Alcance, deslocamento, rastro e invulnerabilidade do Blink
│       ├── yuna_skills.lua         # Servidor: Blink, meditação e passivas de combate
│       └── yuna_spirit_controls.lua# Cliente: câmera, input, highlights, hoverer, banners
├── versoes\                        # Pacotes instaláveis da Yuna
└── tools\
    ├── art\                        # Folhas de arte das versões anteriores
    ├── generate_yuna_sprites.py    # Monta os desenhos procedurais e o SCML
    ├── build_quad_anims.py         # Compila yuna.zip usando buildanimation.py da Klei
    ├── dst_compiler.py             # Fallback/utilitário KTEX/BILD/ANIM + preview render
    └── verify_mod.py               # Valida arquivos obrigatórios, KTEX, XML, BILD e símbolos
```

Execute os comandos abaixo na raiz do repositório. As ferramentas de arte usam o modelo compartilhado em `..\dummy_template`.

### Idiomas e ficha da personagem

O menu inicial lê o locale em modinfo.lua. Ao carregar ou aplicar uma opção manual, modservercreationmain.lua atualiza os textos da Yuna no menu do anfitrião. No jogo, a opção manual seleciona a interface do anfitrião e os clientes convidados usam o locale do DST.

Use L para textos locais e L.speech para falas, incluindo talker:Say, STRINGS.CHARACTERS e inspeções. As opções manuais en, pt_BR e zh têm prioridade para as falas. No Automático, o anfitrião integrado usa o locale do próprio jogo e os processos dedicados consultam GLOBAL.TheNet:GetDefaultServerLanguage() ao iniciar. O DST preenche cluster_language com o idioma do anfitrião ao abrir um mundo com cavernas pelo menu. No dedicado independente, configure esse valor em [NETWORK] no cluster.ini. Valores ausentes ou sem tradução usam inglês.

O servidor replica a visibilidade, o nome do animal e o identificador do autor da legenda da casa. Cada cliente aplica o filtro local e monta a legenda usando `UI.home_label_named` ou `UI.home_label` em `yuna_catcoon_home.lua`. Mantenha o nome salvo separado do texto traduzido.

Inclua os três idiomas na mesma linha de `scripts/yuna_strings.lua`. Preserve os marcadores como `%s` e use chaves estáveis para ícones, estados e RPCs. O arquivo `speech_yuna.lua` copia a tabela de `require("speech_wilson")` em memória e aplica as falas de Yuna. Para português e chinês simplificado, consulta o catálogo instalado do DST. Quando o jogo divide uma inspeção em vários estados, a adaptação anterior vale para `GENERIC` ou, no caso de Abigail, `LEVEL1`. A tabela global de idiomas do jogo permanece intacta.

Execute a suíte nos três idiomas com Lua 5.1 na raiz do projeto.

```powershell
lua5.1 tools/test_yuna_balance.lua
lua5.1 -e "YUNA_TEST_PT=true" tools/test_yuna_balance.lua
lua5.1 -e "YUNA_TEST_ZH=true" tools/test_yuna_balance.lua
```

### Regra de Ouro de Deploy Local (Steam)
- **Pasta instalada do jogo:** `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\yuna_nekomimi`
- Só arquivos de **runtime** precisam ir para a Steam (não copiar `exported/` nem os `.png` fonte de ícones/retratos).
- Sempre valide com:
  1. `python tools/verify_mod.py`
  2. Checagem léxica/blocos/delimitadores Lua em todos os `.lua`
  3. Paridade SHA-256 entre workspace e pasta da Steam

---

## 2. Arquitetura Cliente/Servidor, Netvars e RPCs no DST

### Armadilha #1: `false` vira `nil` em `AddModRPCHandler`
O serializador de RPC do DST usa a mesma tag de 4 bits (`0x00`) para `false` e `nil`.
```lua
-- ERRADO: vai rejeitar quando o cliente enviar `false`!
if type(attacking) ~= "boolean" then return end

-- CERTO:
if attacking ~= nil and type(attacking) ~= "boolean" then return end
attacking = attacking == true
```

### Armadilha #2: Gating por `EntityScript` vs Sequência Monotônica
Entidades enviadas por RPC podem chegar atrasadas ou após troca de vaso (espírito → animal → espírito). Use um contador monotônico `net_ushortint`:
```lua
-- common_postinit (cliente e servidor):
inst._yuna_vessel = net_entity(inst.GUID, "yuna.vessel", "yuna_vesseldirty")
inst._yuna_vessel_seq = net_ushortint(inst.GUID, "yuna.vessel_seq", "yuna_vessel_seqdirty")

-- servidor ao trocar vaso:
local seq = ((player._yuna_vessel_seq_counter or 0) % 65535) + 1
player._yuna_vessel_seq_counter = seq
session.seq = seq
player._yuna_vessel_seq:set(seq)
player._yuna_vessel:set(vessel)
```

### Armadilha #3: Host local não recebe seu próprio evento `dirty`
Quando o servidor também é o jogador (`listen server`), chamar `netvar:set(...)` **não** dispara automaticamente o evento `dirty` no próprio host:
```lua
if player == ThePlayer then
    player:PushEvent("yuna_vesseldirty")
end
```

### Replicando Status Customizados (Mana, Estamina, HP do Animal)
- `net_ushortint` (0–65535): ótimo para Mana/Estamina com 1 casa decimal (`math.floor(val * 10 + 0.5)` no servidor, `* 0.1` no cliente) e para HP de criaturas possuídas (pois mobs **não** possuem `replica.health` no cliente!).
- `net_tinybyte` (0–7): ótimo para códigos de seta/taxa (`RATE_ANIMS[0..5]`).
- **Evite spam de dirty:** em loops periódicos (`UpdateProjection`), compare `session.synced_hp`/`session.synced_maxhp` antes de chamar `:set(...)` + `PushEvent`.
- **Servidor dedicado:** sempre proteja código visual (`VFXEffect`, widgets, câmera, `TheInput`) com `if TheNet:IsDedicated() then return inst end` ou `if not TheNet:IsDedicated() then ... end`.

---

## 3. Sprites, Gamma/Cor e Compilação Klei

### Edição da Yuna no Spriter

Abra [yuna.scml](yuna_nekomimi/exported/yuna/yuna.scml) no Spriter e selecione a entidade `Yuna`. Os clipes de frente e de perfil trocam a expressão a cada meio segundo para facilitar a edição. O jogo usa os tempos e os quadros das próprias ações. Os IDs de perfil são 4, 5, 6, 7, 40 e 41.

- Para **compilar os PNGs editados** e os ajustes de posição, rotação, escala e pivô das camadas da cabeça, rode `python -B tools/build_quad_anims.py`. A montagem usa a primeira pose de cada vista. Os nomes dos clipes e os IDs são usados pelo compilador. O banco de animações do DST omite a franja na corrida selvagem. Por isso o compilador combina essas camadas em `headbase` e preserva a expressão em `face`.
- Para **recriar todos os sprites a partir do código**, rode `python -B tools/generate_yuna_sprites.py`. Esse comando reescreve o SCML e seus PNGs. Salve edições manuais à parte antes de usá-lo. As curvas ficam em `yuna_head.py`, `yuna_expressions.py`, `yuna_outfit.py` e `yuna_limbs.py`. Rode `python -B tools/generate_yuna_portraits.py` para gerar os ícones, retratos e o atlas de jogo.
- Confira as expressões com `python -B tools/preview_expressions.py --faces --output tools/yuna_expressions.png`. Para ver poses, use `python -B tools/preview_expressions.py --output tools/yuna_poses.png`. A opção `--hood` levanta o capuz.
- A exportação atual usa expoente 1,13 e ganho 0,74. A tabela histórica abaixo documenta a calibração anterior.

### Capuz da versão 1.8.8

| Etapa | Onde editar | O que conferir |
| --- | --- | --- |
| Borda e franja | [yuna_head.py](tools/yuna_head.py) | `front_cowl`, `side_cowl` e `back_cowl` desenham o tecido. `hood_inset` limita a pele, o blush e o cabelo à abertura. A máscara das costas fica vazia. |
| Gola | [yuna_outfit.py](tools/yuna_outfit.py) | `hood_neck` liga o tecido ao moletom. A gola e as dobras do capuz usam `FOLD` e `SEAM`. |
| Transição | [yuna_hood.py](tools/yuna_hood.py) | `folded_head` recolhe as mechas conforme o capuz sobe. Cada vista tem 9 etapas, de 0 a 8. Os extremos devem coincidir com a cabeça descoberta e a coberta. |
| Troca no jogo | [yuna_skills.lua](yuna_nekomimi/scripts/yuna_skills.lua) e [yuna.lua](yuna_nekomimi/scripts/prefabs/yuna.lua) | Os dois clipes têm 25 quadros a 30 fps. Em `12 * FRAMES` (0,4 s), o servidor chama `SetYunaHood`. Com chapéu equipado, o comando é bloqueado. Equipar um chapéu durante o gesto cancela o estado pela tag `yuna_adjusting_hood`. Montada, carregando peso ou meditando, a troca preserva a pose atual. |

Ao alterar as curvas em Python, gere os sprites antes de compilar. Se editou os PNGs ou o SCML manualmente, comece pela compilação para preservar as edições. Depois da compilação, rode na raiz do projeto:

```powershell
python -B tools/preview_expressions.py --hood --poses front side back --columns 3 --output tools/yuna_capuz_gola.png
python -B tools/preview_expressions.py --hood --poses front side back meditate feral-front feral-side feral-back punch --columns 4 --output tools/yuna_hood.png
python -B tools/verify_mod.py
```

Confira a [transição](tools/yuna_capuz_transicao.png), as [poses com capuz](tools/yuna_hood.png) e a [animação completa](tools/yuna_hood.gif). De frente e de perfil, a franja deve cobrir os olhos e ficar dentro da abertura. De costas, procure fios soltos junto à gola. Com o capuz abaixado, confira se o laço reaparece.

### Por que personagens customizados parecem "estourados" sob luz do dia?
No DST, o *colourcube* diurno e a luz ambiente elevam bastante a luminância dos sprites. Personagens oficiais são pintados deliberadamente mais fechados:

| Build | `FILL p90` (KTEX DXT5) | `FILL p98` |
| :--- | :---: | :---: |
| **Willow** | `96.9` | `132.8` |
| **Wigfrid** | `157.3` | `157.3` |
| **Wilson** | `156.9` | `156.9` |
| **Wendy** | `179.3` | `179.3` |
| **Yuna (antes)** | `218.8` *(estourada ao sol)* | `224.1` |
| **Yuna (depois)** | `155.1` *(ideal)* | `162.7` |

**Calibração da 1.4.0 em `tools/generate_yuna_sprites.py`**
```python
def calibrate_dst_gamma(im: Image.Image, gamma: float = 1.30, gain: float = 0.74) -> Image.Image:
    arr = np.array(im.convert("RGBA"), dtype=np.float32)
    arr[:, :, :3] = np.clip(((arr[:, :, :3] / 255.0) ** gamma) * gain * 255.0, 0, 255)
    return Image.fromarray(arr.astype(np.uint8))
```
- Aplicar apenas na gravação (`write_frame(..., calibrate=True)`), preservando alfa intacto e mantendo `tools/art/*.png` originais sem perda.
- Passar `calibrate=False` em dois casos:
  1. Quando um frame é derivado de outro PNG já salvo/calibrado (`add_run_frames` → evita dupla calibração).
  2. No `SWAP_ICON` (ícone de UI não sofre iluminação de mundo).

### Compilando com as ferramentas oficiais da Klei
`tools/build_quad_anims.py` chama automaticamente:
`Don't Starve Mod Tools\mod_tools\buildtools\windows\Python27\python.exe -B tools/scripts/buildanimation.py <source.zip> --force`

- Gera `build.bin` (`BILD` v6) e `atlas-0.tex` (`KTEX` DXT5 com mipmaps e alfa pré-multiplicado).
- Sempre valide o pacote gerado verificando `zipfile.testzip() is None` e presença dos hashes dos símbolos em `build.bin` (`tools/verify_mod.py`).

---


### Camadas de roupa e mãos

O provador e o componente `skinner` chamam `SetSkinsOnAnim`. Uma roupa pode trocar só o torso e o símbolo `arm_upper`, deixando o antebraço da personagem como base. A Yuna usa o braço descoberto nas roupas cosméticas que deixam a pele à mostra. Pulseiras, luvas e mangas podem substituir a peça de punho `arm_lower_cuff`. Os gestos de capuz e de garras também incluem esse símbolo. Ao retirar a roupa, o jogo restaura as peças do moletom.

## 4. Stategraphs Customizados (`wilson`, `wilson_client`, `wilsonghost`, `bird`)

```lua
AddStategraphState("wilson", Spirit.state)
AddStategraphState("wilson", Spirit.return_state)
AddStategraphState("wilson", Skills.meditate_state)
AddStategraphState("wilson", Skills.hood_state)
AddStategraphState("wilsonghost", Spirit.ghost_state)
AddStategraphState("bird", Spirit.bird_fly_state)
```

- **Previsão do cliente:** para estados de ação controlada pelo servidor (projeção e retorno), adicione `tags = { "busy", "pausepredict" }` ou `"nopredict"` e chame `inst.components.playercontroller:RemotePausePrediction()`.
- **Blink instantâneo.** O código usa a mesma busca de destino, efeito e temporizador em `yuna_blink.lua` para o corpo da Yuna e a criatura. `BlinkBody` verifica o bloqueio do piso e as regras nativas de teleporte. `Spirit.BlinkAnimal` usa as restrições da espécie e o alcance da projeção.
- **Janela de invulnerabilidade.** Preserve o valor de `health.invincible` e restaure-o ao fim dos 0,4 s ou ao soltar o animal. `health:IsInvincible()` também considera tags temporárias de outros estados.
- **Limpeza garantida:** cancele tasks periódicas, remova FX parentados e restaure `Physics`/`locomotor` sempre no `onexit`.
- **Postura selvagem**. O gerador `tools/yuna_feral.py` monta a corrida em seis direções e os gestos em quatro. O stategraph usa os eventos de terreno e os tempos de passos de `run_monkey`. As pistas `TOWARD` e `AWAY` separam a trajetória da nuca e a do quadril. As mãos apoiam nos quadros 4 e 5 e os pés nos quadros 10 e 11, contando do zero. O Z seleciona o repouso ou a corrida sem passar por `powerup`. A animação de saída continua em `yuna_feral_rise`. O repouso mantém o estado `idle` para aceitar movimento e ataque enquanto o clipe `yuna_feral_idle` se repete.
- **Moletom em perspectiva**. O gerador `tools/yuna_feral_outfit.py` cria 11 graus de inclinação por vista para as duas posições do capuz. A função `cloth_frame` usa a distância vertical da nuca ao quadril. A camada `yuna_feral_torso` inclui o moletom e a costura diante da cauda. A camada alternativa `yuna_feral_shirt` serve aos trajes do guarda-roupa com os quadros 0 e 6 do símbolo `torso`. O arquivo `scripts/yuna_clothing.lua` alterna as duas camadas. Para recompilar o atlas e os movimentos, execute `python -B tools/build_quad_anims.py` e confira `tools/yuna_feral.gif`.
- **Previsão de movimento**. No cliente, a entrada em `idle` com `pausepredict` ou `nopredict` pode conservar a animação anterior. O evento `newstate` é síncrono. Pedir outro `GoToState("idle")` nesse evento com base no último quadro pode gerar recursão. Teste a mudança de postura durante uma pausa da previsão e após carregar uma postura salva.
- **Outras animações**. A projeção usa `death2`, `death2_idle` e `corpse_revive`. A meditação usa `emote_pre_sit2` e `emote_loop_sit2`.

---

## 5. Sistema de Possessão, Combate de NPCs e Armadura

### Ciclo seguro de controle de um NPC
1. `target:StopBrain("yuna_possession")` + `target:ClearBufferedAction()` + `locomotor:Stop()`.
2. Salve e limpe `combat.targetfn` (`SetRetargetFunction(nil, nil)`), pois `combat` pode escolher alvos mesmo com o brain parado.
3. Salve e limpe `sleeper.sleeptestfn` (`SetSleepTest(nil)`) e acorde se não estiver em *deep sleep*.
4. Adicione tag `yuna_possessed` (e temporariamente `character` para inimigos manterem aggro).
5. Escute `onremove`, `enterlimbo`, `riderchanged`, `death` e `healthdelta`.
6. No `ReleaseAnimal`: reverta tudo (brain, retarget, sleeptest, tags, sprint, `AnimState:SetDeltaTimeMultiplier(1)`, task de i-frame de blink e `SyncAnimalHealth(player, nil, true)`), e limpe `session.vessel = nil` sempre que `session.vessel == animal`.
7. **Regra crítica de posse de `session.vessel` (`1.9.77`):** `EndProjection` só pode chamar `:Dissipate()` ou `:Remove()` quando `IsEntity(session.vessel) and session.vessel.prefab == "yuna_spirit"`. Nunca remova `session.vessel` sem checar o prefab — no modo fantasma, `LeaveHost` não chama `FloatFree` para trocar o vaso pelo espírito temporário.

### Dano em Ataques Especiais (`CREATURE_SPECIALS`)
Vários stategraphs do DST chamam `inst.components.combat:DoAttack()` **sem argumentos**, dependendo exclusivamente de `inst.components.combat.target` (ex.: `SGmerm::tri_attack`, `SGcatcoon::pounceattack`, `SGmossling::spin_loop`, `SGwalrus::blowdart`, `SGmonkey::throw`). E `SGbuzzard::flamethrower_pre` verifica `combat:TargetIs(target)`.

- **Regra:** antes de entrar em qualquer estado de ataque especial direcionado, **sempre** chame `FaceAndSetTarget(animal, target, session)`.
- **Criaturas de duas armas (`spat`, `monkey`):** possuem armas ocultas em `animal.weaponitems` (`snotbomb`/`meleeweapon` e `thrower`/`hitter`). Chame `EquipWeaponItem` antes de atacar, pois o brain parado não faz a troca.

### Armadura do Animal Possuído (verificado em `scripts/components/combat.lua` e `health.lua`)
Fluxo real de `Combat:GetAttacked_Internal`:
1. `inventory:ApplyDamage(...)` — capacetes/armaduras equipados no NPC.
2. `saddle.components.saddler:ApplyDamage(...)` — se houver sela.
3. `damagetyperesist` e `externaldamagetakenmultipliers`.
4. `planarentity:AbsorbDamage(...)` — redução planar.
5. `Health:DoDelta` → aplica `health.absorb` (usado pelos cascos de `slurtle`/`snurtle` `TUNING.SLURTLE_SHELL_ABSORB`, `rocky` `TUNING.ROCKY_ABSORB` e `spider_hider` `TUNING.SPIDER_HIDER_SHELL_ABSORB`) e `externalabsorbmodifiers`.
- **Importante:** `CanApplyPlayerDamageMod(target)` (em `scripts/componentutil.lua`) checa apenas `target.isplayer or target:HasTag("player_damagescale")`. A tag `character` não ignora armadura nem aplica escala de dano de jogador.

### Anti-fuga para Fantasma (`scarytoprey` + `notarget`)
- No DST, o jogador mantém `scarytoprey` mesmo morto, fazendo `rabbitbrain`, `perdbrain`, `molebrain`, `catcoonbrain`, `pigbrain` e `koalefantbrain` fugirem.
- Solução: remover `scarytoprey` e adicionar `notarget` em `onbecameghost`, restaurar em `onbecamehuman`, e nunca deixar `EndProjection` remover um `notarget` que já existia (`session.added_notarget`).

### Reviver pelo Próprio Esqueleto (`respawnfromghost` / `DoActualRez`)
- `player_common_extensions.lua` agenda `inst:DoTaskInTime(0, DoActualRez)` e lê `(source or inst).Transform:GetWorldPosition()`.
- `Bell.TryReturn` mantém os ossos válidos enquanto o jogo processa `respawnfromghost`. O retorno precisa ser confirmado em `Bell.OnHuman` antes de consumir a carga ou iniciar a exaustão e remover os ossos. Uma ressurreição por outra fonte cancela o pedido pendente.
- Para garantir **exatamente `1` HP** após o estado `reviver_rebirth`, defina `SetCurrentHealth(1)` em `onbecamehuman` e confirme em `inst:DoTaskInTime(0, ...)`.

---

## 6. HUD, Badges, Mouse3 e Hoverer

### Badge Top-Down Nativo (`widgets/badge`)
```lua
Badge._ctor(self, nil, owner, TINT, iconbuild, false, nil, true)
--                                           ^^^^^ circular_meter = false (barra desce de cima pra baixo!)
```
- **Posicionamento compatível com Combined Status:** (mesmo padrão do mod **芒伊木**):
  - Calcula o deslocamento entre `stomach`, `brain` e `heart` após `0.5s` e alinha `yuna_mana` ao lado e `yuna_stamina` logo abaixo usando `-math.abs(dy)`.
- **Troca dinâmica na possessão:** `UpdatePossessionHUD` esconde `heart`, `stomach`, `brain`, `moisturemeter`, `boatmeter` e `yuna_stamina` enquanto possui um animal, e mostra `YunaAnimalHealthBadge` na posição do `heart`. Ao soltar, verifica `not displays.isghostmode` antes de reexibir os medidores pessoais.

### Botão do Meio do Mouse (`Mouse3`)
`MOUSEBUTTON_MIDDLE` (`1002`) **não** é tecla de teclado:
- Teclas do teclado → `TheInput:AddKeyDownHandler(GLOBAL["KEY_C"], fn)`
- Botões do mouse → `TheInput:AddMouseButtonHandler(function(button, down) if down and button == GLOBAL.MOUSEBUTTON_MIDDLE and GLOBAL.TheInput:GetHUDEntityUnderMouse() == nil then ... end end)`

### Evitando Sobreposição no `hoverer.lua`
1. **Suprimir ação nativa conflitante:** hook em `playercontroller:GetRightMouseAction` retornando `nil` quando o alvo sob o cursor for tratado pelo mod (ex.: fantasma sobre animal ou esqueleto).
2. **Alinhamento vertical dinâmico:** calcular `GetRegionSize()` de `hoverer.text` e `hoverer.secondarytext` e posicionar `secondarytext` em `math.min(-30, ty - h0 * 0.5 - h1 * 0.5 - 10)`. Sempre resetar para `(0, -30, 0)` quando não estiver sobrescrevendo.

---

## 7. Efeitos Visuais e Partículas GPU (`VFXEffect`)

Evite usar `colouradder:PushColour` contínuo como indicador de estado em personagens claros — ele soma brilho em todo o sprite e causa estouro de gamma.

Prefira prefabs leves de `VFXEffect` (padrão `cane_victorian_fx.lua`), como `yuna_meditate_fx.lua`:
- Reutilizam assets nativos do jogo: `"fx/sparkle.tex"` + `"shaders/vfx_particle_add.ksh"`.
- **Nomes de envelopes devem ser únicos por prefab**.
- Retorno antecipado em servidor dedicado: `if TheNet:IsDedicated() then return inst end`.
- **Registrar o prefab** em 3 lugares: `PrefabFiles` em `modmain.lua`, tabela `prefabs` em `yuna.lua` e `required_files` em `tools/verify_mod.py`.
- Parentar na entidade (`fx.entity:SetParent(player.entity)`) e remover ao sair do estado ou em `onremove`.

---

## 8. Modificadores Seguros e Boas Práticas no DST

- **Dano multiplicador:** use `combat.externaldamagemultipliers:SetModifier(inst, 1.5, "yuna_quad_dmg")` em vez de sobrescrever `damagemultiplier` diretamente (não quebra outros mods/buffs).
- **Proteção contra chuva.** Em `ApplyHoodVisuals`, o servidor aplica `inst.components.moisture.waterproofnessmodifiers:SetModifier(inst, 0.70, "yuna_hood")` com o capuz levantado e a cabeça livre. Ao abaixar o capuz ou equipar um chapéu, `RemoveModifier(inst, "yuna_hood")` remove o bônus, e o torso volta à gola abaixada se o espaço do corpo estiver livre. Ao tirar o chapéu, o jogo reavalia a proteção.
- **Dieta.** O prefab registra `MEAT_eater` e `YUNA_HONEY_eater` na inicialização comum para o cliente reconhecer o comando de comer, sem `strongstomach`. O servidor usa `eater:SetDiet({ FOODTYPE.MEAT, "YUNA_HONEY" })`. O gancho `custom_stats_mod_fn` encadeia o modificador anterior, zera dano de vida da carne de monstro, multiplica a perda de sanidade da carne de monstro por `TUNING.YUNA_MONSTER_MEAT_SANITY_MULT` (`0.5`), zera a perda de sanidade de carne crua comum e aumenta os ganhos positivos (`+15%` em carne e `+25%` de cura em pratos de peixe). O gancho `oneatfn` mantém o callback anterior.
- **Anti-recursão em `onhitother`:** ao causar dano extra (como no combo de sangramento), use `health:DoDelta(...)` protegido por flag `player._yuna_proc_guard` para nunca gerar loops infinitos de eventos de combate.
- **Persistência (`OnSave`/`OnLoad`):** salve `yuna_hood_up`, `yuna_quad_up`, `yuna_mana` e `yuna_stamina`. No `OnLoad`, restaure `yuna_stamina` **antes** de `SetYunaQuadruped` (pois entrar em modo selvagem exige estamina mínima).

---

## 9. Ferramentas de Auditoria e Dicas de Ambiente (Windows / PowerShell 5.1)

- **Consultar código oficial do DST:** todos os scripts Lua do jogo ficam em:
  `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\data\databundles\scripts.zip`
  Podem ser lidos diretamente via Python `zipfile` sem extrair nada.
- **Mods de referência:**
  - Workshop: `C:\Program Files (x86)\Steam\steamapps\workshop\content\322330\` (ex.: `3027486043` = **芒伊木**).
  - Locais: `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\`.
- **PowerShell 5.1:** não use `&&` nem `||` — use `;` e verifique `$LASTEXITCODE`. Para scripts Python inline sem problemas de aspas, use here-string `@' ... '@ | python -`.
- **Sem `luac` no ambiente:** utilize validação léxica em Python (removendo strings/comentários, checando pilha de `()[]{}`, `if`/`function`/`for`/`while`/`do`/`repeat`/`until`/`end`) combinada com `tools/verify_mod.py` e checagem de paridade SHA-256 com a pasta da Steam.

## 10. Tocas, troncos e salas virtuais

- A ação de cena usa o componente `yuna_passage` e `jumpin_pre` para a aproximação e a previsão do cliente. O servidor valida a distância, o estado da entrada e a personagem novamente no fim do mergulho.
- `yuna_burrow_layout.lua` calcula as galerias a partir da posição da toca. O servidor pinta apenas células originalmente `IMPASSABLE`, isoladas de outros conjuntos de salas. O cliente recebe a semente pela saída e monta rochas, plantas e ninho sem criar recursos coletáveis.
- `rabbithole` usa `spawner`. A condição para mostrar o animal é `IsOccupied()`. A referência `child` sozinha também existe quando o coelho está pastando fora. `ReleaseChild()` pode criar um coelho ou disparar a rolagem do Rei Coelho. A visita retira o morador do limbo e mantém os eventos de captura e morte do próprio jogo.
- O marcador da saída precisa de `ignorewalkableplatformdrowning` durante a troca de piso. Ao pintar um vizinho antes do centro, o DST pode remover o marcador por queda no vazio e invalidar o lote de terreno ainda em uso.
- O retorno usa `GoHome` apenas para o mesmo morador vivo e solto. A sessão do jogador grava a posição externa. Após carregar o mundo, o marcador restaura os itens, o ocupante e o piso depois de `spawner:LoadPostPass`.
- Para testar, use uma toca vazia, uma ocupada, duas visitas simultâneas, uma captura, a remoção da entrada e um salvamento durante a visita. Confira também se a contagem de salas de `TheWorld.components.virtualroommanager` volta ao valor anterior.
- A partir da versão 1.9.1, `modworldgenmain.lua` registra `YUNA_BURROW` antes da criação das camadas do mapa. O piso é terreno caminhável com `isinvisibletile` e `nogroundoverlays`, sem definição para o minimapa. A partir da versão 1.9.3, `_yuna_den_exit` é uma referência de rede à saída exata. A visitante cria localmente o fundo preto, o piso e os adornos. Só a semente define a planta, e duas saídas com sementes iguais continuam independentes.
- Desde a versão 1.9.2, cada planta usa uma única imagem contínua. São 21 desenhos que o compilador gira e espelha para formar 144 plantas. `ANIM_ORIENTATION.OnGround` com rotação zero mantém os eixos da textura alinhados a X e Z. No teste com `GetSymbolPosition`, `OnGroundFixed` aplicou um giro de 45 graus. A saída clicável usa `rabbithole`, `rabbit_hole` e `idle` em `LAYER_WORLD_BACKGROUND`, acima do piso em `LAYER_BACKGROUND`.
- Execute `python tools/draw_yuna_burrow.py` para compilar os três bancos de desenho com uma textura por banco. Mantenha `bank_for` e `Layout.Make` em sincronia. O fundo ocupa 224 unidades de lado e as bordas do piso têm pelo menos 12 pixels transparentes. A prévia do gerador mostra somente o piso sobre o preto.
- Ao encerrar o foco da projeção, `FocalPoint:StopFocusSource` pode chamar `TheCamera:SetDefault()`. `RefreshView` mantém o limite local de 18 unidades pelo callback da câmera. Durante a visita, um observador de câmera cobre outras perdas de foco. `CloseView` remove o observador e restaura a distância, o controle e a velocidade de aproximação. Teste X duas vezes, tente afastar a câmera, saia e confira se o zoom da superfície voltou.
- Na borda da toca, `IsPassableAtPoint` pode aprovar um ponto que `GetTileAtPoint` identifica como `IMPASSABLE`. O gerador do DST escolhe corvo para terreno desconhecido. `Burrow.FilterBirdSpawns` verifica tanto o piso quanto o nome retornado por `GetVirtualRoomSetNameAtPoint` na origem e no destino, inclusive em pedidos diretos. Um bloqueio geral de `IMPASSABLE` afetaria outras áreas.
- Se uma ave selvagem chegar por outro caminho, `Burrow.ConfigureBird` interrompe a repetição de `glide` dentro da toca. `ClearFloor` trata a saída antes da primeira repetição. O DST marca a ave comum com `persists = false` durante o rastreamento e restaura o valor ao entrar no inventário. Confira também posse, vínculo, captura e o nome do estado `trapped`, que no `SGbird` não consta nas tags do próprio estado.
- Para reproduzir em um servidor de testes, force um corvo a descer a 6,5 unidades de distância do centro nos dois eixos de uma quina sem galeria. Verifique se ele desaparece antes de repetir o pouso, inclusive se a última visitante sair no mesmo instante. Teste um pouso normal e uma armadilha de pássaros na superfície enquanto a toca está aberta.
- O servidor indexa as margens do mapa na primeira visita. Antes de abrir outra sala confere a área, os limites e os objetos existentes. O limite de salas simultâneas depende do terreno e das vagas no gerenciador de salas virtuais, compartilhado com o jogo e demais mods. Visitar uma toca ocupada não usa outra vaga.

### 10.1. Clima e som por visitante

- A saída cria um `raindome` nativo antes de `SetPristine`. Só o servidor habilita o raio de 15 unidades e o `lightningblocker` depois de posicionar a sala. O teto cobre o morador e os objetos. Na travessia, `Environment.Shelter` adiciona ou remove a própria saída como fonte de `rainimmunity` sem esperar a próxima varredura. Preserve as outras fontes e o valor de umidade atual.
- `scripts/yuna_burrow_environment.lua` acompanha a vista da visitante local. Os emissores de precipitação pausam com `EmitterManager:Hibernate`. Na saída, acorde apenas os que o mod pausou. O observador local do domo fica suspenso para evitar o contorno da bolha, o efeito de lente e o som da barreira.
- A luz é reaplicada após a câmera e também no callback local de pós-atualização do ponto focal. Isso cobre os quadros em que o clima publica a luz externa depois da câmera. A transição aproveita o escurecimento do salto. A visão felina continua em `prefabs/yuna.lua`. Ao sair, a iluminação ambiente é recalculada com a fase e a visão atuais. Não modifique o relógio nem a iluminação de simulação no host.
- O componente `ambientsound` conta blocos intransponíveis como mar. `SetWavesEnabled(false)` impede o próximo cálculo, mas um loop já ativo também precisa ser silenciado. A mixagem local reduz `set_ambience/ambience` e um filtro passa-baixas em `set_ambience` abafa os trovões. A chuva mantém o ritmo do jogo. Use a mesma tabela em `pushdsp` e `popdsp`.
- Para conferir em multiplayer, alterne o host e um cliente como visitantes durante uma tempestade. Teste a mudança de fase, o retorno com **X**, uma segunda toca, morte, desconexão e remoção da entrada. Verifique o som e a umidade de quem ficou fora e a volta da visão felina ao sair de quatro à noite.

### 10.2. Ícone da visitante no mapa

A netvar `yuna.den_map_hidden` controla o ícone direto em todos os clientes, mesmo quando o cliente ainda desconhece a entidade da saída. No servidor, `maprevealable` remove os marcadores públicos e privados da visitante e guarda suas fontes de rastreamento. A transição oculta os ícones antes de mover Yuna para a sala e restaura a visibilidade depois de posicioná-la na superfície.

### 10.3. Volta do coelho fora da área ativa

No entardecer, a IA manda o coelho voltar para casa. O motor deixa de executar essa IA se o coelho estiver inativo por distância. Enquanto a sala está aberta, o servidor estima a caminhada com `homeseeker:GetHomeDirectTravelTime()` para o morador inativo próximo à entrada. Ao terminar, confere o dono, o estado do animal, o caminho direto e as armadilhas antes de chamar `spawner:GoHome()`. O evento de ocupação apresenta o mesmo coelho na sala. Coelhos ativos continuam usando a IA original.

### 10.4. Saída do coelho pela abertura

O gancho da IA em `rabbitbrain` deixa o pânico e a esquiva de curto alcance com o comportamento do DST. Quando há luz do dia e a entrada pode ser usada, `locomotor:GoToPoint()` traça o caminho até a abertura. A travessia exige que o coelho ainda pertença ao `spawner` original e esteja junto à saída. O mod move essa entidade para um ponto seguro na superfície e restaura a referência da casa. A travessia não chama `ReleaseChild()`.

### 10.5. Depósito da toupeira

`molehill` e `rabbithole` passam pelo mesmo alocador e pela mesma verificação de colisão de salas. `yuna_mole_burrow.lua` solta na sala as próprias entidades guardadas no inventário da toca. O marcador acompanha os itens ainda pertencentes ao depósito e perde a referência quando alguém recolhe um deles. Ao fechar ou carregar uma sala antiga, os itens restantes voltam ao inventário do montinho. Se a entrada foi destruída, a limpeza leva os itens ao chão da superfície.

### 10.6. Tronco oco do Catcoon

O tronco usa o mesmo alocador das tocas e pinta uma planta de sete ladrilhos. Execute `python tools/draw_catcoon_den.py` para recompilar a madeira, o musgo e as folhas nas quatro orientações. O teste de recursos compara as rotações do desenho com as da planta.

O `ChildSpawner` nativo guarda um contador quando o Catcoon está dentro. `yuna_catcoon_burrow.lua` consome essa vaga para mostrar o morador na sala e mantém o vínculo com o tronco. A visita mantém o mesmo morador nas travessias. O Catcoon começa a caminhar para a saída após o intervalo de liberação do tronco quando o filtro de chuva nativo permite. Se a IA estiver suspensa na superfície, o mod estima a volta quando o morador procura abrigo ou está com o inventário cheio e verifica o caminho até a borda do tronco. Ao fechar um tronco intacto, o sistema nativo volta a guardar o morador. O depósito usa as mesmas entidades reais da toca da toupeira.

O chamado à distância valida a dona pelo índice de vínculos do servidor. Se o residente estiver guardado, `Home.CallResident` usa o `ChildSpawner` no ponto do próprio tronco. Se a sala estiver aberta e o residente estiver materializado, ele atravessa a passagem por conta própria. A coleira mantém a entidade ativa antes da ordem, pois `locomotor:GoToPoint` não reinicia sozinho a física e o `stategraph` de uma entidade já suspensa por distância. O cochilo do componente `sleeper` continua disponível. Reutilize a saída da toca para preservar o morador, o inventário e a vaga do gerador.

`Combat:OnUpdate` chama `keeptargetfn` antes de limpar o alvo. O recuo pendente é confirmado em `droppedtarget`, depois de o componente limpar o alvo e antes da limpeza do registro do duelo. Agendar a limpeza e o início do recuo para o mesmo quadro permitia que o recuo perdesse a referência do alvo em algumas rodadas.

A entrada do tronco tem ação própria com prioridade superior à de `ACTIVATE` no botão direito. O DST oferece `ACTIVATE` nos dois botões do tronco e esconde a ação secundária quando ela é igual à primária. A ação `YUNA_ENTER_STUMP` mantém **Entrar no tronco** no botão direito e deixa **Vasculhar** no esquerdo.

### 10.7. Entrada de convidados

`YUNA_OPEN_DEN` usa o estado nativo de cavar e coloca uma tag replicada na entrada por 10 segundos. O seletor local escolhe essa ação com Shift, e o servidor revalida a ação recebida pelo clique remoto. O prazo é checado no início do salto. O estado de travessia usa os mesmos clipes do buraco de minhoca e mantém a permissão da pessoa que já iniciou o salto. O registro por jogador mantém a câmera, o mapa, a saída e o salvamento com a mesma proteção das visitas da Yuna.

### 10.8. Convites com atraso de rede

O servidor mantém o prazo de entrada e valida o personagem no início do salto. A saída continua disponível para quem já está na sala. O interesse e a identidade da sala chegam pela referência replicada `_yuna_den_exit`. O fundo, a iluminação e o áudio seguem essa referência no cliente local.

Em caso de desconexão, `GetSaveRecord` grava a posição na superfície para quem estava dentro. Os testes de convite simularam personagens em um servidor dedicado local. A entrega sob perda de pacotes induzida e a renderização em dois clientes gráficos ficaram pendentes de validação.

## Follow e Retreat experimentais por terra

A ordem de superfície chega ao servidor por `Companion.SurfaceOrder`. O módulo `scripts/yuna_catcoon_follow_route.lua` atende aos deslocamentos `follow`, `home` e `spawn` das ordens quando `CATCOON_LONG_FOLLOW = true`. A chave existente foi mantida. O deslocamento continua passando pelo `locomotor:GoToPoint`, e a entrada no tronco usa a ação normal `GOHOME`.

A busca local visita até 7.200 tiles. Evita cortar a quina de tiles com água. A alternativa usa as conexões de `TheWorld.topology.nodes` e as fronteiras de `ReconstructTopology`. No Retreat, cada segmento é conferido com raio nativo, amostras em terra e folga lateral. Os saltos para plataformas ficam desativados durante a ordem e são restaurados ao encerrar ou cancelar o deslocamento.

O estado do planejamento pertence à ordem atual, com um planejador ativo no servidor e no máximo três buscas por recuperação. Uma busca descobre até 512 regiões e produz até 256 pontos. A divisão de trabalho usa o tempo da simulação e a atualização da IA, sem varrer o mapa a cada quadro. Os caminhos ficam fora do save. A retomada após carregar usa a ordem gravada na coleira.

## Nome do Catcoon e dica do campo

Na versão 1.9.58, a coleira usa o componente nativo `named` no servidor. Cada cliente mostra o nome com `GetBasicDisplayName()` para respeitar o filtro de texto. O indicador de visibilidade é um `net_bool` registrado tanto no cliente quanto no servidor. O texto usa uma entidade local com `Label`, filha do Catcoon, sem símbolo preso à cabeça. O cliente espera a atualização de `namedirty` e `authordirty` e atualiza a etiqueta no próximo quadro. No host a atualização é direta.

O modelo `StandardSingleLineTextEntry` cria o campo e depois adiciona a dica. Ao abrir um campo com nome salvo, crie a entrada vazia, configure o limite e então chame `field.textbox:SetString(nome)`. Essa ordem faz o próprio `TextEdit` atualizar a visibilidade da dica. Para reproduzir, compare campo vazio, nome salvo, edição e reabertura.

O gerador `python -B tools/draw_yuna_catcoon_collar.py` desenha a coleira e o ícone do kit, compila os dois atlas de inventário e a animação da coleira no chão. Confira a [prévia](tools/sprites_catcoon/coleira.png).

## Créditos

Yuna é uma personagem de fã gratuita e não oficial, baseada nos esboços originais do criador. O desenvolvimento teve auxílio de IA no código, na arte procedural, na localização e nos testes.

- Modelo base da personagem e configuração do Spriter. [Extended Sample Character DST, de Dragon Wolf Leo](https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether)
- Inspiração para a movimentação no modo selvagem e a projeção espiritual. [MangEM (芒伊木), de Mem-芒伊木 e colaboradores](https://steamcommunity.com/sharedfiles/filedetails/?id=3027486043)
- Don't Starve Together e Don't Starve Mod Tools são da Klei Entertainment.

[Guia completo da personagem, controles e mecânicas](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE.md)
