# Guia Completo de Modding DST — Baseado no Mod *Yuna - The Nekomimi*

Este guia consolida tudo que foi descoberto, auditado nos scripts nativos do **Don't Starve Together** (`scripts.zip`), comparado com mods de referência (como **芒伊木** `3027486043`) e implementado na prática no mod **Yuna - The Nekomimi**.

---

## 1. Estrutura do Projeto & Pipeline de Sincronização

```text
E:\Gemini\DST Mods\Yuna\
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
│       ├── prefabs\                # yuna.lua, yuna_none.lua, yuna_spirit.lua, yuna_spirit_bell.lua e efeitos de meditação, emboscada e Blink
│       ├── widgets\                # yuna_mana_badge.lua, yuna_stamina_badge.lua, yuna_animal_health_badge.lua, yuna_action_bar.lua
│       ├── yuna_strings.lua        # Textos da Yuna em inglês e pt-BR
│       ├── speech_yuna.lua         # Falas e inspeções
│       ├── yuna_bell.lua           # Guizo, recarga, ressurreição e exaustão
│       ├── yuna_feral.lua          # Stategraph da corrida de 4 patas
│       ├── yuna_projection.lua     # Servidor: projeção, possessão, especiais, Blink e armadilhas
│       ├── yuna_skills.lua         # Servidor: rolamento, meditação, passivas de combate
│       └── yuna_spirit_controls.lua# Cliente: câmera, input, highlights, hoverer, banners
├── versoes\                        # Pacotes instaláveis da Yuna
└── tools\
    ├── art\                        # Folhas de arte das versões anteriores
    ├── generate_yuna_sprites.py    # Monta os desenhos procedurais e o SCML
    ├── build_quad_anims.py         # Compila yuna.zip usando buildanimation.py da Klei
    ├── dst_compiler.py             # Fallback/utilitário KTEX/BILD/ANIM + preview render
    └── verify_mod.py               # Valida arquivos obrigatórios, KTEX, XML, BILD e símbolos
```

Os comandos abaixo partem de `E:\Gemini\DST Mods\Yuna`. As ferramentas de arte usam o modelo compartilhado em `..\dummy_template`.

### Idiomas e ficha da personagem

A [ficha em português](FICHA_YUNA.md) e o [guia em inglês](YUNA_GUIDE.md) descrevem a versão 1.8.8. O menu inicial lê `locale` em `modinfo.lua`. Quando o mundo abre, `modmain.lua` lê `YUNA_LANGUAGE` e chama `L.SetLanguage` antes de carregar as falas e os componentes. Use `en` para inglês ou `pt_BR` para português brasileiro. O servidor define uma opção comum para que mensagens de combate e textos locais coincidam.

Inclua as duas traduções na mesma linha de `scripts/yuna_strings.lua`. Preserve os marcadores como `%s` e use chaves estáveis para ícones, estados e RPCs. Em português, `speech_yuna.lua` consulta o catálogo do próprio DST e dá prioridade às falas específicas da Yuna. A tabela global de idiomas do jogo permanece intacta.

Para testar os dois idiomas com Lua 5.1, execute na raiz do projeto:

