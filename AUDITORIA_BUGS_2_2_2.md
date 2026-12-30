# Auditoria completa da Yuna `2.2.2-rc.2` → Correções na `2.2.2-rc.3`–`2.2.2-rc.10`

> **Versão auditada:** `2.2.2-rc.2` (`e149ee6`) — 49/49 arquivos Lua auditados por 5 agentes em **Gemini Helium (XHigh)** com verificação independente no código do mod e no `scripts.zip` original do DST (`768999`).
>
> **Versão atual:** `2.2.2-rc.10` — pacote [yuna_nekomimi-2.2.2-rc.10.zip](versoes/yuna_nekomimi-2.2.2-rc.10.zip) (`103/103` SHA-256, `7.046.964` bytes). *Ainda não copiado para a pasta de mods da Steam nem enviado para o GitHub.*

## Resumo de status

| Categoria | Total | Corrigidos (`rc.3`–`rc.6`) | Pendentes | Rejeitados |
| --- | ---: | ---: | ---: | ---: |
| Critical | 1 | 1 (`#1`) | 0 | 0 |
| Major | 5 | 5 (`#2`–`#6`) | 0 | 0 |
| Minor | 13 | 13 (`#7`–`#19`) | 0 | 0 |
| Comportamento intencional | 1 | 0 | 0 | 1 (`#R1`) |
| **Total** | **20** | **19** | **0** | **1** |

---

## 1. Critical e Majors corrigidos na `2.2.2-rc.3`

### `#1` [Critical] — `ClearFloor` podia prender itens/entidades/`wonkey` no vazio ao remover o último visitante da toca
- **Localização:** [yuna_burrow.lua](yuna_nekomimi/scripts/yuna_burrow.lua#L639-L652) e [yuna_burrow.lua](yuna_nekomimi/scripts/yuna_burrow.lua#L1057)
- **O que causava:** No DST (`entityscript.lua:1747-1749`), `EntityScript:Remove()` limpa `Ents[guid] = nil` antes de disparar `"onremove"`. Como o índice espacial C++ ainda continha a entidade, `TheSim:FindEntities` retornava uma tabela esparsa com buraco `nil`. O `ipairs` em `ClearFloor` parava nesse buraco, restaurava os tiles para `WORLD_TILES.IMPASSABLE` e deixava itens soltos ou sobreviventes (como o `wonkey` numa troca dentro da toca) presos no vazio a ~`900 u` da entrada.
- **Como foi corrigido:** Substituído `ipairs(...)` por iteração explícita `for i = 1, table.maxn(found) do`, ignorando posições `nil` e checando `ent:IsValid()` antes de mover o objeto ou entidade para `(exit.sx, exit.sz)`.
- **Compatibilidade com saves `2.2.1`:** Ajuste apenas no loop em tempo de execução; zero mudança em formato de save.
- **Validação no servidor dedicado (`T1`):**
  `T1 PASS rabbit(log=0.0u/t=7,w=0.0u/t=7) mole(loose=0.0u/t=7) wonkey_swap(d=0.0u/t=6)`

### `#2` [Major] — `CraftingMenuWidget:UpdateFilterButtons` descartava o retorno booleano
- **Localização:** [modmain.lua](yuna_nekomimi/modmain.lua#L380-L466)
- **O que causava:** `CraftingMenuWidget:UpdateFilterButtons()` no DST (`craftingmenu_widget.lua:57, 348-368`) retorna `rebuild_details_list` para avisar `Refresh()` quando precisa chamar `ApplyFilters()`. O wrapper descartava esse valor e sempre devolvia `nil`, deixando a grade de receitas desatualizada para todos os personagens ao alternar visibilidade de receitas.
- **Como foi corrigido:** Capturado `local rebuild = old_UpdateFilterButtons(widget, ...)` e devolvido `return rebuild` em todos os caminhos de saída (incluindo early returns para não-Yuna e quando o botão `CHARACTER` não existe).
- **Compatibilidade com saves `2.2.1`:** Ajuste apenas de UI no cliente; zero impacto em saves.
- **Validação:** Testes offline de `yuna` e `wilson` retornando `true`/`false` em `test_yuna_balance.lua` + carga limpa no servidor dedicado (`T2 PASS recipes_ok=true`).

### `#3` [Major] — Tag `"invisible"` e `IsVisible()` bloqueavam `worm` e ejetavam `grassgator` no `dive`
- **Localização:** [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L26), [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L305-L335) e [yuna_spirit_controls.lua](yuna_nekomimi/scripts/yuna_spirit_controls.lua#L20), [yuna_spirit_controls.lua](yuna_nekomimi/scripts/yuna_spirit_controls.lua#L51-L52)
- **O que causava:** O `StateGraphInstance` sincroniza a tag `"invisible"` na entidade. Isso impedia possuir `worm` em `idle`, ejetava a Yuna ao voltar para `idle` (inutilizando o especial `lure`) e ejetava a Yuna do `grassgator` aos `1,1 s` do `dive` (quando `SGgrassgator.lua:374, 390, 398` adiciona `"invisible"` e chama `Hide()`).
- **Como foi corrigido:** Removida `"invisible"` de `EXCLUDED`/`EXCLUDED_TAGS` com guarda explícita: `ClassifyModCreature` continua ignorando NPCs de mods invisíveis; `IsAnimal` e `IsClientAnimal` aceitam apenas `worm` (fora de `birchnutdrake`, `spat` e `worm_boss`) ou o próprio hospedeiro possuído em estado com tag `"diving"` (tolerando `not IsVisible()` apenas durante o mergulho).
- **Compatibilidade com saves `2.2.1`:** Ajuste apenas na elegibilidade em runtime; zero impacto em saves.
- **Validação no servidor dedicado (`T3`):**
  `T3 PASS drake_blocked=true worm_idle=true worm_lure_sg=lure_enter gg_dive(invis=true,hidden=true,still=true,sg=dive_loop)`

### `#4` [Major] — `Home.CatDied` não limpava `bond.collar.shelter` (nem `called`, `#14`)
- **Localização:** [yuna_catcoon_home.lua](yuna_nekomimi/scripts/yuna_catcoon_home.lua#L625-L629) e [yuna_catcoon_companion.lua](yuna_nekomimi/scripts/yuna_catcoon_companion.lua#L356-L364)
- **O que causava:** Quando um Catcoon sem toca mandado ao portal (`shelter = true`) morria, ganhava casa com o Kit e renascia, `bond.collar.shelter` seguia `true` sem coordenadas `x`/`z`. O nó `Walk to the owner or shelter` ficava rodando `locomotor:Stop()` todo tick e bloqueava `MayFollow`, combate, resgate e `Recuar`. Também deixava `called = true` ativo (Minor `#14`), fazendo o Catcoon sair em `2×` ao renascer mesmo com confiança `<= 60`.
- **Como foi corrigido:** `Home.CatDied` agora limpa `bond.collar.shelter = nil` e `bond.collar.called = nil`. Em `Companion.Refresh`, caso um save antigo tenha `profile.shelter == true` sem `x`/`z`, a flag órfã é curada automaticamente para `nil` sem mexer em ordens de abrigo válidas.
- **Compatibilidade com saves `2.2.1`:** Cura automática de saves `2.2.1` já afetados por `shelter` órfão, preservando nível, XP, confiança e nome.
- **Validação no servidor dedicado (`T4`):**
  `T4 PASS catdied_cleared=true orphan_221_healed=true`

### `#5` [Major] — `FindBell` devolvia o Guizo vazio equipado antes de checar outros Guizos (ajustado na `2.2.2-rc.4` para exigir slot equipado)
- **Localização:** [yuna_bell.lua](yuna_nekomimi/scripts/yuna_bell.lua#L21-L72) e [yuna_strings.lua](yuna_nekomimi/scripts/yuna_strings.lua#L227)
- **O que causava:** Na `2.2.2-rc.2`, `FindBell` misturava slot equipado e bolsos — se Yuna estivesse com um Guizo vazio equipado e outro carregado no bolso, retornava o vazio imediatamente. Na `2.2.2-rc.3` passou a priorizar o carregado do bolso, mas na revisão de design optou-se por exigir o Guizo **sempre equipado no slot próprio** para dar sentido real ao slot exclusivo.
- **Como foi corrigido (`2.2.2-rc.4`):** Separado `FindBell` em `FindEquippedBell` (usado por `Bell.CanCharge` e `Bell.TryReturn`) e `FindAnyBell` (usado por `Bell.CraftLimit`, `Bell.Load` e `Bell.EquipFromInventory`). `SyncInventory` marca `EMPTY` quando há Guizo só nos bolsos para continuar bloqueando craft duplicado sem ativar reviver automático. Mensagem `need_bell` atualizada em EN/PT-BR para pedir o Guizo equipado.
- **Compatibilidade com saves `2.2.1`:** Sem mudança no formato de save; saves antigos com o Guizo carregado no bolso precisam apenas equipá-lo no slot próprio.
- **Validação no servidor dedicado (`T5`):**
  `T5 PASS equipped_only(pocket_ignored=true,craft_blocked=true,cancharge_eq=true,revived_eq=true)`

### `#6` [Major] — Troca `yuna → wonkey → yuna` zerava exaustão, `_yuna_death_id`, mana, estamina, capuz, recarga de bola de pelo e slot do Guizo
- **Localização:** [yuna_bell.lua](yuna_nekomimi/scripts/yuna_bell.lua#L206-L263), [yuna.lua](yuna_nekomimi/scripts/prefabs/yuna.lua#L780-L817) e [modmain.lua](yuna_nekomimi/modmain.lua#L277-L344)
- **O que causava:** `SeamlessPlayerSwapper` (`seamlessplayerswapper.lua:61-65`) usa `SaveForReroll()` em vez de `OnSave()`. Apenas o XP do Catcoon era preservado na troca; virar Wonkey e voltar zerava a penalidade/cooldown de 5 min da emergência, `_yuna_death_id` (em fantasma), mana, estamina, capuz, `hairball_ready_at` e deixava o Guizo desequipado.
- **Como foi corrigido:** Adicionados `Bell.GetRemaining`, `Bell.RestoreSwapState`, `Bell.EquipFromInventory`, os métodos `_yuna_capture_swap` / `_yuna_restore_swap` em `yuna.lua` e o hook `AttachYunaSwapState` em `modmain.lua` com persistência em `wonkey.OnSave`/`OnLoad` (`data.yuna_swap_state`, descontando tempo decorrido).
  - **Achado extra durante a validação ao vivo no dedicado:** o primeiro `T6` pegou uso de `tonumber` sem `GLOBAL.` em `modmain.lua` (que não existe no sandbox de `modmain` do DST); corrigido imediatamente para `GLOBAL.tonumber`.
- **Compatibilidade com saves `2.2.1`:** Saves `2.2.1` de `yuna` não mudam; saves `2.2.1` de `wonkey` (sem `data.yuna_swap_state`) voltam para `yuna` normalmente sem erro.
- **Validação no servidor dedicado (`T6`):**
  `T6 PASS exh=300.0 maxhp=15.0 hb=60.0 mana=12 stam=34 hood=true ghost_death_id=true bell_eq=true compat_221=true`

---

## 2. Minors da auditoria (`#7`–`#19`)

| # | Status | Local | Resumo do problema |
| ---: | --- | --- | --- |
| **7** | **Corrigido (`2.2.2-rc.5`)** | [modmain.lua](yuna_nekomimi/modmain.lua#L874-L883) | `toggle_quadruped` RPC agora bloqueia quando `player._yuna_meditating`, `player._yuna_ritual ~= nil` ou `sg:HasStateTag("yuna_meditating")`. `Skills.ToggleMeditate` continua chamando `SetYunaQuadruped(false)` ao entrar na meditação. Sem impacto em saves `2.2.1`. Validado ao vivo (`M7 PASS med_blocked=true ritual_blocked=true idle_toggled=true`). |
| **8** | **Corrigido (`2.2.2-rc.5`)** | [yuna_stamina_badge.lua](yuna_nekomimi/scripts/widgets/yuna_stamina_badge.lua#L59) | Adicionado `and rate <= 4` na condição de aviso vermelho (igual ao `yuna_mana_badge.lua:135`). Regeneração rápida (`rate == 5`) não pisca mais vermelho; drenagem (`rate == 2..4`) segue avisando em `<= 20%`. Sem impacto em saves `2.2.1`. Validado ao vivo (`M8 PASS rate5_no_warn=true drain_rates_2_3_4_warn=true`). |
| **9** | **Corrigido (`2.2.2-rc.5`)** | [speech_yuna.lua](yuna_nekomimi/scripts/speech_yuna.lua#L62) | Adicionado `speech.DESCRIBE.PONDFISH = L.inspect_fish` logo abaixo de `DESCRIBE.FISH`. Os 2 `pondfish` iniciais agora usam a fala da Yuna em EN e PT-BR. Sem impacto em saves `2.2.1`. Validado ao vivo (`M9_EN` / `M9_PT PASS`). |
| **10** | **Corrigido (`2.2.2-rc.5`)** | [yuna_strings.lua](yuna_nekomimi/scripts/yuna_strings.lua#L81-L82), [modmain.lua](yuna_nekomimi/modmain.lua#L361-L362) | Adicionadas chaves `collar_inspect` e `collar_inspect_yuna` (EN/PT-BR) e registradas em `STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_CATCOON_COLLAR` e `STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_CATCOON_COLLAR`. Sem impacto em saves `2.2.1`. Validado ao vivo (`M10_EN` / `M10_PT PASS`). |
| **11** | **Corrigido (`2.2.2-rc.5`)** | [yuna_hud_drag.lua](yuna_nekomimi/scripts/widgets/yuna_hud_drag.lua#L188), [yuna_hud_drag.lua](yuna_nekomimi/scripts/widgets/yuna_hud_drag.lua#L227) | `widget._yuna_last_rmb = nil` agora é limpo ao ultrapassar `DRAG_THRESHOLD` em `move_handler` e ao finalizar em `StopDrag(commit)` com `commit.moved`. Arrasto rápido (`< 0,35 s`) + RMB não reseta mais a posição; duplo clique parado continua resetando. Sem impacto em saves `2.2.1`. Validado ao vivo (`M11 PASS quick_drag_no_reset=true double_rmb_reset=true`). |
| **12** | **Corrigido (`2.2.2-rc.5`)** | [modmain.lua](yuna_nekomimi/modmain.lua#L105-L118) | Resolvedor de colisão agora ajusta `KEY_HOOD_NAME` contra `KEY_QUADRUPED_NAME` (preservando `NONE`) antes de resolver `spirit_key`, `dodge_key` e `meditate_key`, e expõe `TUNING.YUNA_QUADRUPED_KEY` / `TUNING.YUNA_HOOD_KEY`. Sem impacto em saves `2.2.1`. Validado ao vivo (`M12_EN PASS quad=KEY_H hood=KEY_C ...`, `M12_PT PASS hood=NONE`). |
| **13** | **Corrigido (`2.2.2-rc.6`)** | [yuna.lua](yuna_nekomimi/scripts/prefabs/yuna.lua#L279-L298), [yuna.lua](yuna_nekomimi/scripts/prefabs/yuna.lua#L566-L569) | `SetYunaQuadruped` recebeu `from_load` (passado como `false, true` em `OnLoad`). Recarregar save feral com `0 < estamina < 15` mantém a postura feral sem fala; com `0` fica bípede em silêncio; o toggle manual segue exigindo `>= 15` com aviso `need_stamina`. Sem impacto no formato de save `2.2.1`. Validado ao vivo (`M13 PASS load_8_feral_silent=true load_0_biped_silent=true manual_8_blocked=true`). |
| **14** | **Corrigido (`2.2.2-rc.3`)** | `scripts/yuna_catcoon_home.lua:628` | `Home.CatDied` não limpava `bond.collar.called`, disparando `Follow` em `2×` ao renascer mesmo com confiança `<= 60`. Resolvido junto com `#4`. |
| **15** | **Corrigido (`2.2.2-rc.6`)** | [yuna_burrow.lua](yuna_nekomimi/scripts/yuna_burrow.lua#L1070-L1074) | `IsEntrance` agora rejeita entradas com a tag `"fire"`, removendo as ações de entrar/abrir em `catcoonden` pegando fogo (em vez de oferecer na UI e o servidor recusar). Sem impacto em saves `2.2.1`. Validado ao vivo (`M15 PASS fire_blocks_collect=true fire_blocks_start=true extinguish_restores=true`). |
| **16** | **Corrigido (`2.2.2-rc.6`)** | [yuna_catcoon_companion.lua](yuna_nekomimi/scripts/yuna_catcoon_companion.lua#L631-L639) | Ordenar `follow` com a Yuna dentro do tronco (`den.visitors[player]`) agora define `cat._yuna_den_follow = player`, fazendo `CatcoonBurrow.CanLeave` retornar `false` em tempo seco até a Yuna sair (e então saindo junto com ela). Sem impacto em saves `2.2.1`. Validado ao vivo (`M16 PASS den_follow_set=true stayed_inside=true exited_together=true dist=1.5u`). |
| **17** | **Corrigido (`2.2.2-rc.6`)** | [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L2164-L2172) | `BlinkAnimal` agora consulta `amphibiouscreature.in_water` quando o componente existe (`shark`, `squid`, `grassgator` etc.): em terra aceita tiles passáveis e no mar exige oceano; criaturas puramente aquáticas (`gnarwail`, `oceanfish`) seguem exigindo oceano. Sem impacto em saves `2.2.1`. Validado ao vivo (`M17 PASS shark_land_ocean=true squid_land_ocean=true`). |
| **18** | **Corrigido (`2.2.2-rc.6`)** | [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L2174-L2189) | `BlinkAnimal` agora valida `IsTeleportingPermittedFromPointToPoint` (em todos os domínios) e `not map:IsGroundTargetBlocked(Vector3(x, 0, z))` em terra (igual a `BlinkBody`). Sem impacto em saves `2.2.1`. Validado ao vivo (`M18 PASS ground_blocked_respected=true teleport_perm_respected=true`). |
| **19** | **Corrigido (`2.2.2-rc.6`)** | [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L2036-L2049) | Pousar pássaro possuído (`Espaço` em `yuna_bird_fly`) agora exige `IsPassableAtPoint` (terra/barco) ou `floater ~= nil` + `IsOceanAtPoint` (oceano para `puffin`), impedindo `crow`/similares de pousar na água e qualquer pássaro de pousar no vazio. Sem impacto em saves `2.2.1`. Validado ao vivo (`M19 PASS crow_ocean_blocked=true crow_land_ok=true puffin_ocean_ok=true`). |

---

## 3. Rejeitado (falso positivo)

- **`#R1` — Catcoon atacar animal possuído pela Yuna em `Hunt`:** comportamento solicitado explicitamente pelo usuário e implementado de forma intencional na `2.2.2-rc.2` (`NearOwnerOrHost`). Mantido sem alteração.

---

## 4. Resumo da validação da `2.2.2-rc.7`

- **Polimentos extras na `2.2.2-rc.7`:**
  - **Puffin água ↔ terra:** adicionado `SyncBirdFloater` em [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L1204-L1216), chamado durante `DriveAnimal` (`hop`/`idle`) e após `Spirit.BlinkAnimal`, permitindo também Blink entre água e terra para pássaros com `floater`.
  - **Tubarão (`shark`) em terra — Opção 1:** adicionado `IsLandShark(animal)` em [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua#L759-L764). Como o banco `shark` em terra não tem animações `walk`/`run`, WASD agora apenas gira o tubarão em `idle` (sem sumir), `Espaço` permite pular (`leap`) sem alvo para voltar ao mar, e `BlinkAnimal` aceita entrar na água acionando `OnEnterOcean()`.
- **Offline:** `verify_mod.py` OK, `git -c core.whitespace=cr-at-eol diff --check` OK, `run_checks.py` `ALL_LUA_TESTS_OK` (`LUA51_SYNTAX: 49/49`, `STRINGS_MESSAGES: 206`, `STRINGS_ACTIONS: 39`, `STRINGS_PARITY: 206/206`, `test_yuna_follow_route.lua` e `test_yuna_balance.lua` em `en`/`pt_BR`).
- **Servidor dedicado DST (`11015/27035/8785`, `small-master-save`, `0` erros Lua):**
  - `verify_rc7_dedicated.py`: `RC7_ALL_PASS` (`STEP1`–`STEP4` Puffin real + `STEP5` Tubarão em terra `idle_turn=true,space_leap=true,blink_to_ocean=true`).
  - `verify_rc6_dedicated.py`: `RC6_ALL_PASS` (`M13`, `M15`, `M16`, `M17`, `M18`, `M19`).
  - `verify_rc3_dedicated.py` (`rc.6`): `RC3_ALL_PASS` (`T1`–`T6`).
  - `verify_rc5_dedicated.py` (`rc.6`): `RC5_EN_ALL_PASS`, `RC5_PT_ALL_PASS`, `RC5_DEDICATED_OK`.
- **Pacote e instalação:** [versoes/yuna_nekomimi-2.2.2-rc.7.zip](versoes/yuna_nekomimi-2.2.2-rc.7.zip) (`103/103` SHA-256, `7.045.395` bytes) e cópia espelhada em `mods\yuna_nekomimi` do Steam (`103/103` SHA-256).
- **Processos DST restantes:** `0`.

---

## 5. Polimentos pós-auditoria (`2.2.2-rc.7` e `2.2.2-rc.8`)

Não fazem parte dos 19 bugs da auditoria; vieram de relatos de jogo e seguem a regra de subir a versão a cada alteração.

| Versão | Tema | Resumo | Validação |
| --- | --- | --- | --- |
| `rc.7` | Puffin água ↔ terra | `SyncBirdFloater` em [yuna_projection.lua](yuna_nekomimi/scripts/yuna_projection.lua) alterna `puffin_water`/`puffin` ao andar ou dar Blink entre oceano e terra. | `RC7_STEP1`–`STEP4` no dedicado. |
| `rc.7` | Tubarão (`shark`) invisível em terra | O banco de terra não tem `walk`/`run`; WASD agora só gira em `idle`, `Espaço` dá `leap` sem alvo e Blink volta ao mar (`OnEnterOcean`). | `RC7_STEP5` no dedicado. |
| `rc.8` | HUD preso sob o relógio | Comando `/yunahud reset`, tecla opcional `KEY_HUD_RESET` (desativada por padrão) e trava que recusa soltar widgets sobre o relógio ([yuna_hud_drag.lua](yuna_nekomimi/scripts/widgets/yuna_hud_drag.lua), [modmain.lua](yuna_nekomimi/modmain.lua), [modinfo.lua](yuna_nekomimi/modinfo.lua)). `GetViewport` passou a usar `pcall` em `GetHUDScale`. | Testes offline; `M11` e `RC5` no dedicado após o `pcall`. |
| `rc.9` | Borda restritiva do relógio muito larga | Substituída a caixa `80 + 36 = 116` por raio circular `CLOCK_RADIUS = 54` cobrindo apenas `controls.clock` e `controls.seasonclock` ([yuna_hud_drag.lua](yuna_nekomimi/scripts/widgets/yuna_hud_drag.lua)). | Substituído na `rc.10` por `MoveToFront` sem restrição de zona. |
| `rc.10` | Medidores atrás dos relógios / remoção de `/yunahud` | Removida a borda restritiva e adicionado `BringToFront` (`MoveToFront` no badge e em `statusdisplays`); removido o comando `/yunahud reset` e `hud_reset_desc`, mantendo `KEY_HUD_RESET` e duplo clique direito. | Testes offline (`ALL_LUA_TESTS_OK`, `STRINGS_PARITY: 207/207`) e `RC5_DEDICATED_OK` (`M11 PASS`). |
| `rc.11` | Recuo automático em rota longa e invisibilidade em `yuna_feral_run` | `Flee()` automático agora inicia `StartTravel(cat, "home", owner)` com `CATCOON_LONG_FOLLOW` na superfície (e `StopRetreat()` cancela `"home"`). `yuna_feral_run` passou de `(192, 5, 48)` para `(200, 5, 50)` (`0xFF`, incluindo `FACING_DOWN` e `FACING_UP`) em `anim.bin` (`2` bytes alterados; `atlas-0.tex`, `atlas-1.tex` e `build.bin` preservados), `tools/yuna_feral.py`, `tools/build_quad_anims.py` e `tools/verify_mod.py`. Pacote `versoes/yuna_nekomimi-2.2.2-rc.11.zip` (`103/103` SHA-256, `7.046.954` bytes) e `yuna_nekomimi_public` sincronizado (`103/103`). | `verify_mod.py` OK, `diff --check` limpo, `run_checks.py` `ALL_LUA_TESTS_OK` (`en`/`pt_BR`), `RC11_ALL_PASS` no dedicado (`0` processos DST restantes). |
| `rc.12` | Padrões `medium` e `KEY_F7` + limpezas de `hiss`/`death` | `CATCOON_LONG_FOLLOW` passou a vir em `"medium"` e `KEY_HUD_RESET` em `"KEY_F7"` por padrão (inclusive para configs `2.2.1` sem essas chaves; `OFF`/`NONE` explícitos continuam respeitados). Em `yuna_catcoon_companion.lua`, `StartTravel()` agora limpa `cat.hiss = false` ao interromper `"hiss"` e o handler de `death` zera `inst._yuna_travel = nil` após cancelar a rota. Pacote `versoes/yuna_nekomimi-2.2.2-rc.12.zip` (`103/103` SHA-256, `7.046.989` bytes) e `yuna_nekomimi_public` sincronizado (`103/103`). | `verify_mod.py` OK, `diff --check` limpo, `run_checks.py` `ALL_LUA_TESTS_OK` (`en`/`pt_BR`, `49/49` sintaxe, `207/207` paridade), `RC12_ALL_PASS` no dedicado com `configuration_options={}` (`0` processos DST restantes). |
| `2.2.2` | Lançamento consolidado (`rc.1`–`rc.12`) | Versão consolidada para `2.2.2` em `modinfo.lua`, `test_yuna_balance.lua` e `CHANGELOG_YUNA.md`. Pacote `versoes/yuna_nekomimi-2.2.2.zip` (`103/103` SHA-256, `7.046.983` bytes) e `yuna_nekomimi_public` sincronizado (`103/103`). | `verify_mod.py` OK, `diff --check` limpo, `run_checks.py` `ALL_LUA_TESTS_OK` (`en`/`pt_BR`), `RC12_ALL_PASS` no dedicado com `configuration_options={}` (`0` processos DST restantes). |

**Limitações conhecidas da `rc.8`:**
- A trava do relógio usa uma caixa estimada (80 + 36 unidades de HUD); o reset por comando ou tecla é o caminho de recuperação garantido.
- O reset e a trava foram testados só com simulação; o servidor dedicado não tem HUD, então falta conferir no jogo.
- Saves antigos com widget já preso sob o relógio se recuperam com `/yunahud reset`; não há correção automática ao carregar.

**Resultado da `rc.8`:**
- **Offline:** `verify_mod.py` OK, `git diff --check` limpo, `run_checks.py` `ALL_LUA_TESTS_OK` (`STRINGS_PARITY: 208/208`).
- **Dedicado:** `RC7_ALL_PASS` e `RC5_DEDICATED_OK` com o código da `rc.8`.
- **Pacote:** [versoes/yuna_nekomimi-2.2.2-rc.8.zip](versoes/yuna_nekomimi-2.2.2-rc.8.zip) (`103/103` SHA-256, `7.047.466` bytes), com cópia espelhada na pasta de mods da Steam.