```powershell
lua5.1 tools/test_yuna_balance.lua
lua5.1 -e "YUNA_TEST_PT=true" tools/test_yuna_balance.lua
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
| Troca no jogo | [yuna_skills.lua](yuna_nekomimi/scripts/yuna_skills.lua) e [yuna.lua](yuna_nekomimi/scripts/prefabs/yuna.lua) | Os dois clipes têm 25 quadros a 30 fps. Em `12 * FRAMES` (0,4 s), o servidor chama `SetYunaHood`. Com chapéu, montada, carregando peso ou meditando, a troca preserva a pose atual. |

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

## 4. Stategraphs Customizados (`wilson`, `wilson_client`, `wilsonghost`, `bird`)

```lua
AddStategraphState("wilson", Spirit.state)
AddStategraphState("wilson", Spirit.return_state)
AddStategraphState("wilson", Skills.dodge_state)
AddStategraphState("wilson", Skills.meditate_state)
AddStategraphState("wilson", Skills.hood_state)
AddStategraphState("wilsonghost", Spirit.ghost_state)
AddStategraphState("bird", Spirit.bird_fly_state)
```

- **Previsão do cliente:** para estados de ação controlada pelo servidor (rolamento, projeção, retorno), adicione `tags = { "busy", "pausepredict" }` ou `"nopredict"` e chame `inst.components.playercontroller:RemotePausePrediction()`.
- **I-frames seguros (rolamento / blink):** salve `was_invincible = health:IsInvincible()` ao entrar, ative `health:SetInvincible(true)` e **sempre** restaure no `onexit` (e ao soltar o animal possuído!) para nunca deixar uma entidade invencível permanentemente.
- **Limpeza garantida:** cancele tasks periódicas, remova FX parentados e restaure `Physics`/`locomotor` sempre no `onexit`.
- **Reaproveitar animações nativas:** `yuna_feral.lua` usa `run_monkey_loop` + `SetPredictedSixFaced()`, `yuna_projection.lua` usa `death2`/`death2_idle`/`corpse_revive` e `yuna_skills.lua` usa `jumpout` e `emote_pre_sit2`/`emote_loop_sit2`.

---

## 5. Sistema de Possessão, Combate de NPCs e Armadura

### Ciclo seguro de controle de um NPC
1. `target:StopBrain("yuna_possession")` + `target:ClearBufferedAction()` + `locomotor:Stop()`.
2. Salve e limpe `combat.targetfn` (`SetRetargetFunction(nil, nil)`), pois `combat` pode escolher alvos mesmo com o brain parado.
3. Salve e limpe `sleeper.sleeptestfn` (`SetSleepTest(nil)`) e acorde se não estiver em *deep sleep*.
4. Adicione tag `yuna_possessed` (e temporariamente `character` para inimigos manterem aggro).
5. Escute `onremove`, `enterlimbo`, `riderchanged`, `death` e `healthdelta`.
6. No `ReleaseAnimal`: reverta tudo (brain, retarget, sleeptest, tags, sprint, `AnimState:SetDeltaTimeMultiplier(1)`, task de i-frame de blink e `SyncAnimalHealth(player, nil, true)`).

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

Prefira prefabs leves de `VFXEffect` (padrão `cane_victorian_fx.lua`), usados em `yuna_meditate_fx.lua` (azul) e `yuna_ambush_fx.lua` (vermelho):
- Reutilizam assets nativos do jogo: `"fx/sparkle.tex"` + `"shaders/vfx_particle_add.ksh"`.
- **Nomes de envelopes devem ser únicos por prefab** (ex.: `"yuna_meditate_colourenvelope"`, `"yuna_ambush_colourenvelope"`).
- Retorno antecipado em servidor dedicado: `if TheNet:IsDedicated() then return inst end`.
- **Registrar o prefab** em 3 lugares: `PrefabFiles` em `modmain.lua`, tabela `prefabs` em `yuna.lua` e `required_files` em `tools/verify_mod.py`.
- Parentar na entidade (`fx.entity:SetParent(player.entity)`) e remover ao sair do estado ou em `onremove`.

---

## 8. Modificadores Seguros e Boas Práticas no DST

- **Dano multiplicador:** use `combat.externaldamagemultipliers:SetModifier(inst, 1.5, "yuna_quad_dmg")` em vez de sobrescrever `damagemultiplier` diretamente (não quebra outros mods/buffs).
- **Proteção contra chuva.** Em `ApplyHoodVisuals`, o servidor aplica `inst.components.moisture.waterproofnessmodifiers:SetModifier(inst, 0.70, "yuna_hood")` com o capuz levantado e a cabeça livre. Ao abaixar o capuz ou equipar um chapéu, `RemoveModifier(inst, "yuna_hood")` retira apenas o bônus do capuz. Ao tirar o chapéu, o jogo reavalia a proteção.
- **Dieta (`eater.custom_stats_mod_fn`):** sempre encadeie `old_custom_stats` se já existir; preserve `oneatfn` anterior.
- **Anti-recursão em `onhitother`:** ao causar dano extra (ex.: Caça Furtiva ou combo de sangramento), use `health:DoDelta(...)` protegido por flag `player._yuna_proc_guard` para nunca gerar loops infinitos de eventos de combate.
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
