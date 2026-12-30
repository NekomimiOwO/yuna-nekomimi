# Histórico de mudanças de Yuna - Gata Espiritual

> **Resumo:** Registro completo de todas as correções, melhorias, mecânicas novas, controles e ajustes visuais implementados no mod **Yuna - Gata Espiritual** (`yuna_nekomimi`).
>
> **Código do mod** — [yuna_nekomimi](yuna_nekomimi/)
> **Instalação** — `Don't Starve Together/mods/yuna_nekomimi`
> **Pacote atual** — [Yuna 2.2.3](versoes/yuna_nekomimi-2.2.3.zip)
>
> **Validação** — 103 arquivos de execução, 49 scripts Lua e 247 textos em cada idioma.

---

## Em desenvolvimento

- **HUD arrastável:** o HUD ajusta os indicadores e os botões do Catcoon aos limites da tela ao restaurar posições, mudar a resolução ou alterar a escala. As coordenadas salvas voltam a ser usadas quando couberem na tela.

## 2.2.3 — Interface no idioma de cada jogador, falas do servidor e chinês simplificado

- **Interface por jogador.** Quando o anfitrião escolhe um idioma manual na Yuna, o menu de configuração muda ao aplicar e a interface em jogo usa esse idioma ao abrir o mundo. Para convidados, o HUD, o guia, as ações e a legenda da casa do Catcoon seguem o idioma do próprio DST. No Automático, a interface do anfitrião também segue o jogo. Idiomas sem tradução usam inglês.
- **Anfitrião com cavernas (`modmain.lua`):** ao hospedar localmente com cavernas ativadas (inclusive singleplayer), o cliente do anfitrião lê primeiro `GetModConfigData("YUNA_LANGUAGE")` (opção replicada pelo servidor em `temp_config_options`), usando `get_local_config = true` apenas como fallback quando vier `nil`. Corrige botões rápidos, livro guia, painel da coleira, nomes de itens/receitas e legenda da casa ficando em inglês enquanto as falas saíam em chinês/português.
- **Falas do servidor.** A opção **Idioma** também define as falas compartilhadas, incluindo inspeções e chamados do Catcoon. A chave `YUNA_LANGUAGE` e as escolhas manuais salvas continuam válidas.
- **Automático na superfície e nas cavernas.** Ao hospedar pelo jogo, as falas acompanham o idioma do anfitrião mesmo com as cavernas ativadas. Em um dedicado independente, os dois servidores usam `cluster_language` na seção `[NETWORK]` do `cluster.ini`. Se o idioma estiver ausente ou não tiver tradução, as falas usam inglês.
- **Revisão e layout do chinês (`yuna_strings.lua`).** A tradução usa `鼹鼠丘` para a toca de toupeira e `剩余命数` para distinguir as vidas espirituais restantes da saúde do Catcoon. A descrição esclarece que os pratos de peixe curam 25% a mais. O guia explica melhor a brincadeira de buscar a bolinha, o custo de mana da possessão com confiança máxima, o recuo e o resgate automático, e recebeu quebras de linha manuais com recuo nas páginas 1, 4 e 5 (`guide_p1_body`, `guide_p4_body`, `guide_p5_body`) para eliminar `•` órfãos no word-wrap do DST.
- **Compatibilidade com saves.** O mesmo mundo da 2.2.2 foi reaberto no dedicado da 2.2.3 com a opção ausente, em Automático e nos três idiomas manuais. As falas do capuz, do guizo e da inspeção da casa foram verificadas em cada caso. O nome Pudim e as sete vidas permaneceram salvos. As simulações de cliente conferiram o HUD, a coleira, o guia e as legendas com e sem nome.
- **Teste com os dois servidores conectados.** A superfície e as cavernas reproduziram as falas do capuz e do guizo no mesmo idioma em cinco cenários. O Automático escolheu chinês ou português conforme o mundo e usou inglês com francês ou sem idioma configurado. Uma escolha manual de inglês prevaleceu no mundo chinês.
- **Textos internos (`yuna_strings.lua`):** adicionada a 3ª coluna (`zh`) em todas as `207` entradas de `messages` e `40` entradas de `actions` (incluindo as 5 páginas do guia ilustrado do Catcoon), mantendo EN e PT-BR intactos e ampliando `L.SetLanguage()` para `"zh"`, `"zh_CN"`, `"zh-cn"`, `"zhr"` e `"chs"`.
- **Metadados e configurações (`modinfo.lua`):** adicionada a opção `简体中文` (`"zh"`) em `YUNA_LANGUAGE`, detecção automática de locales chineses do DST, tradução do título (`Yuna - 猫娘`), descrição e todas as opções/dicas com `yuna_menu_text` estruturado (evitando colisão entre opções que compartilham o texto `关闭`).
- **Menu do anfitrião.** Aplicar um idioma volta a traduzir os rótulos, as dicas e a descrição da Yuna. Voltar para Automático restaura o idioma do DST.
- **Falas de inspeção (`speech_yuna.lua`):** carregamento do `.po` oficial de chinês simplificado do DST (`LANGUAGE.CHINESE_S` / `chinese_s.po`, reaproveitando `LanguageTranslator` para `zh`/`zhr`) mantendo todas as falas próprias da Yuna.
- **Testes (`test_yuna_balance.lua`):** adicionada cobertura `YUNA_TEST_ZH` para `modinfo.lua`, `modservercreationmain.lua`, `yuna_strings.lua` e `speech_yuna.lua`. Guia de revisão externa criado em [REVISAO_TRADUCAO_ZH_CN.md](REVISAO_TRADUCAO_ZH_CN.md).

---

## 2.2.2 — Lançamento consolidado (inclui `rc.1`–`rc.12`)

- **Rotas longas do Catcoon:** opção `CATCOON_LONG_FOLLOW` com padrão **`medium`** (Opções: `OFF` / `Leve` / `Médio` / `Alto`, inclusive em upgrades `2.2.1`), cobrindo Seguir, Recuar manual, Ir para casa e recuo automático de combate (incluindo quando a Yuna morre durante a luta).
- **Catcoon e coleira:** carinho de outros jogadores sem alterar Trust (limite diário compartilhado), painel da coleira permanece aberto ao trocar postura, fim do ping-pong Follow+Hunt em presas e bloqueio de ida nativa ao tronco por chuva/inventário cheio fora de Livre.
- **Guizo Espiritual e Wonkey:** recarga e reviver exigem o guizo equipado no slot próprio; troca Yuna → Wonkey → Yuna preserva exaustão, mana, estamina, capuz, recarga de bola de pelo, morte e guizo equipado.
- **Projeção espiritual e criaturas:** correções em worm/grassgator, Blink de anfíbios, permissões/bloqueios de teleporte, pouso seguro de pássaros, transição água ↔ terra do Puffin e recuperação do Tubarão em terra.
- **Tocas e HUD:** limpeza de tocas ao sair/trocar personagem, bloqueio de entrada em tocas em chamas, animação de crafting ao abrir toca para visitantes, medidores arrastáveis na camada frontal acima dos relógios e atalho de reset **`F7`** por padrão.
- **Outros ajustes:** correção da invisibilidade de `yuna_feral_run` em rollback 4-faced (`(200, 5, 50)` = `0xFF`), limpeza de `cat.hiss` em `StartTravel` e `_yuna_travel` em `death`, além dos 19 bugs da auditoria `2.2.2`.

---

## 2.2.2-rc.12 — Padrões `medium` nas rotas longas e `F7` no reset do HUD (pré-lançamento 2.2.2)

- **Rotas longas do Catcoon (`modinfo.lua`, `modmain.lua`):** opção `CATCOON_LONG_FOLLOW` agora vem em **`medium`** por padrão (inclusive ao atualizar saves/configs `2.2.1` sem essa chave). Quem quiser desativar ainda pode escolher `OFF` manualmente.
- **Tecla de reset do HUD (`modinfo.lua`, `modmain.lua`):** opção `KEY_HUD_RESET` agora vem em **`KEY_F7`** por padrão (inclusive ao atualizar configs `2.2.1` sem essa chave). Quem quiser desativar ainda pode escolher `Desativado` (`NONE`).
- **Correção no recuo (`yuna_catcoon_companion.lua`):** `StartTravel()` agora limpa `cat.hiss = false` ao interromper `"hiss"` (evitando que `Flee()` pulasse a limpeza após `StartTravel()`) e o handler de `death` também zera `inst._yuna_travel = nil` após cancelar a rota.

---

## 2.2.2-rc.11 — Recuo automático em rota longa e visibilidade da corrida feral (pré-lançamento 2.2.2)

- **Recuo automático do Catcoon (`yuna_catcoon_companion.lua`):** quando `CATCOON_LONG_FOLLOW` está ativo na superfície e o tronco é válido, `Flee()` automático (como quando a Yuna morre durante a luta) agora inicia `StartTravel(cat, "home", owner)` para usar `StepRetreatRoute`/`FollowRoute` igual ao recuo manual. `StopRetreat()` agora cancela viagens `"home"` pendentes ao voltar ao combate ou trocar de ordem.
- **Máscaras de direção de `yuna_feral_run` (`anim/yuna.zip`, `tools/yuna_feral.py`, `tools/build_quad_anims.py`, `tools/verify_mod.py`):** adicionados os bits `FACING_DOWN` (`8`) e `FACING_UP` (`2`) às máscaras de direção da corrida feral (`(192, 5, 48)` → `(200, 5, 50)`, cobrindo `0xFF`), corrigindo a invisibilidade temporária durante rollback do servidor (ex.: ao entrar jogador) antes da reaplicação de `SetPredictedSixFaced()`.

---

## 2.2.2-rc.10 — Medidores na camada da frente e remoção de `/yunahud` (pré-lançamento 2.2.2)

- **Camada frontal (`yuna_hud_drag.lua`, `modmain.lua`):** removida a borda restritiva do relógio; os medidores arrastáveis da Yuna (`statusdisplays` e badges) agora chamam `MoveToFront()` ao anexar, carregar, exibir e iniciar arrasto (e após `0 s` / `0,5 s` em `statusdisplays`), ficando sempre na frente dos relógios para poderem ser vistos e clicados com o botão direito.
- **Limpeza do comando `/yunahud` (`modmain.lua`, `modinfo.lua`, `yuna_strings.lua`):** removido o comando de chat `/yunahud reset` e a string `hud_reset_desc`; mantidos o duplo clique direito e a opção `KEY_HUD_RESET` (desativada por padrão).

---

## 2.2.2-rc.9 — Zona restritiva do relógio ajustada (pré-lançamento 2.2.2)

- **Borda circular justa nos relógios (`yuna_hud_drag.lua`):** substituída a caixa antiga (`80 + 36 = 116` unidades) por um raio circular justo (`CLOCK_RADIUS = 54`) cobrindo apenas os relógios grandes no topo (`controls.clock` e `controls.seasonclock` do Combined Status), usando a escala real do widget. Os medidores agora podem ser arrastados livremente logo ao lado ou abaixo dos relógios.

---

## 2.2.2-rc.8 — Recuperação do HUD da Yuna (pré-lançamento 2.2.2)

- **Reset de emergência (`modmain.lua`, `modinfo.lua`, `yuna_hud_drag.lua`):** novo comando de chat `/yunahud reset` (só no cliente) e nova opção de tecla **Tecla de resetar HUD** (`KEY_HUD_RESET`, desativada por padrão; F7/F8/F9/Home/End) devolvem todos os medidores da Yuna ao layout padrão sem precisar clicar no widget. Teclas que colidem com outros controles da Yuna são ignoradas.
- **Trava do relógio (`yuna_hud_drag.lua`):** soltar um widget sobre o relógio nativo não é mais aceito; ele volta à posição anterior (ou ao padrão se a anterior também estiver sob o relógio) e nada é salvo, evitando widgets inalcançáveis. `GetViewport` também ficou protegido contra falhas de `GetHUDScale`.

---

## 2.2.2-rc.7 — Transição água ↔ terra do Puffin e Tubarão em terra (pré-lançamento 2.2.2)

- **Sincronização do `floater` (`yuna_projection.lua`):** adicionado `SyncBirdFloater(animal)` no controle terrestre do pássaro possuído (`hop`/`idle`) e após `Spirit.BlinkAnimal`. Ao andar ou dar Blink entre oceano e terra/barco, o Puffin alterna automaticamente entre `puffin_water` (com ondinhas/balanço) e `puffin` (em terra), sem ficar nadando no chão seco. `BlinkAnimal` também passa a permitir Blink entre água e terra para pássaros com `floater`.
- **Tubarão (`shark`) em terra — Opção 1 (`yuna_projection.lua`):** como o banco `shark` de terra não possui animações `walk`/`run`, pressionar WASD fora d'água agora apenas gira o tubarão na direção desejada mantendo `idle` visível (sem ficar invisível), **Espaço (`leap`)** funciona mesmo sem alvo para pular de volta ao mar, e **Blink** permite voltar direto para o oceano ativando `OnEnterOcean()`.

---

## 2.2.2-rc.6 — Correção dos 6 Minors finais da auditoria (19/19 concluídos)

- **Recarga em postura feral com estamina baixa (`#13`, `prefabs/yuna.lua`):** `SetYunaQuadruped` agora aceita `from_load`; carregar um save feral com `0 < estamina < 15` mantém a postura feral sem falar `need_stamina`, e com `0` permanece bípede em silêncio.
- **Toca pegando fogo (`#15`, `yuna_burrow.lua`):** `IsEntrance` agora rejeita entradas com a tag `"fire"`, evitando oferecer ações de entrar/abrir que o servidor recusa.
- **Seguir dentro do tronco (`#16`, `yuna_catcoon_companion.lua`):** ordenar `follow` com a Yuna dentro do tronco define `_yuna_den_follow = player`, impedindo o Catcoon de sair sozinho em tempo seco antes da dona.
- **Blink de anfíbios e restrições (`#17`, `#18`, `yuna_projection.lua`):** `Spirit.BlinkAnimal` passa a checar `amphibiouscreature.in_water` (em terra usa terra, na água usa oceano) e respeita `IsTeleportingPermittedFromPointToPoint` e `IsGroundTargetBlocked`.
- **Pouso de pássaros sobre água/vazio (`#19`, `yuna_projection.lua`):** pássaros sem `floater` não pousam mais sobre oceano (apenas terra/barcos), e pássaros com `floater` (`puffin`) não pousam sobre o vazio.

---

## 2.2.2-rc.5 — Correção dos primeiros 6 Minors da auditoria (pré-lançamento 2.2.2)

- **Bloqueio de postura feral na meditação/ritual (`#7`, `modmain.lua`):** o RPC `toggle_quadruped` (`Z`) agora ignora pedidos enquanto Yuna estiver meditando (`_yuna_meditating` / tag `"yuna_meditating"`) ou canalizando o Guizo Espiritual (`_yuna_ritual ~= nil`).
- **Aviso vermelho do badge de estamina (`#8`, `yuna_stamina_badge.lua`):** adicionada a trava `rate <= 4`, evitando o pulso vermelho durante regeneração rápida (`rate == 5`), igual ao badge de mana.
- **Inspeção de `PONDFISH` (`#9`, `speech_yuna.lua`):** adicionado `DESCRIBE.PONDFISH = L.inspect_fish` para os 2 peixes iniciais da Yuna em EN e PT-BR.
- **Inspeção da Coleira do Vínculo (`#10`, `yuna_strings.lua`, `modmain.lua`):** adicionadas falas EN/PT-BR de inspeção para `YUNA_CATCOON_COLLAR` (`GENERIC` e `YUNA`).
- **Arrasto rápido do HUD (`#11`, `yuna_hud_drag.lua`):** limpar `_yuna_last_rmb` ao ultrapassar `DRAG_THRESHOLD` e em `StopDrag` quando houve movimento, impedindo que um arrasto rápido (`< 0,35 s`) seguido de clique direito resete a posição.
- **Colisão entre teclas de postura e capuz (`#12`, `modmain.lua`):** `KEY_HOOD_NAME` agora evita colisão com `KEY_QUADRUPED_NAME` antes de resolver `spirit`, `dodge` e `meditate` (mantendo `"NONE"` quando desativado).

---

## 2.2.2-rc.4 — Guizo Espiritual obrigatório no slot próprio (pré-lançamento 2.2.2)

- **Slot exclusivo obrigatório (`yuna_bell.lua`, `yuna_strings.lua`):** recarregar com `Shift + V` (`Bell.CanCharge`) e reviver nos ossos (`Bell.TryReturn` / `Bell.Status`) agora consideram **apenas** o Guizo equipado em `EQUIPSLOTS.YUNA_SPIRIT_BELL`. Guizos extras nos bolsos não são consumidos nem ativam reviver automático, embora continuem bloqueando a criação duplicada (`CraftLimit`). Mensagem `need_bell` atualizada em EN/PT-BR para indicar que o Guizo precisa estar equipado.

---

## 2.2.2-rc.3 — Correções críticas e principais da auditoria completa (pré-lançamento 2.2.2)

- **Tocas (`ClearFloor`):** substituído `ipairs` por iteração `1..table.maxn` sobre `TheSim:FindEntities` ao fechar a toca via `onremove`, evitando que o buraco `nil` deixado por `EntityScript:Remove()` interrompa o resgate e prenda itens, visitantes ou o `wonkey` no vazio.
- **Menu de criação (`UpdateFilterButtons`):** preservado o valor booleano de retorno do `CraftingMenuWidget:UpdateFilterButtons` original em todos os caminhos, corrigindo a atualização da grade de receitas para todos os personagens.
- **Projeção (`worm` e `grassgator`):** removida a tag `"invisible"` da lista global de exclusões; agora `worm` (inclusive em `idle`/`lure`) e o `grassgator` possuído durante `dive`/`dive_loop`/`surface` (`diving`) são permitidos sem quebrar a exclusão de `birchnutdrake` enterrado, `spat` em spawn ou `worm_boss`.
- **Catcoon (`Home.CatDied` e saves `2.2.1`):** limpar `bond.collar.shelter` e `bond.collar.called` ao morrer, evitando que um Catcoon sem toca renasça travado em `shelter` ou corra em `2×` mesmo com Confiança `<= 60`. `Companion.Refresh` também cura automaticamente flags `shelter` órfãs (sem `x`/`z`) vindas de saves `2.2.1`.
- **Guizo Espiritual (`FindBell`):** sempre prioriza um Guizo carregado na mão ou mochila antes de retornar um Guizo vazio equipado, evitando disparar Reviver de Emergência (ou bloquear no cooldown) por engano.
- **Troca `yuna → wonkey → yuna`:** adicionado hook em `SeamlessPlayerSwapper` com serialização em `wonkey.OnSave`/`OnLoad` para preservar exaustão/cooldown de emergência, `_yuna_death_id`, mana, estamina, capuz, recarga da bola de pelo e reequipamento do Guizo (saves `2.2.1` de `wonkey` sem `yuna_swap_state` continuam funcionando normalmente).

---

## 2.2.2-rc.2 — Follow e Retreat de longa distância experimentais (pré-lançamento 2.2.2)

- **Desvios por terra.** A opção **Catcoon: rotas longas** cobre os botões **Seguir** e **Recuar** na superfície e também **Voltar para casa** no painel da coleira. A opção vem desativada por padrão. A busca pelos tiles pode encontrar passagens mais curtas que o grafo de regiões e compacta trechos retos colineares em pernas de até 24 unidades antes de aplicar o limite de waypoints.
- **Recuo a pé e tronco costeiro.** O Kitty valida cada trecho por terra, mantém folga nas curvas e suspende saltos entre plataformas durante a ordem. Ele usa a entrada normal da toca (aceitando linha central seca na chegada final de troncos colados na água). O slice por tick em modo estrito foi reduzido para `20` para manter picos de CPU controlados. Se esgotar as tentativas, espera e a Yuna avisa com a fala própria de falta de caminho (`collar_follow_blocked`, separada de `collar_call_blocked` do tronco fechado). Ao voltar da água para terra firme, um novo clique tenta de imediato (o cooldown de 15 s continua valendo em terra desconectada).
- **Compatibilidade.** A rota fica em memória durante a viagem. A ordem já existente no save continua sendo usada para retomar o chamado ao carregar o mundo.

- **Carinho por outros jogadores.** Qualquer jogador vivo (incluindo outra Yuna) pode fazer carinho em um Catcoon domesticado acordado (até 3× por dia, compartilhando o mesmo limite diário de carinhos). A interação é só cosmética e não altera Confiança, limites diários nem hábitos da Yuna dona.
- **Animação ao abrir tocas para visitantes.** `YUNA_OPEN_DEN` agora usa a animação padrão de crafting (`domediumaction`) em vez de cavar (`dig_start`).
- **Correção de conflitos no cérebro em Follow.** Os nós nativos `GoingHome` (chuva) e `DepositInv` (inventário cheio) agora ficam bloqueados fora de **Livre** (tanto no cérebro quanto no retorno à toca em `yuna_burrow.lua`), impedindo o Catcoon de disputar entre seguir a Yuna e voltar ao tronco. Em **Seguir + Caçar**, presas pequenas só são buscadas quando a Yuna e a presa estão a `<= 10 u`, são abandonadas se a Yuna se afastar `> 14 u` (`5 s` de pausa) e ganham cooldown de `4 s` ao cair do alvo (`droppedtarget`), eliminando o vai e volta atrás da mesma presa.
- **Painel da coleira aberto ao trocar postura.** Alternar entre **Pacífico**, **Suporte** e **Caçar** no menu da coleira não fecha mais a janela — o texto de status e o botão se atualizam na hora, e o Catcoon continua esperando enquanto o painel estiver aberto (até fechar ou dar outra ordem). Inclui debounce no cliente (`0,20 s`), cooldown no servidor (`0,15 s`) e confirmação via ClientRPC `menu_sync` para manter o painel sempre sincronizado com o estado real (ou fechá-lo se o Catcoon sair do alcance).
- **Correções da `2.2.2-rc.2`.** Em **Seguir + Caçar**, o Catcoon continua caçando enquanto a Yuna está fora do corpo em projeção espiritual (incluindo o animal possuído por ela), usando o corpo da Yuna ou o hospedeiro como referência de alcance, e larga a presa perseguida se a dona morrer, virar fantasma ou sair do servidor. Fora de **Livre**, `PlayAction` é pausado quando o inventário do Catcoon está cheio (4 slots), evitando que ele fique recolhendo/cutucando itens sem parar enquanto continua podendo brincar em **Livre** e como selvagem. Também corrigidos: preservação do cooldown de `5 s` ao cair do alvo pela coleira (`droppedtarget` usando `math.max`), liberação imediata de `active_job` ao adotar rota C++ (`PollCppProbe` e `Routes.Step`), checagem de `DrySegment` em `AvoidEnemyOnRoute` no modo `strict` e margem costeira `0` no trecho final (`<= 3,0 u`) do fallback Lua, limpeza imediata de `_yuna_menu_wait` quando o servidor fecha o painel da coleira por distância, e isolamento do prompt de cliente entre 2 Yunas usando `net_entity` (`_yuna_owner_ent`, sem replicar `userid`).
- **Troca automática, margem costeira e volta gigante.** Em **Seguir** normal com a opção **Catcoon: rotas longas** ligada, travar por `2,5 s` longe da Yuna ativa automaticamente o planejador inteligente. A chegada e a saída aceitam a borda costeira caminhável (mantendo água/barcos bloqueados). No servidor dedicado, o teste na **Seed 123853403** (`-26, 258` ↔ `193,2, 243,3`) concluiu **Follow** (`1342,0 u` em `229,9 s`) e **Retreat** (`1046,3 u` em `178,1 s`) com `0` erros e `0` amostras em água.
- **Níveis de velocidade e planejamento mais rápido.** A opção **Catcoon: rotas longas** oferece **OFF / Leve / Médio / Alto** (`default = OFF`), ajustando o orçamento por frame das corotinas (`FRAMES`, `30 Hz`, renovação de `last_touch` e timeout de `3 s`; rotas acima de `120 u` sem `margin_override` pulam direto para o grafo de regiões): **Leve** (`slice 20 / grid 48 / strict 24`), **Médio** (`48 / 96 / 56`) e **Alto** (`120 / 192 / 128`, com saves antigos `true` mapeados para **Médio**).
- **C++ nativo primeiro, handoff e desvio lateral de inimigos.** Em **Seguir** e **Recuar** com **Catcoon: rotas longas** ativado (`OFF` continua 100% inalterado), o sistema consulta primeiro o `Pathfinder:SubmitSearch` nativo do jogo (`~0,03–0,33 s`) antes de acionar o planejador Lua. Se o C++ encontra rota, segue direto os passos do jogo; se falha por distância, o planejador Lua assume imediatamente (eliminando a corrida até a praia e o bate-e-volta no Follow). A partir de `<= 220 u` do destino em rota de regiões, o Catcoon testa o C++ em segundo plano e devolve o controle ao jogo assim que possível (sem rejeitar curvas válidas do C++ com o ray reto). Adicionado também desvio lateral leve de hostis/chefes no trajeto (mesma geometria 2D do `DetourHome`), ativo somente quando **Catcoon: rotas longas** está ligado.

- **Validação no dedicado (pós-correções).** Com `0` erros Lua e `0` amostras em água: **Baía A** em **Médio** (`51,9 s` Follow `tiles → cpp` / `57,8 s` Retreat `tiles → cpp`, `0` replanejamentos), **Baía B** em **Médio** (`68,9 s` Follow `tiles → cpp` / `71,4 s` Retreat `tiles → cpp`, `0` replanejamentos), **Seed 70430979** (`109,7 s` Follow / `113,2 s` Retreat) e **Seed 123853403** em **Alto** (`175,5 s` Follow `1046,3 u`, plano `0,60 s`, handoff `cpp` aos `140,1 s` / `175,1 s` Retreat `1030,3 u`, plano `0,80 s`, handoff `cpp`; CPU média `31,4%`, `p95 53,3%`). O teste `functional` também passou (`direct_arrival_and_water_cooldown` e `cancel_cleanup_and_new_follow`).

[Resultados no servidor dedicado](TESTES_CATCOON_YUNA.md)

---

## 2.2.1 — Correção de sono em Seguir e finalização de chefes via Follow

- **Reagrupamento mais rápido:** durante a manobra de reagrupamento atrás da Yuna (`_yuna_cover`), o Catcoon agora usa **2×** velocidade de movimento (igual à fuga e ao chamado `Follow`), voltando à velocidade normal de combate ao encerrar a manobra.
- **Sono do Catcoon corrigido:** em **Seguir** ou durante qualquer deslocamento ativo (`follow`, `rescue`, `roam`, `home`, `spawn`), o Catcoon não deita mais para cochilar mesmo quando está sem líder temporariamente à distância. Acordar manualmente (`Acordar`, `Follow`, combate) agora reinicia o cronômetro de cochilo (`last_wake_time` e `nap_interval`), evitando que ele volte a dormir poucos segundos depois. Os cochilos em **Ficar** e **Livre** continuam funcionando normalmente.
- **Finalização de chefes enfraquecidos via Follow:** quando o chefe já está dentro do limite de finalização e o Catcoon aguenta 1 golpe cheio com margem, a trava de vida baixa da Yuna deixa de bloquear o ataque se o chefe estiver mirando em outro alvo (ex.: amigo no multiplayer) ou na janela de golpe letal com o chefe em recarga. Chamar com **Follow** (de perto, de **Livre** ou do tronco) também engaja esse chefe assim que o Catcoon entra no alcance.

---

## 2.2.0 — Mudanças desde a 2.1.0 da Steam Workshop

### Combate e comportamento do Catcoon

- **Novo modo Suporte** ao lado de Pacífico e Caçar (ciclo `Pacífico → Suporte → Caçar → Pacífico`): não caça sozinho e foge se atacado sem a dona, mas ajuda contra qualquer alvo que a Yuna atacar ou que atacar a Yuna (ignorando abelhas de Bee Box e mantendo avaliação de risco).
- **Combate em dupla e avaliação compartilhada:** considera o dano recente da Yuna, a distribuição de golpes, a vida e a absorção/durabilidade das armaduras dela; permite reagrupamento seguro e retorno ao combate caso a vantagem volte durante um recuo; corrigida a desistência intermitente sem fuga.
- **Finalização cautelosa de chefes (`epic`):** em Caçar ou Suporte, o Catcoon pode ajudar a finalizar um chefe enfraquecido (`≤ 250 HP`) somente quando a Yuna está lutando contra ele e o Catcoon aguenta 1 golpe cheio com margem de segurança (ou dá o golpe final), recuando imediatamente se perder margem.
- **Resgate automático por perseguição (Confiança > 80):** em Caçar ou Suporte (`Seguir` ou `Livre`), o Catcoon saudável corre da base ou sai de um tronco saudável próximo para resgatar a Yuna apenas contra hostis que já estejam perseguindo ela. Corrigido um travamento em que `hairball` interrompia a transição do resgate para `ChaseAndAttack`, além de manter o resgate ativo quando o inimigo perde o alvo por um instante enquanto Yuna continua lutando.
- **Ordens à distância e vida no HUD:** botões rápidos **Seguir** (requer **Confiança > 60**, 2× velocidade, sai inclusive do tronco e volta ao combate atual até a luta acabar) e **Recuar** (cancela inclusive corridas de resgate; manda para o tronco ou portal da superfície) + medidor de vida do Catcoon sempre visível no HUD da Yuna na superfície.

### Confiança, progressão, interface e livro

- **Confiança unificada (0–100) e painel compacto:** removida a barra redundante de Satisfação; o painel da coleira (`620×390`) exibe 3 linhas limpas (sem aviso de fome nem rótulo de tier) e o carinho passou para o **clique esquerdo** (até 3×/dia mesmo em 100 Confiança). Faixas claras: `100` (-25% mana na possessão), `> 80` (resgate automático), `> 60` (atende chamado `Seguir`), `< 40` (chia `hiss` ao receber carinho), `< 20` (sem presentes); descanso no tronco agora escala com a Confiança.
- **XP de chefes, marco no nível 10 e excedente no nível 20:** chefes `epic` agora concedem **`2,2×`** XP (teto `800`); ao atingir o **nível 10**, a morte nunca derruba abaixo de 10 (zera apenas o XP parcial do nível 10); XP ganho no nível 20 (inclusive das Cavernas) continua acumulado no vínculo para futuras expansões.
- **Personalidades:** teto de **20 pontos** por hábito (saves antigos ajustados automaticamente) e **Brincalhão** fortalecido de `+1` para **`+5` sanidade** por retorno válido (até 2×/dia).
- **Novo item — livro "Como Domar um Catcoon" (`yuna_catcoon_guide`):** receita exclusiva da Yuna (`3 Capim Cortado`, `2 Madeiras`, `2 Pétalas`) que abre um guia paginado de 5 páginas dentro do jogo em EN e PT-BR.

### Tocas, rede e estabilidade

- **Câmera livre nas tocas:** teclas **Q** e **E** liberadas para girar a câmera dentro das tocas mantendo o zoom enquadrado.
- **Proteções anti-spam de RPC:** debounce/cooldown nos botões `Seguir`/`Recuar` (`0,4 s` cliente / `0,6 s` servidor + `Seguir` redundante silencioso) e rate-limits leves em `meditate`, `dodge` (fala sem mana) e `possess` (mantendo soltar host e reviver nos ossos instantâneos), além de deduplicação no cancelamento fantasma e ângulo inteiro em `drive`.

## 2.1.7 — Confiança unificada, marco no nível 10, XP de chefes e proteções anti-spam

- **Confiança unificada e remoção de Satisfação (`yuna_catcoon_routine.lua`, `yuna_catcoon_bond.lua`, `yuna_catcoon_companion.lua`, `yuna_catcoon_panel.lua`, `yuna_strings.lua`).** Removida a barra redundante de Satisfação (*Contentment*); o tempo de descanso no tronco passa a usar `Confiança`, o painel exibe apenas `Confiança X/100` (sem texto de tier nem aviso de fome) e o carinho segue disponível (até 3×/dia) mesmo em `100/100` para manter o hábito **Carinhoso**.
- **Gatilhos claros por faixa de Confiança (`yuna_catcoon_companion.lua`, `yuna_catcoon_bond.lua`, `yuna_strings.lua`).** Resgate automático por perseguição requer **Confiança > 80**; chamado **Seguir** na superfície requer **Confiança > 60** (com fala `collar_call_trust` quando recusado; **Recuar** funciona em qualquer Confiança); carinho com **Confiança < 40** dispara a animação `hiss` em vez de `pawground`.
- **XP de chefes (`epic`), marco no nível 10 e excedente no nível 20 (`yuna_catcoon_progress.lua`, `yuna_catcoon_companion.lua`).** Multiplicador de chefes `epic` aumentado de `1,5×` para **`2,2×`** (teto `MAX_KILL_XP` de `600` para **`800`** — ex.: Deerclops `222`/`111` solo, Moose/Antlion/Bearger `273`/`136` solo, Dragonfly `583`/`291` solo). Atingir o **nível 10** cria um marco de segurança na morte (morrer no nível 10 não reduz o nível, apenas zera o XP parcial). XP obtido no nível 20 (incluindo XP pendente das Cavernas) continua acumulado e salvo no vínculo para futuras expansões do limite de nível.
- **Proteções anti-spam de RPC e correção de `Recuar` em resgate (`yuna_catcoon_orders.lua`, `yuna_catcoon_companion.lua`, `modmain.lua`, `yuna_skills.lua`, `yuna_spirit_controls.lua`, `yuna_projection.lua`).** Debounce no cliente (`0,4 s`) e cooldown por jogador no servidor (`0,6 s`) para `Seguir`/`Recuar`, guarda de `Seguir` redundante perto da Yuna e correção para que `Recuar` cancele uma corrida de `"rescue"`. Adicionados rate-limits leves para `meditate` (`0,25 s` cliente / `0,35 s` servidor em meditação normal), `dodge` (`0,3 s` cliente / `1,5 s` fala sem mana) e `possess` (`0,15 s` cliente/servidor, mantendo liberação de host e retorno pelos ossos instantâneos), além de deduplicação do cancelamento fantasma e ângulo inteiro em `drive`.
- **Documentação e validação local (`YUNA_GUIDE.md`, `FICHA_YUNA.md`, `yuna_strings.lua`, `test_yuna_balance.lua`).** Guia no jogo, documentação EN/PT-BR e testes atualizados (`verify_mod.py`, sintaxe Lua 5.1 `47/47`, paridade `en`/`pt_BR` `241` textos, `test_yuna_balance.lua` em `en`/`pt_BR`, `git diff --check`).

## 2.1.6 — Livro "Como Domar um Catcoon"

- **Novo item `yuna_catcoon_guide` (`draw_yuna_catcoon_guide.py`, `prefabs/yuna_catcoon_guide.lua`, `widgets/yuna_catcoon_guide_screen.lua`, `modmain.lua`, `yuna_strings.lua`).** Guia de campo artesanal (receita da Yuna em `TOOLS`/`TECH.NONE`: `3 Capim Cortado`, `2 Madeiras` e `2 Pétalas`) com arte procedural no estilo do jogo (capa de couro marrom, lombada escura, fechos dourados, fita vermelha, páginas creme e patinha de Catcoon em ouro).
- **Leitura paginada dentro do jogo (EN/PT-BR).** Botão direito no item abre uma janela (`760×520`) de **5 páginas** (`< Anterior`, `Próxima >`, `Página X / 5`, `ESC`/Fechar) com linguagem natural para jogadores (sem termos técnicos/unidades internas nem símbolos incompatíveis), cobrindo: amizade e domesticação, coleira/ordens/HUD, personalidades (`6–20`), combate/chefes/resgate e casa/cura/vidas espirituais.
- **Buff na personalidade Brincalhão (`yuna_catcoon_companion.lua`).** Retornos válidos da Bolinha de Palha agora recuperam **+5 de sanidade** (antes `+1`), mantendo o limite de até `2×/dia` (até `+10` sanidade/dia).
- **Câmera livre para girar nas tocas (`yuna_burrow.lua`).** Removido o bloqueio `SetControllable(false)` dentro das tocas para liberar **Q** e **E** (rotação de câmera), mantendo o zoom enquadrado em `<= 18`.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `steam_mods=[]`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.1.6`, `71`), sintaxe Lua 5.1 (`47/47` arquivos), paridade `en`/`pt_BR` (`240` folhas de texto), `test_yuna_balance.lua` (`en`/`pt_BR`, incluindo seção `v2.1.6`), `git diff --check` e `V216GuideBook` (`19,2 s`, pasta descartável + *junction* + cache limpo: `VTEST_G1_GUIDE_RECIPE_AND_PREFAB PASS cutgrass=3 log=2 petals=2`, `VTEST_G2_GUIDE_READ_ACTION PASS`).

## 2.1.5 — Painel compacto, carinho no botão esquerdo e teto de 20 pontos nas personalidades

- **Acariciar movido para o botão esquerdo (`modmain.lua`, `yuna_catcoon_bond.lua`).** `YUNA_PET_CATCOON` agora é uma ação de clique esquerdo (`rmb = false`, `not right` em `Bond.Collect`). O clique direito abre diretamente o painel da coleira e `Ctrl + clique` continua atacando.
- **Painel da coleira enxuto (`yuna_catcoon_panel.lua`, `yuna_strings.lua`).** Janela reduzida de `700×480` para `620×390`, sem o botão de acariciar, mantendo o campo de nome + `Salvar nome`, **3 linhas curtas** (`Nível/XP/Vidas`, `Confiança/Satisfação`, `Personalidade curta • Ordem / Postura`) e **5 botões** em duas linhas (`Seguir`, `Ficar`, `Livre` / `Voltar para casa`, postura seguinte).
- **Teto de 20 pontos nas personalidades (`yuna_catcoon_companion.lua`).** Adicionado `HABIT_CAP = 20`: `Train` nunca passa de `20` e `DecayHabits` limita automaticamente saves antigos que já estavam acima de `20`.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `steam_mods=[]`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.1.5`, `71`), sintaxe Lua 5.1 (`45/45` arquivos), paridade `en`/`pt_BR` (`222` folhas de texto), `test_yuna_balance.lua` (`en`/`pt_BR`, incluindo seção `v2.1.5`), `git diff --check` e `V215PetPanelCap` (`18,1 s`, pasta descartável + *junction* + cache limpo: `VTEST_P1_LMB_PET_ACTION PASS care=85`, `VTEST_P2_HABIT_CAP_20 PASS playful=20 personality=playful`).

## 2.1.4 — Finalização cautelosa de chefes e resgate por perseguição (base e toca)

- **Exceção cautelosa para chefes (`epic`) em `yuna_catcoon_companion.lua`.** `BattleTarget` permanece inalterado (chefes seguem fora de caça, *rally*, troca de alvo e resgate), mas adicionamos `IsBossTarget` e `BossCanEngage` para permitir que o Catcoon em **Caçar** ou **Suporte** ajude a finalizar um chefe **somente quando a Yuna está lutando ativamente contra ele**, o chefe está com **≤ 250 HP** (também limitado por `max(4× dano, 2× golpe combinado)`) e o Catcoon aguenta **1 golpe cheio do chefe + margem de segurança** (ou consegue dar golpe fatal imediato antes do ataque do chefe). Se cair abaixo dessa margem ou a Yuna deixar de lutar, ele recua imediatamente sem tentar `TryCover`. `OwnerDamage` agora aplica `playerdamagepercent` para dano real de chefe na Yuna.
- **Resgate da base e do tronco contra perseguidores (`yuna_catcoon_companion.lua`, `yuna_catcoon_routine.lua`).** No tick de `1 s` de `Companion.Track`, `RescueOwner` procura hostis **que já estejam com `combat.target == yuna`** (evitando puxar mobs sem *aggro*). Em **Caçar** ou **Suporte** (`Seguir` ou `Livre`), o Catcoon saudável pode correr a `2×` velocidade da base (até **32 u**) ou sair automaticamente do tronco oco (até **26 u**, ≥ 80% HP, sem `heal_to_full` e fora do abrigo `shelter_until` de recuo recente) quando a previsão de combate indicar vitória.
- **Helper `Progress.Damage(bond)` (`yuna_catcoon_progress.lua`).** Fonte única de dano base por nível para a checagem de saída do tronco (`CanStumpRescue`).
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `steam_mods=[]`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.1.4`, `71`), sintaxe Lua 5.1 (`45/45` arquivos), paridade `en`/`pt_BR` (`215` folhas de texto), `test_yuna_balance.lua` (`en`/`pt_BR`, incluindo seção `v2.1.4`), `git diff --check` e `V214BossRescue` (`29,5 s`, pasta descartável + *junction* + cache limpo: `B1`–`B3` e `R1`–`R4` todos `PASS`, `B2 hit=true hp=271/271 lives=9`, `B3 hp=160 ret=true`, `R2/R3 travel=rescue`, `R4 inside=1`).

## 2.1.3 — Modo Suporte, fim do chamado de volta após a batalha e vida do Catcoon no HUD

- **Novo modo `Suporte` (`yuna_catcoon_companion.lua`, `yuna_catcoon_panel.lua`, `yuna_strings.lua`).** Adicionada a terceira postura de combate ao lado de **Pacífico** e **Caçar** (ciclo `Pacífico → Suporte → Caçar → Pacífico`, compatível com saves antigos `hunt = true/false`). Em **Suporte**, o Catcoon não caça presas por conta própria e foge se for atacado sozinho sem a dona envolvida, mas ajuda contra qualquer alvo que Yuna atacar ou que atacar Yuna (ignorando abelhas de Bee Box e mantendo a avaliação de risco).
- **Chamado de volta volta a permitir fuga ao fim da batalha (`yuna_catcoon_companion.lua`).** Adicionado `ActiveRally(cat)` e limpeza imediata de `_yuna_rally` em `killed` (antes da reavaliação de `next_mob`) e `droppedtarget`, encerrando a imunidade de fuga assim que o alvo chamado morre ou Yuna para de lutar contra ele.
- **Vida do Catcoon sempre visível no HUD (`yuna_catcoon_health_badge.lua`, `yuna.lua`, `modmain.lua`, `yuna_catcoon_companion.lua`).** Novo medidor replicado em tempo real (`_yuna_catcoon_hp`/`_yuna_catcoon_maxhp`, atualizado via `healthdelta`, `death` e tick de `1 s`, inclusive com regeneração no tronco fechado) posicionado na coluna de Mana e Energia da Yuna (e com os botões `Seguir`/`Recuar` logo abaixo), ocultando automaticamente durante possessão, fantasma, Cavernas ou morte do companheiro.
- **Sincronização imediata de vida na morte e troca de vínculo (`yuna_catcoon_companion.lua`, `yuna_catcoon_bond.lua`, `modmain.lua`).** Adicionado `Bond.OnHealthChanged` e cache de `_yuna_last_owner_id` (além de `Forget(inst, true)` em `Bond.Move`), evitando que `Bond.Attach` limpe o vínculo antes de `Companion.Attach` zerar `_yuna_catcoon_hp`/`_yuna_catcoon_maxhp` na morte do companheiro (e evitando piscar `0/0` ao entrar/sair do tronco).
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `Remaining: False`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.1.3`, `71`), sintaxe Lua 5.1 (`45/45` arquivos), paridade `en`/`pt_BR` (`177` chaves / `215` folhas de texto), `test_yuna_balance.lua` (`en`/`pt_BR`, incluindo seção `v2.1.3`), `git diff --check` e `V213SupportRallyHP` (`VTEST_T1_SUPPORT_MODE PASS`, `VTEST_T2_RALLY_ENDS_CAN_FLEE PASS shp=39.0/210 lives=9`, `VTEST_T3_CATCOON_HP_NETVAR_SYNC PASS hit=190/210 stump=192/210 death=0/0`).

## 2.1.2 — Combate em dupla e ordens à distância

- Corrigida a desistência intermitente sem fuga. O Catcoon agora inicia o recuo no próprio evento em que larga o alvo, antes da limpeza do duelo.
- A avaliação distribui os golpes conforme o alvo de cada inimigo. Para a Yuna, considera a vida, a absorção e a durabilidade das armaduras equipadas. O reagrupamento usa uma posição lateral alcançável e exige que ela tenha vida suficiente para um golpe redirecionado.
- Durante um recuo automático, o Catcoon pode voltar antes de chegar ao tronco se Yuna ainda estiver atacando o inimigo e os dois tiverem margem de vitória. Ele recua de novo se reforços, mudança de alvo ou afastamento da Yuna tirarem essa margem.
- **Seguir** e **Recuar** no HUD dão ordens em qualquer ponto da superfície para um Catcoon de coleira. O chamado faz o Catcoon caminhar a 2× da velocidade, inclusive saindo do tronco. Se chamado durante o recuo, ele volta para o combate atual da Yuna e fica até o confronto terminar, ela deixar de lutar ou receber outra ordem. **Recuar** manda para o tronco ou para o ponto de chegada da superfície se estiver sem abrigo.

## 2.1.1 — Apoio no combate do Catcoon

- A previsão do Catcoon passou a contar parte do dano que Yuna acabou de causar. Antes de abandonar um confronto desfavorável, ele podia tentar um reagrupamento curto atrás dela e retomar o duelo se surgisse uma abertura.

## 2.1.0 — Mudanças desde a 2.0.3 da Steam Workshop

### Catcoon companheiro

- A vida máxima do Catcoon domesticado vai de **200 HP no nível 1 a 455 HP no nível 20**. A atualização recalcula o máximo de companheiros existentes e preserva a vida atual. Ao ressuscitar pelo tronco, por Fragmento de Alma ou pelo ritual, o Catcoon volta com a vida cheia para o nível após a morte.
- O XP de combate leva em conta a vida máxima do inimigo e concede um bônus para chefes. O Catcoon recebe **100% do XP** se participar do abate ou **50%** pelos abates da Yuna sem participação dele. Os dois créditos não se acumulam. O XP das cavernas é entregue na superfície, fica guardado durante a possessão do Catcoon e sobrevive à transformação em Wonkey.
- Em **Caçar**, o Catcoon pode se defender e trocar de alvo entre ameaças. Ele avalia o risco antes de enfrentar um inimigo ou bando e ganha agilidade de combate conforme sobe de nível, com intervalo de ataque de **2,0 s a 1,6 s**. Corrigidos os botes que travavam, a troca de alvo antes de o golpe acertar e a transição para outro inimigo após um abate. Abelhas de caixas domésticas ficam fora do cálculo de perigo do bando.
- Em **Pacífico**, o Catcoon foge de ataques sem revidar. Durante o recuo, ele corre mais rápido e golpes comuns não interrompem a entrada no tronco. Se fugiu em **Seguir**, passa para **Livre** ao entrar. Se estiver ferido, descansa até recuperar a vida cheia ou receber novamente a ordem **Seguir**. Em **Livre**, também procura um tronco seguro quando cai a 40% de vida.
- Com o **PvP desligado**, o Catcoon domesticado fica protegido contra dano de jogadores, inclusive durante a possessão. A proteção cobre golpes, projéteis, seguidores, armadilhas, explosões e fogo de origem rastreável. Criaturas hostis e perigos ambientais continuam causando dano.

### Rotina, tronco e possessão

- A personalidade **Carinhoso** recupera até **8 de sanidade por minuto** para a dona próxima enquanto o Catcoon cochila. A aproximação da dona não interrompe o cochilo, e o Catcoon não adormece a caminho do tronco. Ele também pode recolher carne de monstro crua no chão.
- Troncos reservados ou movidos exibem o nome do lar. A etiqueta usa o identificador de plataforma para o filtro de palavras, e o nome do Catcoon mantém a autoria com a dona desconectada.
- O Catcoon possuído usa ataques de combate contra abelhas e mosquitos e abandona o alvo da possessão ao ser solto. O giro do **Mosling** aceita controle de movimento e direção. Os caranguejos do Rei Caranguejo mantêm o movimento nativo durante o giro, inclusive os cavaleiros.

### Compatibilidade com saves

- Um save criado na **2.0.3** abriu na **2.1.0** no servidor dedicado, com a Yuna, o inventário, o Guizo carregado, a coleira, o XP, a confiança e as vidas do tronco preservados.

## 2.0.66 — Botes, duelos, possessão e persistência do Catcoon

- O Catcoon ressuscitado pelo tronco, por Fragmento de Alma ou pelo ritual volta com a vida cheia para o nível resultante após a morte. Os três caminhos passaram no dedicado. Um Catcoon que já estava vivo no save manteve a vida que tinha antes da atualização.
- Com o PvP desligado, o Catcoon domesticado fica protegido contra dano de jogadores, inclusive durante a possessão. A proteção no servidor cobre golpes, projéteis, seguidores, armadilhas, explosões e fogo de origem rastreável. Catcoons selvagens continuam sujeitos às regras de combate do jogo, e inimigos e perigos ambientais continuam podendo ferir o companheiro. Os testes no dedicado passaram com PvP ligado e desligado, incluindo pólvora, propagação de fogo e abelhas de uma mina.
- Os botes terminam normalmente durante o recuo. O golpe em curso acerta o alvo escolhido antes de a IA reavaliar o combate. O Catcoon pode passar de presa a duelo e escolher outra ameaça após abater uma presa em duelo.
- Ao soltar o Catcoon domesticado, a possessão limpa o alvo que o animal adquiriu enquanto era controlado. O Catcoon não inicia duelos durante a entrada no tronco. Abelhas de caixas domésticas ficam fora da avaliação de perigo do bando.
- O Catcoon possuído usa golpes contra abelhas e mosquitos. O giro dos caranguejos mantém o movimento do jogo. O giro do Mosling continua aceitando os controles da possessão.
- O XP das cavernas e o vínculo sobrevivem à transformação em Wonkey, inclusive ao salvar nessa forma. Se o Catcoon estiver possuído, o XP pendente só é entregue quando ele voltar a aceitá-lo.
- A etiqueta do tronco usa o ID de plataforma para o filtro de palavras. O nome do Catcoon mantém esse identificador mesmo quando o mundo carrega com a dona desconectada.
- A suíte em Lua 5.1 passou nos dois idiomas. O servidor dedicado offline passou pelos cenários dos 11 bugs e pela entrada e saída de uma toca de coelho, sem erros Lua. Um save da 2.0.65 foi reaberto na 2.0.66 com Yuna, inventário, Guizo carregado, Catcoon nível 12 com 34 XP, coleira, confiança e tronco com sete vidas preservados. O filtro de palavras foi conferido pela replicação do ID no dedicado e por teste simulado em inglês e pt-BR.

## 2.0.65 — Fuga para o tronco remove Seguir e aguarda recuperação

- **Remoção de `Seguir` ao fugir para o tronco (`yuna_catcoon_companion.lua`).** Em `Companion.GoingHome`, quando o Catcoon domesticado entra no tronco após `Flee()` (`bond.retreating == true`) estando em **Seguir** (`order == "follow"`), a ordem agora muda automaticamente para **Livre** (`order = "free"`, limpando `x, z` e `_yuna_den_follow` e preservando `hunt`). Assim ele não sai junto quando Yuna entra e sai do tronco; **Ficar** (`order == "stay"`) preserva suas coordenadas.
- **Recuperação até vida cheia após fuga (`yuna_catcoon_companion.lua`).** Qualquer fuga para o tronco com o Catcoon ferido agora ativa `Routine.Recover` (`bond.heal_to_full = true`, mínimo de `30 s` de abrigo garantido por `Routine.Shelter`), permanecendo descansando até encher a vida ou até Yuna ordenar **Seguir** novamente. Fugas com vida cheia mantêm exatamente os `30 s` de abrigo.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `Remaining: False`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.0.65`, `68`), sintaxe Lua 5.1 (`42` arquivos), paridade `en`/`pt_BR` (`210` textos), `test_yuna_balance.lua` (`en`/`pt_BR`, seção `(10) v2.0.65`), `FleeFollowRecovery` (`F1_FLEE_FOLLOW_TO_FREE_AND_STAY_ON_VISIT` `shp=60.4/210 order=free heal=true inside=1`, `F2_REORDER_FOLLOW_EXITS_WITH_YUNA` `order=follow inside=0 leader=yuna`, `F3_NATURAL_RECOVERY_ALLOWS_EXIT` `hp=210.0/210 order=free can_leave=true`) e regressão `GohomeInterrupt` (`G1`–`G4`, `G3 shp=70.0/210 t=10.67s lives=9`).

## 2.0.64 — Entrada no tronco ininterrupta sob ataque

- **Proteção contra interrupção em `gohome`/`gohome_raining` (`yuna_catcoon_companion.lua`).** No DST vanilla, `catcoon.lua` força `sg:GoToState("hiss")` sem checar a tag `"busy"` sempre que o Catcoon leva golpe sem alvo, e os estados `gohome` (`37` frames) e `gohome_raining` também não bloqueiam `hit`/`electrocute`/`knockback`. Agora `Companion.Attach` envolve `cat.sg.GoToState` para ignorar `hiss`, `hit`, `electrocute` e `knockback` enquanto um Catcoon domesticado (não possuído e fora da mudança de lar) estiver em `gohome` ou `gohome_raining`, e bloqueia `combat.SetTarget`/`combat.DoAttack` nesse estado. O dano continua sendo aplicado normalmente e golpes letais ainda levam a `"death"`.
- **Bloqueio direto de `hiss` durante o recuo (`yuna_catcoon_companion.lua`).** Durante `bond.retreating`, `_yuna_homebound` ou fuga ativa (`EvadeTarget ~= nil`), o wrapper impede entrar em `"hiss"` diretamente (limpando `cat.hiss = false`) sem rebater para `"idle"`, mantendo a passada de corrida (`walk`) ininterrupta ao levar mordidas durante a fuga. O hook em `yuna_projection.lua` permanece como fallback.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `Remaining: False`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.0.64`, `68`), sintaxe Lua 5.1 (`42` arquivos), paridade `en`/`pt_BR` (`210` textos), `test_yuna_balance.lua` (`en`/`pt_BR`), `GohomeInterrupt` (`G1_GOHOME_UNDER_FIRE_2HOUNDS` `shp=150.0/210`, `G2_GOHOME_RAINING_UNDER_FIRE` `shp=150.0/210`, `G3_LV3_VS_2HOUNDS_NEAR_HOME` `shp=70.0/210 t=11.83s lives=9`, `G4_GOHOME_LETHAL_STILL_DIES` `lives=8 inside=0`) e regressão `CatcoonDuelAntiHiss` (`S0_SAVE_UPGRADE_200`, `S1_WIN 120.0/245.0`, `S1A_L1_SAFE RETREAT 75.0/200.0`, `S1B_VIDEO_L4_182 RETREAT 57.0/215`, `S1C_VIDEO_L4_HURT_RETREAT 70.0/215`, `S2_ASSIST_L4`, `S3_PEACEFUL_ANTIHISS`, `S4_UNIVERSAL_ANTIHISS`).

## 2.0.63 — Remoção do kiting forçado, previsão realista de vitória (`base_period`) e `Checkmate` seguro

- **Remoção do *kiting* forçado (`yuna_projection.lua`, `yuna_catcoon_companion.lua`).** Removidos `IsTamedCombatOrRetreat`, os hooks de `walk_start` (`WalkForward()`) e frame `22` de `attack` em `SGcatcoon`, além de `FindSafeKitePoint` e do nó `"Tactical kite during attack cooldown"` da `catcoonbrain`. Elimina o deslizamento visual e os saltos `pounceattack` desnecessários causados por afastar o Catcoon além do alcance corpo a corpo (`3 u`), preservando o `hiss` desativado em `pounceattack`, a fuga sem `hiss` e o ataque real contra `cattoyairborne` de combate.
- **Previsão realista por `base_period` + regra de 3 hits e `Checkmate` seguro (`yuna_catcoon_companion.lua`).** Mesmo sem *kiting*, o desconto otimista antigo (`EffectiveMobCycle` transformando `2,0 s` em `3,30 s`) ainda deixava o `L4 (182/215)` morrer em `DIED_FLEE` contra um Catcoon selvagem. Agora a Camada 5 restaura o caminho de vitória usando o **período real de ataque (`e.base_period`)** sem desconto otimista e exigindo folga de `safety_floor + escape_buffer`, mantendo a regra de `3 × max_dmg` / bando em **`4,5 s`**. A Camada 1 (`Checkmate`) também exige `hp > safety_floor` e que o inimigo único **não esteja no meio de uma animação de ataque** (`sg:HasStateTag("attack")`).
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `Remaining: False`).** `verify_mod.py`, `FALAS_YUNA.json` (`2.0.63`, `68`), sintaxe Lua 5.1 (`42` arquivos), paridade `en`/`pt_BR` (`210` textos), `test_yuna_balance.lua` (`en`/`pt_BR`), `CatcoonDuelAntiHiss` (`S1_WIN 145.0/245.0`, `S1A_L1_SAFE RETREAT 75.0/200.0`, `S1B_VIDEO_L4_182 RETREAT 82.0/215`, `S1C_VIDEO_L4_HURT_RETREAT 70.0/215`, `S2_ASSIST_L4`, `S3_PEACEFUL_ANTIHISS`, `S4_UNIVERSAL_ANTIHISS`), `v206_Additions` (regressão completa) e `ForecastBench` sem *kiting* forçado com **`49W / 11R / 0D / 2TO` em todas as `62` lutas de Forecast**: **`L1_FORECAST` `15W/2R/0D`** (`avgWinHP=69,6%`), **`L10_FORECAST` `17W/5R/0D`** (`avgWinHP=80,5%`, venceu `1_PIG 113/245`) e **`MIX_FORECAST` `17W/4R/0D`** (`avgWinHP=67,6%`, venceu `1_PIG 80/245`).

## 2.0.62 — Vida base do Catcoon domesticado (200–455 HP), IA híbrida de recuo, duelos contra Catcoon selvagem e fallback universal anti-hiss

- **Vida base do Catcoon domesticado elevada para `200 HP` (`yuna_catcoon_progress.lua`).** Adicionado `BASE_HEALTH = 200` e ajustado `FIRST_LATE_HEALTH_GAIN` de `17` para `12`, mantendo o teto de **`455 HP`** no nível 20 (`+5/nv` até o Nv 10 = `245 HP`, depois `+12, +14, …, +30`; Nv 4 = `215 HP`, Nv 19 = `425 HP`). Saves existentes atualizam automaticamente via `Bond.Restore` → `Progress.Apply` sem perder o HP atual, e Catcoons selvagens permanecem em `150 HP` (`TUNING.CATCOON_LIFE` intacto).
- **IA híbrida de recuo: 3 golpes da morte + perigo de bando em `4,5 s` + previsão de vitória (`yuna_catcoon_companion.lua`).** `HasHealthAdvantage` agora combina a previsão discreta de vitória com duas salvaguardas práticas: permanece na luta se o *forecast* completo prever vitória segura **ou** enquanto estiver **acima de `3 × max_dmg` da morte** e o bando atacante não puder matá-lo nos próximos **`4,5 s`** (`near_dmg` acima de `safety_floor + escape_buffer`), mantendo **Xeque-Mate** (Camada 1), **Guarda Anti-Rajada** (Camada 2) e **Calibração Adaptativa por DPS real** (Camada 4 — corrigido também o *fencepost* de 2 hits contra `raw_dps` e o erro potencial ao ler `#cat._yuna_recent_hits` após limpeza em `RecentDPS`).
- **Duelos contra Catcoon selvagem em Caçar (`yuna_catcoon_companion.lua`).** Quando um **`catcoon` selvagem sem vínculo** ataca o Catcoon domesticado primeiro em **Caçar** (`hunt = true`) ou ataca a Yuna, o Catcoon agora avalia `HasHealthAdvantage` em vez de fugir automaticamente ou travar em `hiss`. Catcoons domesticados, em domesticação (`yuna_catcoon_bonding`), possuídos ou seguindo outro jogador continuam protegidos, e `"catcoon"` permanece em `DO_NOT_HUNT`.
- **Fallback universal anti-`hiss` contra qualquer atacante (`yuna_catcoon_companion.lua`).** Removido `"catcoon"` de `UNSAFE_TARGET` (mantendo a proteção em `BattleTarget`) e adicionado `IsNonOwnerCombatAttacker` no evento `"attacked"`: qualquer atacante de combate que não seja a própria dona e esteja fora de `BattleTarget` (ex.: Catcoon de outro jogador ou em domesticação, torres, seguidores ou PvP), além de qualquer atacante em **Pacífico**, agora aciona `Flee()` em velocidade `2×` imediatamente, impedindo o *stun-lock* infinito em `hiss`.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`, `Remaining: False`).** `verify_mod.py`, sintaxe Lua 5.1 (`42` arquivos), suíte `en`/`pt_BR` (`210` textos), `test_yuna_balance.lua` em `en`/`pt_BR`, `CatcoonDuelAntiHiss` (`S0_SAVE_UPGRADE_200 165/165→165/215` com selvagem em `150 HP`, `S1_WIN 145.0/245.0`, `S1A_L1_WIN 50.0/200.0`, `S2_ASSIST_L4`, `S3_PEACEFUL_ANTIHISS`, `S4_UNIVERSAL_ANTIHISS`), `v206_Additions` (regressão completa) e `ForecastBench` com **`0` mortes em todas as `62` lutas de Forecast**: **`L1_FORECAST` `15W/2R/0D`** (`avgWinHP=72,6%`, ganhou `1_MOSQUITO`, `2_FROGS` e `3_BEES`), **`L10_FORECAST` `17W/5R/0D`** (`avgWinHP=78,5%`, ganhou `1_PIG`) e **`MIX_FORECAST` `16W/5R/0D`** (`avgWinHP=72,5%`).

## 2.0.61 — Autodefesa em Caçar, 100% XP por participação, carne de monstro no chão, rótulo da toca e kiting real

- **Autodefesa em Caçar (`yuna_catcoon_companion.lua`).** Quando um inimigo de combate que não é presa (ex.: `hound`, `spider`, `killerbee`) ataca o Catcoon domesticado primeiro em **Caçar** (`hunt = true`) sem a Yuna já estar em duelo com ele, o Catcoon agora avalia `HasHealthAdvantage` em vez de fugir automaticamente — se tiver vantagem (e não for abelha de Bee Box), sai do `hiss`, ativa o duelo de autodefesa e mantém o alvo mesmo sem a dona por perto (continuando a fugir contra bandos perigosos, vida baixa ou em **Pacífico**).
- **100% de XP por participação em batalha (`yuna_catcoon_companion.lua`).** Se o Catcoon acertar um inimigo (`onhitother`) nos últimos **`30 s`**, ele recebe **100% do `Progress.KillXP`** na morte do alvo mesmo que Yuna ou outra criatura dê o golpe final (inclusive se tiver recuado para o tronco), sem duplicar com a parte de `50%` dos abates solo da dona.
- **Coleta de carne de monstro no chão (`yuna_catcoon_companion.lua`).** Catcoons domesticados agora podem pegar `monstermeat` crua no chão pelo nó `"play"` da `catcoonbrain` (`ACTIONS.CATPLAYGROUND`), mantendo a tag `"monstermeat"` intacta, com recarga de `30 s` e ignorando iscas presas em armadilhas, carne cozida/seca e Catcoons selvagens.
- **Rótulo flutuante no tronco construído/reservado (`yuna_catcoon_home.lua`, `yuna_catcoon_companion.lua`, `yuna_strings.lua`, `modmain.lua`).** Troncos movidos ou reservados agora exibem um rótulo replicado acima da entrada (`"Casa do Catcoon"` / `"Catcoon's Home"` ou `"Casa de <Nome>"` / `"<Name>'s Home"`, respeitando filtro de texto nos clientes), ocultado em troncos selvagens, queimados ou destruídos e mantido enquanto o espírito descansa lá dentro.
- **Correção do *kiting* real em combate (`yuna_catcoon_companion.lua`, `yuna_projection.lua`).** Em `SGcatcoon`, Catcoons domesticados em combate ou recuo agora iniciam `WalkForward()` já em `walk_start` (removendo a pausa parada de `~0,27 s` do `walk_pre`) e liberam as tags `"busy"`/`"attack"` no frame `22` do estado `attack` (após o acerto no frame `16`). O passo de `FindSafeKitePoint` foi ajustado para **`2,2 u`** mantendo o alvo dentro do alcance de ataque (**`≤ 3,8 u`**), com `min_d >= 2,2` (`> cur_min_d + 0,25`) e janela mínima de cooldown de **`0,25 s`**. Benchmark A/B em servidor dedicado real (`120` lutas em `10` confrontos): **`30/30` vitórias** (contra `28/30` antes), `L10_PIG` subindo de `1/3` (`10 HP`) para **`3/3` (`41 HP`, `-1,7 s`)**, `L20_MERM` **`-2,4 s`** (`30,9 s → 28,5 s`), `L10_2FROGS` e `L1_2BEES` `+6,7 HP` e `L4_HOUND` mantido em **`3/3` (`65 HP`, `10,8 s`, `maxd 2,00 → 2,34`)**.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`).** `verify_mod.py`, sintaxe Lua 5.1 (`42` arquivos), suíte `en`/`pt_BR` (`208` textos), `v206_Additions` (`YTEST_SELFDEF_ENGAGE`, `YTEST_SELFDEF_WIN hp=45.0/165.0`, `YTEST_SELFDEF_2HOUNDS`, `YTEST_PARTICIPATION_XP 30`, `YTEST_MONSTERMEAT_PICKUP`, `YTEST_STUMP_LABEL`) e regressão completa `srvtest_xp_aura_spin.py`.

## 2.0.6 — Catcoon combatente tático (TTK × DPS, kiting seguro, agilidade por nível) e correções de Pacífico/abelhas/Livre

- **Cérebro tático: Forecast Discreto de Golpes + Guarda Anti-Rajada (`yuna_catcoon_companion.lua`).** `HasHealthAdvantage` agora roda em `O(N)` (custo desprezível, só em eventos de combate) com 4 camadas: (1) **Xeque-Mate** (finaliza alvo único que morre em 1 tapa antes de conseguir revidar); (2) **Guarda Anti-Rajada** (soma o dano de inimigos próximos com `GetCooldown() <= 0,9 s` para fugir antes de mordida dupla/tripla sincronizada, piso de segurança `max(15, 10% HP)`); (3) **Previsão Discreta de Golpes** por tempo real (`GetCooldown()`, `EffectiveMobCycle`, *kite* de abelha/mosquito e desconto de *hitstun* no alvo primário); e (4) **Calibração Adaptativa por DPS real (`4 s`)** comparada ao `init_dps` vivo (com fator médio de queda do bando) após ≥ 2 hits. `PickBestTarget` e o handoff pós-abate focam primeiro o inimigo engajado com menor `HP / DPS` e ignoram abelhas de Bee Box (`IsDomesticHomeCreature`).
- **Kiting lateral seguro no cooldown e fim do `hiss` pós-bote (`yuna_catcoon_companion.lua`, `yuna_projection.lua`).** Adicionado `FindSafeKitePoint` e nó tático antes de `ChaseAndAttack` na `catcoonbrain` para recuar `2,6 u` durante o cooldown (`≥ 0,45 s`) em terreno passável, **nunca avançando na direção de outro inimigo** (retorna `nil` se cercado). Em `pounceattack`, Catcoons domesticados não acionam mais `inst.hiss = true` aleatório.
- **Agilidade de combate por nível (`yuna_catcoon_progress.lua`, `yuna_catcoon_companion.lua`).** `Progress.AttackPeriod` reduz o intervalo de ataque de **`2,0 s` (Lv 1) até `1,6 s` (Lv 20)** em `Progress.Apply`. Em combate ativo (mutuamente exclusivo com o `2,0×` de fuga), o Catcoon recebe **`1,10×` (Lv 1) até `1,50×` (Lv 20)** de velocidade via `COMBAT_SPEED_KEY`.
- **Pacífico sem revide (`yuna_catcoon_companion.lua`).** Com **Pacífico** (`hunt = false`) ativo, `SetTarget` e `DoAttack` bloqueiam qualquer alvo (inclusive `bee` e demais `IsPrey`) e o evento `"attacked"` aciona `Flee()` contra qualquer atacante de combate válido em vez de revidar.
- **Presas perigosas fora de `IsPrey` e ajustes de bando (`yuna_catcoon_companion.lua`).** Adicionadas `"killer"`, `"scarytoprey"`, `"mosquito"` e `"bird_mutant_rift"` a `DO_NOT_HUNT`, incluído `"frog"` em `PACK_TAGS` e corrigido `HasHealthAdvantage` para checar `owner ~= nil` antes de comparar `combat.target == owner`.
- **Recuo em Caçar contra presas de combate (`yuna_catcoon_companion.lua`).** Em **Caçar** (`hunt = true`), `targetfn`, `DoAttack` e `"attacked"` exigem `HasHealthAdvantage` (Forecast Discreto + Guarda Anti-Rajada) contra qualquer `IsPrey` com dano (`defaultdamage > 0`, como abelhas selvagens e sapos).
- **Retorno automático para cura em Livre (`yuna_catcoon_routine.lua`, `yuna_catcoon_companion.lua`).** Em **Livre** com vida **≤ 40%** e tronco seguro disponível (inclusive imediatamente ao mudar para **Livre** pelo menu), `Routine.Outside` envia o Catcoon ao tronco com `bond.heal_to_full = true`, e `GoingHome` agenda `Routine.Recover` até encher a vida.
- **Ataque real contra voadores de combate `cattoyairborne` (`yuna_projection.lua`).** No `doattack` da `SGcatcoon`, Catcoons domesticados usam `attack` (corpo a corpo) ou `pounceattack` (à distância) em vez de `pounceplay` contra alvos `"cattoyairborne"` com dano (`bee`, `killerbee`, `mosquito`). Borboletas, brinquedos e Catcoons selvagens mantêm o `pounceplay` nativo.
- **Continuação de duelo em lutas contra grupo (`yuna_catcoon_companion.lua`).** Ao abater o alvo principal de um duelo (`_yuna_duel_target`), o Catcoon agora transfere automaticamente o foco para o próximo inimigo engajado de menor `HP / DPS` se `CanContinueDuel` permanecer verdadeiro, em vez de perder o duelo e recuar diante dos sobreviventes.
- **Validação local e em servidor dedicado real (`0 LUA ERROR`).** `verify_mod.py`, sintaxe Lua 5.1 (`42` arquivos), suíte `en`/`pt_BR` (`207` textos), upgrade real (`v2.0.5` → `v2.0.6`) e benchmarks completos de `102` lutas AI-vs-AI com `+4 s` de perseguição na fuga (**`0` mortes em todas as suítes**): **Lv 1** `12/15` vencíveis (`0` mortes, `71,0%` HP médio; venceu `1 hound`, `2 bees`, `2 killerbees`, `firehound`/`icehound`, `penguin`), **Lv 10** `16/18` vencíveis (`88,9%`, `0` mortes, `78,2%` HP médio; destravou `2 frogs` e `3 bees`) e **Lv 1–20 (`MIX`)** `15/16` vencíveis (`93,8%`, `0` mortes, `65,5%` HP médio).

## 2.0.5 — Recuo real do Catcoon sem stun-lock de hiss e com velocidade de fuga

- **Fim do stun-lock de `hiss` durante recuo e fuga (`yuna_projection.lua`, `yuna_catcoon_companion.lua`).** No DST vanilla, `catcoon.lua` força `sg:GoToState("hiss")` (estado `"busy"` com parada física e 3 animações) sempre que o Catcoon leva golpe sem alvo. Como `Flee()` limpa o alvo para evitar revidar, ele ficava preso em `hiss` até morrer. Agora `Spirit.ConfigureCatcoon` ignora `"hiss"` quando o Catcoon domesticado está em `retreating`, `_yuna_homebound` ou em fuga (`_yuna_evade_target` ativo) — sem limpar a ação `GOHOME` em buffer — e `Flee()` encerra imediatamente um `"hiss"` já iniciado no primeiro golpe. Catcoons selvagens e domesticados calmos mantêm o comportamento nativo.
- **Velocidade de fuga `2×` (`3 → 6`) ao recuar (`yuna_catcoon_companion.lua`, `yuna_catcoon_bond.lua`, `modmain.lua`).** Adicionado `RETREAT_SPEED_MULT = 2.0` via `SetExternalSpeedMultiplier("yuna_catcoon_retreat", 2.0)` enquanto o Catcoon domesticado recua para o tronco (`bond.retreating and _yuna_homebound`) ou foge sem tronco (`EvadeTarget ~= nil`). O multiplicador é sincronizado e removido automaticamente em `GoingHome`, `Command`, expiração da fuga, `yuna_pilot_changed`, `enterlimbo`, `death`, `Refresh`, `Tick` (`Bond.OnRetreatChanged`) e perda/queima do tronco na `catcoonbrain`.
- **Documentação atualizada (`FICHA_YUNA.md`, `YUNA_GUIDE.md`, `README.md`, `FALAS_YUNA.*`).** Registradas as duas correções de recuo do Catcoon na ficha e no guia.

## 2.0.4 — XP do Catcoon por vida + 50% dos abates, Carinhoso sem queda brusca, sono no caminho e giro do Mosling

- **XP do Catcoon por vida máxima e compartilhamento de 50% (`yuna_catcoon_progress.lua`, `yuna_catcoon_companion.lua`, `yuna.lua`).** Abates próprios do Catcoon agora rendem `1,6 × √VidaMáx` (arredondado, `×1,5` para chefes `epic`, limitado entre `2` e `600`, excluindo jogadores, paredes, estruturas, companheiros, alvos `nolife`, Abigail, lacaios das sombras e balões). Qualquer abate feito pela Yuna em qualquer lugar — incluindo corpo a corpo, sangramento feral, animais possuídos que não sejam o próprio Catcoon, com o companheiro dentro do tronco fechado ou nas Cavernas (acumulado e entregue ao voltar à superfície) — concede **50% desse XP** sem duplicação.
- **Personalidade Carinhoso (`yuna_catcoon_companion.lua`).** A aura de cochilo subiu de `1/60` para **`8/60` (`+8` sanidade/min)** com `max_distsq = 64` e queda suave (`100%` até `6 u`, queda gradual até `8 u`), sem o colapso de `1/distância²`. O `playerprox` não acorda o Catcoon domesticado quando a própria dona se aproxima (estranhos e Catcoons selvagens continuam acordando), e cochilos estão liberados tanto em **Ficar** quanto em **Livre**.
- **Catcoon não dorme mais no caminho para casa (`yuna_catcoon_companion.lua`).** `sleeper:SetSleepTest` agora bloqueia o fallback para o `SleepTest` nativo sempre que `_yuna_homebound`, `bond.retreating`, `_yuna_move`, `_yuna_fetch_ball`, `EvadeTarget`, `_yuna_pilot` ou o menu aberto estiverem ativos.
- **Giro do Mosling em possessão (`yuna_projection.lua`).** `DriveSpinning` permite mover e virar com WASD durante `spinning` (`SetMoveDir` + `RunInDirection`), acerta alvo clicado, último alvo atacado ou inimigo hostil/em combate de perto sem exigir `need_target`, e salva/restaura `keeptargetfn` do `mossling` ao soltar a posse.
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Upgrade de save real (`v2.0.3` → `v2.0.4`) e regressão completa: `YTEST_P1_SAVED OK`, `YTEST_AURA_PROX: PASS`, `YTEST_HOME_SLEEP: PASS`, `YTEST_XP_SHARE: PASS` e `YTEST_MOSSLING_SPIN: PASS`.

## 2.0.3 — Proteção das abelhas de Bee Box e trava defensiva na possessão

- **Abelhas de Bee Box protegidas do Catcoon companheiro (`yuna_catcoon_companion.lua`).** Adicionado `IsDomesticHomeCreature(target)` verificando se `homeseeker.home` possui as tags `"beebox"` ou `"playerowned"` (cobre a Bee Box dos jogadores e a da Pearl). O filtro foi aplicado em `IsPreyType` (bloqueando `targetfn`, `SetTarget` e `DoAttack`), em `ReactToOwnerCombat` (se uma abelha de Bee Box picar Yuna, o Catcoon não inicia duelo nem foge) e no nó `"play"` da `catcoonbrain` (bloqueando o pulo `ACTIONS.CATPLAYAIR` para Catcoons domesticados). Catcoons selvagens e a caça a abelhas de colmeia natural (`beehive`) permanecem inalterados.
- **Trava defensiva em `AttachFromSpirit` (`yuna_projection.lua`).** Após `AttachAnimal(player, target)`, agora verifica `IsEntity(vessel) and vessel.prefab == "yuna_spirit"` antes de chamar `:Dissipate()`/`:Remove()` — prevenindo `LUA ERROR` caso o espírito seja invalidado por listeners durante a posse ou remoção acidental de entidade diferente de `yuna_spirit` (mesma proteção aplicada a `EndProjection` na `1.9.77`).
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Incluindo **upgrade de save real** (`v2.0.2` → `v2.0.3`) com `Mochi` (nível 20, XP `12`, confiança `100`, `9` vidas, em tronco movido): `SAVE_UPGRADE: PASS`, `BEEBOX_PROTECT: PASS`, `WILD_BEE_HUNT: PASS` e `SPIRIT_POSSESS: PASS`.

## 2.0.2 — Catcoon em Seguir sai do tronco junto com Yuna

- **Correção em `ReleaseFollowingCatcoon` (`yuna_burrow.lua`).** Quando o Catcoon já estava descansando dentro do tronco oco (normal ou movido com o Kit de Mudança), Yuna entrava, mudava a ordem para **Seguir** e saía antes dele caminhar para fora, `_yuna_den_follow` continuava `nil` e `Close` guardava o Catcoon de volta. Agora, quando a própria dona (`bond.owner == player.userid`) sai com o Catcoon em ordem **`follow`**, ele sai imediatamente junto para a superfície — mantendo `Stay`, `Free` e `Go Home` lá dentro e impedindo que convidados levem o Catcoon da dona.
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Incluindo **upgrade de save real** (`v2.0.1` → `v2.0.2`): mundo salvo na `2.0.1` com `Mochi` (nível 20, XP `12`, confiança `100`, `9` vidas, em tronco movido) recarregado intacto (`SAVE_UPGRADE: PASS`), além de `FOLLOW_CRAFTED_EXIT: PASS`, `STAY_INSIDE_OK: PASS` e `GUEST_NO_STEAL: PASS`.

## 2.0.1 — Correção da cura no tronco movido e virada do dia

- **Correção crítica: tronco movido com o Kit de Mudança apagava a cura.** Em `yuna_catcoon_home.lua`, o evento `childgoinghome` dentro de `Reserve` salvava `state.health` antigo e, ao sair do tronco (`spawner.onspawned`), sobrescrevia a vida já curada por `Bond.Restore`. O listener foi removido e o fallback legado `state.health` agora só roda se o vínculo não tiver `bond.stored_hp`, sendo limpo em seguida.
- **Correção na virada da meia-noite (`ms_cyclecomplete`).** Conferido em `scripts/components/clock.lua` do DST: `_world:PushEvent("ms_cyclecomplete", _cycles:value())` dispara na hora da virada, enquanto `TheWorld.state.cycles` só atualiza no frame seguinte via `cycleschanged`. `Routine.Now()` agora escuta `ms_cyclecomplete` uma única vez em `TheWorld` e `Bond` reutiliza `Routine.Now()`, evitando que `elapsed` zere se o Catcoon sair do tronco no mesmo tick em que o dia vira.
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Testado com pasta temporária `yuna_nekomimi_srvtest` (removida ao final) confirmando os 3 cenários no nível 20 (`227,5 / 455 HP`, espera de `240 s`): tronco normal acordado (`auto=true`, `out_hp=455,00/455`), tronco fora de tela/dormindo cruzando a meia-noite (`now=244,2->484,2`, `queued=true`, `out_hp=455,00/455`) e tronco movido com o Kit de Mudança (`house_health=nil`, `out_hp=455,00/455`).

## 2.0.0 — Lançamento Público (Steam Workshop)

- **Marco de lançamento público:** consolida mais de 100 versões de desenvolvimento, testes automatizados em inglês e português (`en` e `pt_BR`), servidores dedicados isolados (`0 LUA ERROR`) e sessões reais em multiplayer.
- **Yuna — Postura Selvagem, Capuz e Dieta:** atributos configuráveis (`150/150/150`, `100` mana/estamina), postura de quatro (`Z`) com visão noturna, garras e sangramento (`27,2`/`34` de dano, `15%` de chance de erro por ser cega de um olho), capuz retrátil (`H`, `70%` contra chuva), dieta carnívora com exceção de mel e receitas das duas varas de pesca liberadas desde o início.
- **Projeção Espiritual, Possessão, Blink e Guizo:** projeção (`X`) viva e fantasma com HUD próprio de vida e recargas, Blink (`Botão do Meio`), Meditação (`V`), recarga do Guizo (`Shift + V`) e retorno de emergência (`1 HP`, `20` de sanidade, bloqueios `90%/80%/70%` por `5 min`).
- **Tocas Exploráveis:** tocas de coelho, montinhos de toupeira e troncos ocos de Catcoon com salas virtuais próprias e convite para aliados (`Shift + botão direito` por `10 s`).
- **Companheiro Catcoon:** Bolinha de Palha, confiança até `20/dia` (com proteção de progresso `-10` em morte selvagem), Coleira do Vínculo (`Follow` acompanhando no próprio tronco, `Stay`, `Free` e `Go Home` com descanso até vida cheia), `4` personalidades com decaimento diário no piso `6`, progressão até nível `20` (`455 HP`, `44` de dano), regeneração proporcional (`100%` em `1` dia no cochilo ou tronco), `+20 HP` ao dar carne ou peixe, Kit de Mudança e sistema de vidas/ritual espiritual.
- **Idiomas e Pacote Público:** inglês padrão e português do Brasil (`207` textos em paridade), com `93` arquivos de execução limpos sincronizados em `yuna_nekomimi_public`.

## 1.9.84 — Regeneração proporcional do Catcoon (100% em 1 dia)

- **Regeneração proporcional à vida máxima.** O cochilo leve e o descanso dentro do tronco oco (aberto ou fechado) agora recuperam **100% da vida máxima em 1 dia de jogo (`480 s`)** independentemente do nível — `maxhealth / 480` por segundo (~`1,04%` a cada `5 s`, metade da vida em meio dia). No nível 1 (`150 HP`), cada tick cura `1,5625 HP`; no nível 20 (`455 HP`), `~4,74 HP`. Adicionado `Progress.MaxHealth(bond)` para calcular a taxa correta antes de `Progress.Apply` ao sair do tronco fechado.
- **Voltar para casa com tempo proporcional.** `Companion.GoingHome` agora agenda `Routine.Recover` por `math.ceil(missing / max * TUNING.TOTAL_DAY_TIME)` segundos (ex.: faltando 50% da vida em qualquer nível = `240 s`, meio dia).
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Testado com pasta temporária `yuna_nekomimi_srvtest` (removida ao final) confirmando: `Y1984_FEED` (`100 -> 100 -> 120 -> 140 -> 150`), regeneração proporcional no nível 1 acordado no tronco aberto (`120 -> 124,6875` em 3 ticks), **Voltar para casa** no nível 20 a 50% (`227,5 / 455 HP`, espera de `240 s`, retorno com `455,00 / 455 HP` e `stored_at == nil`), e `CanLeave` bloqueado enquanto ferido com `heal_to_full` até receber **Seguir**.

## 1.9.83 — Cura do Catcoon no tronco oco e com carne/peixe

- **Regeneração dentro do tronco oco (`+1 HP` a cada `5 s`).** Descansar no tronco oco agora regenera vida na mesma taxa do cochilo leve (`+1 HP` a cada `5 s`), tanto no tronco fechado (`bond.stored_at` em `Bond.Move`/`Bond.Restore`, limpo em `Progress.OnDeath`) quanto no tronco aberto visitado (`cat._yuna_den_home`, sem curar em dobro caso esteja cochilando lá dentro).
- **Cura ao dar carne ou peixe (`+20 HP`).** Entregar carne ou peixe (`kind == "meat" or kind == "fish"`) a um Catcoon domesticado agora cura **`+20` de vida** (`yuna_catcoon_feed`, limitado à vida máxima e ignorado se hostil ou em presentes não comestíveis de colecionador).
- **Voltar para casa mantém o Catcoon ferido descansando até a vida cheia.** Ao usar **Voltar para casa** com o Catcoon ferido, `Routine.Recover` (`bond.heal_to_full`) segura o morador dentro do tronco até recuperar 100% da vida (no tronco aberto ou fechado) ou até receber ordem **Seguir** (ou atingir vida cheia por alimentação/tick).
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Testado com pasta temporária `yuna_nekomimi_srvtest` (removida ao final) confirmando: presente de colecionador (`petals`) sem curar (`100 -> 100`), carne/peixe/carne de monstro curando `+20 HP` com teto (`100 -> 120 -> 140 -> 150`), regeneração acordado no tronco aberto (`120 -> 123` em 3 ticks), **Voltar para casa** no tronco fechado segurando até `200 s` e devolvendo com `150 HP` (`stored_at == nil`), e `CanLeave` bloqueado enquanto ferido com `heal_to_full` até receber **Seguir**.

## 1.9.82 — Seguidor nas tocas, acompanhamento no tronco, distância de Follow e caça em Livre

- **Correção crítica: seguidores não teletransportam mais para dentro de tocas virtuais.** `Burrow.BlockFollowerPorting` (`AddComponentPostInit("follower")`) e `PauseFollowerLeashing`/`ResumeFollowerLeashing` pausam o leashing nativo do DST (`Follower:TryPorting`) enquanto o líder estiver dentro de uma toca (`_yuna_burrow ~= nil`). Isso corrige o erro `"I can't do that."` ao abrir o menu do Catcoon (`_yuna_den_home ~= player._yuna_burrow`) e impede seguidores de ficarem presos fora do mapa.
- **Catcoon em `Follow` entra no próprio tronco oco com Yuna.** Ao entrar no tronco oco dele enquanto ele está em `follow` (até 24 unidades da entrada), `BringFollowingCatcoon` o traz para dentro como morador interativo (`_yuna_den_home = exit`, `_yuna_den_follow = player`), onde o menu e as interações funcionam normalmente. Ele permanece lá enquanto Yuna estiver visitando e sai junto com ela ao voltar à superfície — a menos que receba ordem **Ficar**, **Livre** ou **Voltar para casa**.
- **Distância de `Follow` ajustada.** O nó `Follow` da `catcoonbrain` agora usa `max_dist = 8` e `target_dist = 4` (em vez dos `25`/`6` nativos do DST) apenas para Catcoons vinculados seguindo Yuna, mantendo o comportamento vanilla para outros jogadores.
- **Caça em modo `Livre` corrigida.** Removida a exigência de `NearbyOwner(inst)` em `combat.targetfn` e ampliado o raio de busca de `6` para `12` unidades, permitindo que o Catcoon em `Hunt` (inclusive em `Free` longe da dona) persiga e ataque coelhos e pássaros no chão.
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Testado com pasta temporária `yuna_nekomimi_srvtest` (removida ao final) confirmando: leashing pausado em toca de coelho; entrada e saída acompanhando Yuna no próprio tronco oco (`Companion.Menu == true`, `CanLeave == false` durante a visita); `Free` dentro do tronco mantendo `childreninside = 1`; `Follow` em `4`/`8` para Yuna (`6`/`25` para Wilson); e `Free + Hunt` mirando `crow` no chão a 9 unidades com Yuna a 30 unidades (ignorando pássaro voando).

## 1.9.81 — Presentes de colecionador, limites diários equilibrados e decaimento de personalidade

- **Presentes de colecionador dão confiança sem ir para a toca.** Entregar pétalas, pinha, bolota, cone de graveto ou pedra ao Catcoon agora soma **+1 de confiança** (até **3×/dia**, respeitando o teto geral de `20`/dia), além de manter o treino de *Collector*. Um wrapper em `trader.AcceptGift` intercepta apenas a inserção daquele presente para consumi-lo direto sem entrar nem empilhar no inventário do Catcoon ou no depósito do tronco oco, preservando itens já guardados e o `Routine.StoreToy` caso o presente conclua a domesticação. Adicionada a fala `bond_gift` nos dois idiomas.
- **Limites diários de confiança alargados.** Para permitir fechar os `20` pontos diários já no início (antes do carinho em 40 de confiança) sem depender de todas as fontes no mesmo dia, os limites passaram para: **carne 2× (+2 cada)**, **peixe 2× (+4 cada)**, **companhia por 60 s 2× (+2 cada)** e **presentes 3× (+1 cada)**, mantendo buscar 3× (+2 cada) e carinho 3× (+2 cada) dentro do teto de `20`/dia.
- **Decaimento diário de personalidade.** Em `yuna_catcoon_companion.lua`, cada categoria acima de `6` pontos passa a perder **1 ponto por dia perdido** sem praticar a atividade correspondente, travando no piso mínimo de **`6` pontos** (`HABIT_FLOOR = 6`). Categorias abaixo de `6` não sofrem decaimento, e a personalidade ativa pode trocar naturalmente em mundos longos.
- **Validação em servidor dedicado real (`0 LUA ERROR`).** Testado com pasta temporária `yuna_nekomimi_srvtest` (removida ao final) confirmando isolamento de presentes no inventário do Catcoon e da toca (`rocks=3`, `flint=1`, zero vazamento), limites diários (`carne 2×`, `peixe 2×`, `companhia 2×`, `presentes 3×`, teto `20`/dia), `Routine.StoreToy` ao domesticar com presente e decaimento diário travado no piso `6` com troca para `collector`.

## 1.9.80 — Progresso preservado na morte do Catcoon em domesticação

- **Progresso de domesticação preservado (`-10` de confiança).** Quando um Catcoon ainda não domesticado (`not bond.owner`) morre com seu tronco oco intacto, ele perde apenas **10 de confiança** (uma única vez, independentemente da ordem dos eventos `death` e `onchildkilledfn`) e o vínculo restante (incluindo `_yuna_fetch_trust`) fica salvo no tronco para o próximo Catcoon. Se a confiança chegar a `0` ou se o tronco queimar, o vínculo é limpo. A morte continua consumindo uma vida selvagem do tronco e mantendo a chance normal de drop de Fragmento da Alma.
- **Sanidade no retorno de emergência.** O retorno de emergência agora volta com **20 de sanidade** (além de 1 HP), e o bloqueio temporário de sanidade passou de 90% para **80%** (teto inicial de 30 em 150 base, ou 25–40 nas demais opções configuráveis), com overlay da barra e tooltips atualizados.
- **Limite diário de confiança do Catcoon aumentado para 20.** `DAILY_LIMIT` subiu de `10` para **`20` pontos por dia** por dupla (somando exatamente buscar `+6`, carne `+2`, peixe `+4`, carinho `+6` e companhia `+2`), com os textos `+/20` atualizados ao examinar o Catcoon e no painel da coleira.

## 1.9.79 — Varas de pesca iniciais, carinho oculto quando esgotado e pausa segura no menu do Catcoon

- **Varas de pesca liberadas desde o início.** Yuna já conhece as receitas originais de `fishingrod` e `oceanfishingrod` (`Builder:AddRecipe` no spawn, `OnLoad` e `ms_playerseamlessswaped`), sem precisar de Máquina de Ciência, sem dar sanidade grátis de protótipo e sem afetar outros personagens. Ambas aparecem na aba de personagem da Yuna sem duplicar receitas.
- **Carinho oculto quando não há mais ganho no dia.** Tanto a ação de botão direito (`yuna_pettable`) quanto o botão de carinho no menu da coleira (`yuna_catcoon_panel.lua`) somem automaticamente quando não resta ganho elegível de confiança ou satisfação no dia, reaparecendo na virada do dia (`WatchWorldState("cycles")`) ou se confiança/satisfação caírem.
- **Pausa segura do Catcoon com o menu aberto.** Enquanto o menu da coleira está aberto, o Catcoon para e olha para Yuna por até 30 s via nó de prioridade na `catcoonbrain` abaixo de pânico e fuga (nunca `StopBrain`), cancelando imediatamente ao fechar (`OnDestroy` com guard para desconexão/troca de shard), enviar ordem, afastar-se, entrar em combate/perigo, morrer, entrar no tronco ou ir para limbo.

## 1.9.78 — Carinho no Catcoon (3×/dia) e hover de fantasma sem piscada

- **Carinho no Catcoon até 3× por dia.** Fazer carinho em um Catcoon (a partir de 40 de confiança ou já domesticado) agora soma `+2` de confiança e `+5` de satisfação até **3 vezes por dia** (`DAILY_CAP.pet = 3` em `yuna_catcoon_bond.lua`), mantendo o limite geral de `10` pontos diários por dupla.
- **Hover no modo fantasma sem piscada.** Removido o texto principal de fallback colorido em `yuna_spirit_controls.lua` ao passar o mouse sobre criaturas possuíveis como fantasma; agora aparece apenas o texto nativo do jogo (ex.: `Haunt Catcoon`) acima da dica de botão direito para possuir, mantendo `M1` e `Espaço` intactos para `Haunt`.

## 1.9.77 — Correção crítica da saída de possessão como fantasma e QA completo

- **Correção crítica: saída de possessão como fantasma apagava o hospedeiro.** Introduzido na `1.9.63` (commit `800fb82`), `LeaveHost` chamava `ReleaseAnimal` (que zerava `session.animal = nil` sem limpar `session.vessel`) e, no modo fantasma, chamava `Spirit.Return` → `GoToState("appear")` → `EndProjection`. Com `session.animal == nil`, `EndProjection` entrava no `elseif IsEntity(session.vessel)` e executava `session.vessel:Remove()` diretamente na criatura possuída (afetando clique direito, `enterlimbo` e `riderchanged` em qualquer hospedeiro possuído como fantasma, e podendo descontar vidas em `catcoonden` ou apagar um Catcoon domesticado).
- **Correção estrutural em `yuna_projection.lua`.** `ReleaseAnimal` agora limpa `session.vessel = nil` quando `session.vessel == animal`, e `EndProjection` restringe `:Dissipate()`/`:Remove()` estritamente a `session.vessel.prefab == "yuna_spirit"`. Além disso, `EndProjection` salva a última posição do hospedeiro antes de `ReleaseAnimal` para que sair como fantasma via `X` também reapareça na posição correta, e `FloatFree` trata eventual falha de `SpawnPrefab("yuna_spirit")`.
- **QA completo em servidor simulado.** Todos os 7 módulos (atributos/dieta/capuz, postura selvagem/garras/proteção do Catcoon, Blink/meditação/recarga do Guizo, projeção/possessão viva e fantasma com regressão de 10+ espécies, fantasma/Guizo/exaustão, tocas/salas virtuais e ciclo completo do companheiro Catcoon) validados em servidor dedicado headless do DST com `0 LUA ERROR`.

## 1.9.76 — Correções de edge-cases médios e proteção defensiva

- **Grassgator (`dive`) e Shark (`leap`).** O especial `dive` do `grassgator` agora só é liberado na superfície e com `amphibiouscreature.in_water == true`, evitando o loop infinito de busca por água rasa em terra ou nas cavernas. No `shark`, `readytoswim` é limpo antes do estado `leap` para impedir que o stategraph nativo acione `findwater()` em mapas sem água.
- **Reanimação durante possessão.** `EndProjection` e `Spirit.return_state.onexit` não reativam o `playercontroller` se o jogador já estiver com a tag `reviving` (evitando interferir em `OnRespawnFromGhost`). `Spirit.return_state.onexit` também valida `playercontroller.classified`.
- **Listeners de fantasma/revive e Wonkey.** Os listeners de `respawnfromghost`, `ms_respawnedfromghost` e `ms_becameghost` foram movidos de `OnLoad` para `master_postinit` em `yuna.lua` para registrar apenas uma vez por instância, com tratamento de `ms_playerseamlessswaped` ao retornar de Wonkey.
- **Bolinha de Palha em voo (`Fetch.Stop`).** O novo helper `CancelFlight` cancela `_yuna_land_task`, limpa `_yuna_landing` / `_yuna_fetch_return`, chama `complexprojectile:Cancel()` quando ainda é `activeprojectile` e restaura a pickupabilidade mesmo quando `_yuna_fetch` é `nil`. `Launch` também cancela tarefa anterior e verifica `activeprojectile` antes de `Hit()`.
- **Tocas e ambiente (`VirtualRoomSet` / `burrow_environment`).** `Leave` agora chama `exit.components.virtualroomset:OnPlayerLeft(player)` imediatamente ao sair de tocas com vários visitantes; `Open` valida `hole._yuna_exit:IsValid()`, `Close` protege `manager`, `SetUnderground` checa `controller.classified`, `CloseView` valida `TheWorld` e `yuna_burrow_environment.lua` protege `TheWorld`, `TheFocalPoint`, `ambientsound`, `ambientlighting`, `light_loop` e `sound`.
- **Compatibilidade defensiva com mods e widgets.** Guards adicionados em `DropShadowTarget` (não forçar `"idle"` em entidade morta), `ReleaseShadowAggro`, `ConfigureCatcoon`, `StopAttackChase`, `DriveAnimal`, `BlinkAnimal`, `yuna_spirit` (`AttachToHost`), `yuna_mana_badge`, `yuna_stamina_badge`, `yuna_animal_health_badge`, `yuna_clothing` (`clothing_names` / `symbol_overrides`) e `yuna_catcoon_routine.Rank` (clamp `1..6`).

## 1.9.75 — Correções preventivas de estabilidade e multiplayer

- **Catcoon em duelo (`Flee` / `keeptargetfn`).** Evita `LUA ERROR` quando o Catcoon morre no mesmo frame em que encerra um duelo (quando `_yuna_bond` já foi limpo por `Forget`).
- **Saves antigos/parciais e guards.** `GiftTimer`, `CheckCare`, `GetRecord`, `UpdateYunaMana`, `CalcDamage`, `PickRandomGift` e `sanityaura.aurafn` agora protegem contra `gift_due`, `fed`, `bond.players` e `observer` ausentes. `Wander` retorna `nil` quando não há coleira/posição definida.
- **Replicação do nome no multiplayer.** `cat:AddComponent("named")` agora é anexado na inicialização do Catcoon (`Companion.Attach`) em vez de em runtime ao equipar a coleira, evitando divergência de netvars para clientes remotos.
- **Aves possuídas e projeção.** `ReleaseAnimal` não força mais `glide` em aves mortas ou em limbo; `bird_fly_state` salva e restaura a `CollisionMask` original da ave em `onexit` e protege `DynamicShadow`/`flyaway`. `OnDespawn` encerra a projeção imediatamente sem iniciar animação de retorno durante migração de shard, `EndProjection` verifica `playercontroller.classified` e `FloatFree` usa fallback de posição.
- **Tocas e controles.** `Burrow.BlockRecipePlacement` é idempotente e reaplicado em `AddPrefabPostInit("world")` após o carregamento de `components/map.lua`. `KEY_SPIRIT` ganhou verificação de tecla não nula, `UpdateHover` exige `player.prefab == "yuna"` no ramo fantasma e checa `player.HUD.controls`, `Fetch.ConfigureBrain` valida `IsYuna(owner)` e `yuna_skills.lua` protege `attacker`/`target` inválidos no sangramento e no FX de 3º golpe.

## 1.9.74 — Proteção do Catcoon, item na mão no modo selvagem, meditação, coleira e aviso do Blink

- **Catcoon em domesticação protegido.** Catcoons com confiança maior que `0` ou já domesticados recebem a tag `yuna_catcoon_bonding`, e `TargetForceAttackOnly` impede o ataque por clique esquerdo tanto com garras quanto com armas. O clique esquerdo examina a confiança; atacar exige `Ctrl + clique`.
- **Item na mão no modo selvagem (`Z`).** Entrar de quatro não guarda mais o item equipado, e equipar uma arma ou ferramenta não desfaz a postura. Com item na mão, Yuna usa o alcance/dano da arma e não ativa garras nem **Garras Sangrentas**.
- **Meditação (`V`) balanceada.** Com a vida cheia, regenera mana (`+1,5/s`), estamina (`+4/s`) e sanidade (`+2,5/min`) sem gasto extra de fome. Quando está ferida e com fome disponível, curar até `+0,5` HP/s consome **`2,5` de estamina/s** (`TUNING.YUNA_MEDITATE_HEAL_STAMINA_COST`) e apenas **`0,1` de fome extra/s** (`TUNING.YUNA_MEDITATE_HUNGER_COST`). Ao zerar a estamina, a cura pausa até recuperar.
- **Aviso ao usar a Coleira do Vínculo cedo demais.** Clicar com o botão direito com a coleira em um Catcoon ainda não domesticado mantém o item no inventário e exibe o progresso de confiança (`X/100`), ou avisa se o Catcoon pertencer a outra pessoa / se Yuna já tiver outro companheiro.
- **Efeito visual de Blink pronto.** Ao encerrar a recarga de `4 s` no corpo normal, um pulso breve de partículas azuis (`yuna_blink_ready_fx`, no mesmo estilo da meditação) avisa que o Blink está disponível novamente.

## 1.9.73 — Craft da Coleira do Vínculo disponível desde o início

- **Coleira do Vínculo (`yuna_catcoon_collar`).** A receita agora usa `builder_tag = "yuna"` e fica visível na aba da Yuna e em Ferramentas desde o início da partida. O uso continua exigindo um Catcoon domesticado (100 de confiança).

## 1.9.72 — Ajuste da meditação

- **Meditação (`V`).** Recuperação de mana ajustada de `+3,5/s` para **`+1,5/s`** (`TUNING.YUNA_MEDITATE_MANA_RATE`) e recuperação de estamina ajustada de `+10/s` para **`+4/s`** (`TUNING.YUNA_MEDITATE_STAMINA_RATE`, com seta de ganho simples no medidor). Sanidade (`+2,5/min`), cura (até `+0,5/s` com fome disponível) e gasto extra de fome (`−0,5/s`) permanecem iguais.

## 1.9.71 — Ajustes de Blink, postura selvagem e carne de monstro

- **Blink (`Mouse 3`).** Custo aumentado de 10 para 20 de mana e recarga compartilhada aumentada de 1,5 s para 4 s (`TUNING.YUNA_BLINK_MANA_COST` e `TUNING.YUNA_BLINK_COOLDOWN`). A barra de possessão agora escurece o ícone abaixo de 20 de mana.
- **Postura selvagem (`Z`).** Velocidade padrão reduzida de +40% para +25% e dano bônus reduzido de +50% para +25% (`TUNING.YUNA_FERAL_DAMAGE_MULT`), levando as garras base de 40,8 para 34 de quatro. As **Garras Sangrentas** foram parametrizadas (`TUNING.YUNA_BLEED_DPS` e `TUNING.YUNA_BLEED_TICKS`) e ajustadas de 6 para 4 de dano/s por 4 s.
- **Carne de monstro.** Removido `strongstomach` para permitir o cálculo nativo de sanidade no DST, mantendo dano zero à vida e aplicando metade da perda normal de sanidade (`TUNING.YUNA_MONSTER_MEAT_SANITY_MULT`), inclusive quando consumida crua.

## 1.9.70 — Ícone de estamina e falas do Catcoon

- O medidor de estamina usa um [raio dourado desenhado por código](tools/yuna_stamina_icon.png). A moldura e a seta de ganho ou gasto do DST foram preservadas.
- Atualiza três falas em português sobre a devolução da bolinha, o pedido de desculpas e o novo lar do espírito. As três falas estão no [catálogo de revisão](FALAS_YUNA.md).

## 1.9.69 — Fome na corrida, idioma e medidores

- Correr de quatro consome fome a 2× a taxa normal. Parada de quatro, Yuna usa o valor configurado, por padrão 1,15×. A taxa volta ao normal ao sair da postura. O custo de estamina permanece igual.
- No menu do anfitrião, os textos da Yuna acompanham o idioma salvo ao reabrir a configuração. Os botões do jogo e o sufixo do título mantêm o idioma do DST.
- Sem números embaixo dos medidores, mana e estamina ficam a 74 unidades de distância no HUD padrão. Com a placa numérica do Combined Status, o espaço mínimo continua em 96. A estamina abre espaço para o medidor de barco ao embarcar.
- Testes locais cobrem os dois idiomas, as transições de gasto de fome e os layouts com e sem números. A conferência visual no cliente permanece pendente.

## 1.9.68 — Bolinha de Palha e espírito do Catcoon

- Corrige a Bolinha de Palha invisível na mão. A peça equipada agora cobre os quadros 0 a 2 de `swap_object`, incluindo o quadro 1 usado nas animações de repouso, corrida e arremesso. O encaixe foi deslocado para deixar a bola visível entre os dedos.
- A bolinha ficou 50% maior na mão, no chão, em voo e quando o Catcoon a carrega. O ícone de inventário, o alcance e a física do lançamento continuam iguais.
- Aumenta em 50% o espírito do Catcoon na morte e no ninho. O Fragmento de Alma, a transparência e o tempo de desaparecimento continuam iguais.
- A verificação do pacote confere os quadros visíveis da mão e a escala da bola parada e girando. As animações nativas foram conferidas fora do jogo. Falta validar no cliente.

## 1.9.67 — Orelhas de perfil e prévias

- A orelha mais próxima aparece sobre a mecha arrepiada, com a base entre os fios. A orelha do fundo recuou 4 pixels e continua atrás do cabelo.
- As imagens dos guias, as animações e a folha de peças foram atualizadas. O gerador da folha agora inclui as variações de torso da corrida e as peças de braço usadas com roupas.
- A distância mínima de 96 unidades entre mana e estamina da versão 1.9.66 foi mantida. O teste agora também verifica a folga entre a placa numérica e o círculo de estamina nos dois layouts do Combined Status 1.9.8.
- Conferidos o deslocamento e a ordem das camadas no Spriter, as prévias em pé e de quatro e o pacote de animação recompilado. A validação no jogo fica pendente.

## 1.9.66 — Configuração, HUD e dieta

- Mel e alimentos que o jogo identifica como derivados de mel são a única exceção fora da carne na dieta da Yuna. O bônus de carne continua reservado à categoria carne.
- Encurta opções e dicas do menu em inglês e português do Brasil. A opção padrão é identificada na dica para liberar espaço na linha.
- Mana e estamina têm espaço para os números abaixo dos medidores no Combined Status, inclusive quando o mod desloca a sanidade.
- A dica informa que Aplicar salva as escolhas e que elas passam a valer ao reabrir o mundo. Os valores e as escolhas gravadas mantêm as mesmas chaves.

## 1.9.65 — Itens e atributos na seleção

- O Guizo Espiritual carregado aparece na fileira de itens iniciais. A Yuna equipa o único guizo entregue na criação da personagem.
- A seleção da Yuna mostra os valores de mana e estamina abaixo da dificuldade de sobrevivência, em inglês e português do Brasil.

## 1.9.64 — Guizo Espiritual na seleção da Yuna

- A primeira característica na seleção informa que Yuna começa com o Guizo Espiritual. A biografia indica que ele começa carregado e serve para reviver pelos próprios ossos. Os dois textos estão disponíveis em inglês e português do Brasil.

## 1.9.63 — Progressão do Catcoon até o nível 20

- A progressão inicial mantém os valores da versão anterior. Depois do nível 10, o custo sobe para 160 XP no nível 11 e cresce 24 XP por etapa.
- No nível 19 ele chega a 420 de vida e pode aceitar um duelo com uma Aranha Guerreira isolada de 400 HP. O teto do nível 20 é 455 de vida e 44 de dano base. A regra de matilha e o recuo continuam valendo. A [ficha](FICHA_YUNA.md#nível-do-catcoon) lista o XP acumulado e o número de presas por nível.

## 1.9.62 — Níveis e combate do Catcoon

- O companheiro ganha 8 XP ao abater uma presa comum ou 20 XP ao dar o último golpe em um inimigo que enfrenta ao ajudar Yuna. O painel mostra nível, XP e vida. Cada nível sobe 5 de vida máxima e 1 de dano, até o nível 10. A morte custa um nível, com mínimo 1.
- Em Caçar, ele só enfrenta inimigos fora da caça comum ao ajudar a dona e com vantagem de vida atual. Soma a vida e considera o dano de ameaças próximas quando há uma matilha. Recua ao perder a vantagem ou alcançar 40% da própria vida.
- O tronco guarda a vida atual do morador vivo, inclusive quando ele fica armazenado até sair de novo.

## 1.9.61 — Falas ocasionais e fuga para o tronco

- Yuna pode dizer “Como está você, gatinho~” ou comentar como ele é fofo dormindo. As falas especiais de exame e cuidado têm chance de ocorrer e um intervalo compartilhado de 18 segundos.
- Caçar agora usa a mesma marca de criatura pequena que o Catcoon selvagem procura, respeitando as exclusões do companheiro.
- O companheiro pausa a caça ou a brincadeira ao ver a dona enfrentar um inimigo perigoso nas proximidades. Corre até um tronco seguro, aguarda pelo menos 30 segundos e mantém as ordens anteriores.

## 1.9.60 — Rotina e falas do companheiro

- O painel da coleira mostra confiança, ganho de hoje, satisfação, vidas espirituais, personalidade e ordens. Ao examinar o companheiro com coleira, Yuna comenta sobre o sono, a fome ou o vínculo. Também há falas para comida, carinho, brincadeiras, companhia e renomeação. Antes da coleira, Examinar ainda mostra o progresso.
- Salvar nome aceita Enter ou o botão, até 32 caracteres. O alcance de confirmação aumentou para 24 unidades no mesmo ambiente. Um pedido antigo não é aplicado à alma nem ao animal que voltou. As outras ordens continuam com alcance 4.
- A satisfação cai 10 pontos percentuais por dia ativo da dona. Comida, carinho, brincadeira e cochilos recuperam pontos. O primeiro cálculo converte o medidor dos saves antigos. A fome não bloqueia comandos.
- Livre alterna passeios e descanso. Voltar para casa termina em Livre. As seis faixas de confiança influenciam a rotina. O prazo de descanso acompanha o vínculo quando a sala abre ou fecha. O Catcoon ganha uma única Bolinha de Palha, guardada no tronco ou no próprio inventário.
- Abaixo de 20 de confiança, o companheiro deixa de oferecer presentes espontâneos. Com 100, controlar o próprio companheiro gasta 25% menos mana. Se ele morrer nesse nível, a dona viva no mesmo mundo perde 5 de sanidade.
- [Testes da versão](TESTES_CATCOON_YUNA.md) cobrem o painel, a rotina, a bolinha e a renomeação antes e depois da morte.

## 1.9.59 — Volta ao tronco durante a visita

- A simulação de retorno de um Catcoon com a IA suspensa reconhece Voltar para casa mesmo sem chuva e com espaço no inventário. Mantém os limites de distância e os testes de caminho e armadilhas. Uma ordem em andamento é retomada ao carregar o companheiro.
- Ao chegar a um tronco visitado, o companheiro conclui a viagem uma vez. Ficar dentro impede a saída automática durante a visita. As coordenadas da sala temporária são descartadas quando ela fecha. Na superfície, o passeio do jogo foi preservado.
- O servidor exige que dona e companheiro estejam no mesmo ambiente ao abrir o painel e executar a ordem. Um comando recebido do outro lado ou para uma entidade removida é descartado.
- Testes em servidor isolado cobriram a entrada com IA suspensa simulada, o retorno com IA ativa, a travessia nos dois sentidos e o identificador antigo. O vínculo foi conferido com confiança 74 e 0. [Resultados da rodada](TESTES_CATCOON_YUNA.md#retorno-e-ordens-na-1959).

## 1.9.58 — Nome e ordens do Catcoon

- O nome escolhido na Coleira do Vínculo aparece acima do companheiro. O guizo deixou de cobrir focinho e costas. Durante a possessão, o nome dá lugar à alma. Apagar o nome oculta o texto. O ícone da coleira continua no inventário e no mapa da dona.
- O campo do painel agora mostra o nome salvo ao abrir. A dica aparece com o campo vazio e fora de edição.
- A fome deixou de bloquear o menu, interromper a lealdade ou forçar uma volta ao lar. A satisfação e a perda de 2 pontos de confiança por dia a partir do quarto dia ativo sem comida foram mantidas.
- O Kit de Mudança ganhou [um ícone próprio de tronco oco](tools/sprites_catcoon/kit.png) na fabricação. O custo e o modelo de colocação foram mantidos.
- O [roteiro de testes](TESTES_CATCOON_YUNA.md) reúne as observações das versões 1.9.56 e 1.9.57, incluindo os limites dos saltos de tempo, a cura parcial no sono e os problemas visuais.
- Testes offline nos dois idiomas cobriram as ordens após cinco dias sem comida, a autorização da dona, o nome em cliente simulado, a possessão e a receita. A sobreposição foi reproduzida e a correção verificada com as funções de texto do DST em Lua. O posicionamento do nome e o ícone ainda precisam de conferência no cliente.

## 1.9.57 — Visibilidade da alma no ninho

- A alma do Catcoon no ninho ficou 50% maior. A aparição no local da morte, a animação e os tempos de retorno mantêm os valores anteriores.
- No teste em jogo da versão anterior, a Yuna permaneceu dentro enquanto o Teste voltava após o salto de um dia. Ele reapareceu com 7 vidas, nome e menu da coleira. A duração natural e a visão simultânea de um jogador na superfície ficaram sem conferência.

## 1.9.56 — Aviso do Kit de Mudança

- Se o espírito já está abrigado, inclusive no tronco original reaberto, a Yuna indica que deve examinar o tronco. O kit permanece intacto.
- O kit de outra pessoa tem um aviso próprio ao tentar acolher uma alma sem lar.
- O teste de regressão cobre uma alma sem tronco, a reconstrução após dois dias, a espera de 30 segundos e o aviso quando o espírito ocupa o tronco original.

## 1.9.55 — Perfil e ficha da Yuna

- A biografia e a seleção da Yuna destacam o vínculo com o Catcoon em português e inglês.
- A ficha e o guia reúnem domesticação, coleira, mudança de tronco, descanso, vidas espirituais, custos e espera pela alma. O perfil do projeto inclui a prévia dos sprites.

## 1.9.54 — Novo lar para a alma sem toca

- A alma sem nenhum tronco continua ligada à Yuna e ocupa a vaga do seu único companheiro. Use um Kit de Mudança para construir outro lar.
- A alma leva 30 segundos de jogo para chegar ao ninho do novo lar. A construção preserva nome, coleira, personalidade e vidas restantes. Se estiver sem vidas, o ritual e o Fragmento de Alma ficam disponíveis depois que ela chegar.

## 1.9.53 — Aparição e repouso do espírito do Catcoon

- A alma aparece no local da morte, some em 1,6 segundo e flutua no ponto de descanso da toca enquanto espera pelo retorno, pelo ritual ou pelo Fragmento de Alma.
- Sem o lar atual, o espírito pode ocupar o tronco original se ele ainda estiver de pé. A morte é definitiva quando os dois lares estão indisponíveis.
- O vínculo com o tronco original passa a ser gravado nas mudanças feitas nesta versão. Mudanças de versões anteriores não identificavam de qual companheiro era o tronco abandonado.

## 1.9.52 — Fragmento de Alma e cochilo restaurador

- O ritual completo recupera nove vidas. Oferecer um Fragmento de Alma ao tronco esgotado do companheiro recupera uma vida. O retorno ainda leva um dia do mundo.
- O fragmento tem 20% de chance de aparecer quando um Catcoon selvagem perde uma vida e Yuna dá o golpe final ou causa dano nos 20 segundos anteriores. Qualquer personagem pode recolher. Só a Yuna dona do companheiro pode usá-lo para trazê-lo de volta.
- O companheiro regenera 1 HP a cada 5 segundos de cochilo natural. Sono induzido, despertar e possessão interrompem a cura.
- O fragmento e o espírito usam sprites originais. Os PNGs e a prancha estão em `tools/sprites_catcoon`.
- Em servidor dedicado, o drop exigiu dano recente e gastou somente a vida descontada pelo jogo. Wilson recolheu o item e Yuna o usou. Foram conferidos os retornos de uma e de nove vidas e o fim da cura ao acordar.

## 1.9.51 — Vidas espirituais do Catcoon

- Cada morte custa uma vida do tronco e 10 pontos de confiança. O companheiro reaparece pelo tronco após um dia do mundo, com vida cheia e o mesmo nome, coleira e personalidade.
- A dona pode recuperar uma vida no tronco esgotado com 40 de mana, 2 Combustíveis do Pesadelo e uma Gema Roxa. O ritual inicia a mesma espera de um dia.
- Se o Catcoon morreu sem tronco ou perdeu o lar enquanto descansava, a Yuna pode acolher o espírito em outro Kit de Mudança. A casa reservada continua sem gerar Catcoons selvagens.
- A Coleira do Vínculo agora custa 2 cordas, 1 pepita de ouro e 2 pétalas.
- Em servidor dedicado, o retorno foi conferido após recarregar o tronco e reconstruí-lo. O ritual consumiu os materiais uma vez, e a morte durante a possessão usou uma vida do mesmo tronco.

## 1.9.50 — Coleira do Vínculo do Catcoon

- Yuna pode fabricar uma coleira após domesticar seu companheiro. O menu permite nomeá-lo, consultar confiança, satisfação e personalidade, e dar comandos. O mapa da dona identifica o companheiro ou o tronco que abriga o morador.
- O Catcoon pode seguir Yuna, ficar por perto, voltar ao tronco ou alternar entre caça a pequenas presas e comportamento pacífico. Depois de dois dias sem alimento, precisa comer para voltar a aceitar ordens.
- Os hábitos determinam a personalidade predominante, com bônus para brincadeiras, caça, cochilos ou variedade de presentes. Nome, hábitos e preferências são salvos com o vínculo.
- O servidor dedicado confirmou a fabricação, o uso da coleira, o bloqueio a outro jogador, a ação de menu, a criação do marcador e o retorno autônomo ao tronco. Nome e personalidade persistiram ao recarregar o tronco.

## 1.9.49 — Kit de Mudança do Catcoon

- Yuna pode construir o kit com 4 tábuas, 2 cordas, 6 gramas cortadas e 1 mel. A ação de estabelecer o lar se completa quando o companheiro entra no novo tronco.
- A mudança mantém o interior, os itens, a saúde, as vidas e a confiança. Visitantes, convite aberto ou depósito sem espaço impedem a transferência. Um Catcoon sem tronco pode ocupar uma casa com uma vida.
- O tronco antigo fica abandonado e rende 2 toras com o martelo. O kit e o tronco abandonado não possuem gerador de criaturas. O novo lar só permite a saída do morador vinculado e permanece vazio após a morte dele.

## 1.9.48 — Domesticação do Catcoon

- Cada Yuna ganha até 10 pontos de confiança por dia com cada Catcoon. Buscar a bolinha, receber comida, fazer carinho e passar tempo juntos aumentam a confiança. Examine o animal para ver o total e os pontos de hoje.
- Aos 40 pontos o Catcoon aceita carinho com o botão direito. Aos 100 ele cria um vínculo exclusivo com Yuna na superfície. A confiança e o vínculo acompanham o morador ao entrar e sair do tronco.
- A comida mantém a companhia. Ataques da dona e períodos prolongados sem alimentação reduzem a confiança. A morte libera o vínculo. Os presentes automáticos do companheiro que segue Yuna têm intervalo de um dia.

## 1.9.47 — Amizade brincando de buscar

- O alcance do arremesso passou de 6 para 9 unidades. A bolinha equipada chama um Catcoon em um raio de 10 unidades e mantém a atenção dele enquanto Yuna está por perto.
- Depois do bote, o Catcoon dá uma patada, apanha a bolinha e caminha até Yuna antes de soltá-la. Se for interrompido, deixa o brinquedo no chão sem ganhar confiança.
- Catcoons selvagens podem buscar a Bolinha de Palha. Três devoluções completas com o mesmo Catcoon fazem ele seguir Yuna por cerca de dois minutos, com os presentes da amizade normal do DST.
- Um Catcoon que já segue Yuna tem prioridade. O progresso é individual por Yuna e acompanha o morador quando ele volta ao tronco.

- Testes no servidor dedicado offline confirmaram a devolução após Yuna mudar de posição e a interrupção quando o Catcoon foi atacado. Dois pássaros vermelhos e um corvo pousaram perto dele durante a espera, a busca e o retorno. Ele terminou a rodada sem mirar nem atacar os pássaros.

## 1.9.46 — Bolinha de Palha

- Yuna pode fabricar a bolinha com 3 gramas cortadas, sem estação de ciência. Com a bolinha equipada, o botão direito num ponto de terra firme próximo faz um arremesso em arco.
- Um Catcoon amigo presta atenção na bolinha, pode largar a perseguição de uma presa e devolve a mesma bolinha com a pata. Se a brincadeira for interrompida, a bolinha fica no chão.

## 1.9.45 — Facções no modo selvagem

- A postura selvagem deixa de atribuir a tag `monster` à Yuna. Criaturas voltam a usar as mesmas regras de facção nas duas posturas.

## 1.9.44 — Postura selvagem e facções

- A postura selvagem dá à Yuna a tag `monster` até ela voltar à postura normal. Homens-porcos podem escolhê-la como alvo de acordo com as regras do DST.
- Aranhas continuam reconhecendo a Yuna como jogadora. A troca de postura não impede a escolha do alvo nem interrompe uma perseguição.

## 1.9.43 — Sensibilidade à umidade

- A partir de 35 de umidade, Yuna perde 50% mais sanidade pela umidade do corpo. Com a barra cheia, a perda do corpo chega a 5 pontos por minuto.
- Itens encharcados e ferramentas escorregadias conservam o custo normal de sanidade e podem somar à perda do corpo.

## 1.9.42 — Alcance das garras

- As garras têm alcance de 2 unidades em pé e 3 unidades de quatro. Armas equipadas usam o alcance normal do DST.

## 1.9.41 — Sanidade ao entardecer

- Yuna fica imune à perda de sanidade pela luz durante o entardecer. O efeito vale em qualquer lugar e segue o relógio da superfície ou das cavernas.
- Auras, umidade e outras fontes de perda de sanidade continuam valendo.

## 1.9.40 — Desaparecimento de hospedeiros

- Se um hospedeiro for removido do mundo sem morrer, Yuna recupera o controle na sua última posição. Ela volta ao espírito projetado se estiver viva, ou ao fantasma se já estiver morta.
- O servidor detecta a remoção mesmo sem receber o evento normal. A remoção não gera choque espiritual.

## 1.9.39 — Remoção da Caça Furtiva

- O capuz deixa de dar dano extra ao entardecer, à noite e nas cavernas. Foram retiradas as partículas vermelhas e a fala da Caça Furtiva.
- Garras Sangrentas conserva o corte do terceiro golpe e os respingos no alvo a cada pulso de sangramento.

## 1.9.38 — Precisão corpo a corpo

- A chance de erro corpo a corpo da Yuna cai de 20% para 15%. A precisão de ataques à distância e de criaturas possuídas permanece a do DST.

## 1.9.37 — Sanidade da dieta e precisão corpo a corpo

- Peixe e pratos de peixe dão +3 de sanidade por porção, somados ao bônus que o alimento já concedia. Carne crua deixa de retirar sanidade.
- Ataques corpo a corpo da Yuna que acertariam têm 20% de chance de errar, com **Errou!** em português e **Miss!** em inglês. Um erro causa zero dano e não aplica efeitos de acerto. A regra vale para os ataques da Yuna em pé e de quatro.

## 1.9.36 — Recargas naturais na possessão

- Os especiais usam os temporizadores do DST para tinta da lula (10–13 s), cura da aranha (8 s), sopro do ácaro (8 s), lança-chamas do urubu mutante (7–9 s) e invocação do Molebat (16–32 min após invocar).
- O Molebat precisa de um alvo e só invoca quando está sem aliado. O urubu usa a checagem nativa para evitar que dois urubus iniciem as chamas contra o mesmo alvo ao mesmo tempo.
- O golpe triplo do Merm exige um guarda com o bônus do tridente e respeita a rolagem nativa. A proteção dos seguidores de outros jogadores continua valendo durante a possessão.

## 1.9.35 — Cabeça mais baixa na corrida frontal

- A cabeça desce mais seis pixels durante a corrida de quatro para baixo, totalizando 12 pixels em relação à versão 1.9.33.

## 1.9.34 — Altura da cabeça na corrida frontal

- A cabeça da Yuna fica seis pixels mais baixa durante a corrida de quatro para baixo. O rosto e o capuz acompanham o ajuste.

## 1.9.33 — Presentes do Catcoon possuído

- Após a bola de pelo durante a possessão, o presente fica no chão para ser recolhido. O Catcoon também deixa de iniciar ações autônomas de brincar com itens enquanto está sob controle da Yuna.

- A bola de pelo tem recarga compartilhada por todos os Catcoons que a mesma Yuna possuir. O intervalo é a média do Catcoon neutro do jogo (6 minutos). O contador aparece na barra, a recarga é salva e o bote tem seu próprio tempo.

## 1.9.32 — Ida e volta do Catcoon

- O Catcoon que está no tronco durante uma visita pode andar até a saída e voltar à superfície após o intervalo normal do tronco. A chuva impede a saída nas condições em que o próprio DST a bloquearia.
- Se o Catcoon voltar ao tronco por chuva ou para guardar itens, o mesmo morador aparece na sala. Quando sua IA está suspensa na superfície, a visita pode simular a caminhada de volta se o caminho direto estiver livre.

## 1.9.31 — Camadas restauradas na corrida frontal

- O cabelo volta a ser desenhado por cima dos braços na corrida de quatro para baixo.

## 1.9.30 — Cabelo e braços durante a corrida frontal

- Na corrida de quatro para baixo, os antebraços e as mãos passam sobre o cabelo. A mão esquerda da tela volta ao movimento da versão 1.9.28.

## 1.9.29 — Passada frontal mais equilibrada

- Na corrida de quatro para baixo, a cabeça fica mais centrada e inclina menos para os lados. A mão esquerda da tela descreve um arco maior entre os apoios.

## 1.9.28 — Encaixe da cabeça na corrida para baixo

- A cabeça oscila menos durante a corrida de quatro para baixo. A gola acompanha a passada com mais sobreposição, com ou sem capuz.

## 1.9.27 — Capuz mais solto

- A borda do capuz abre mais junto às têmporas e cai em dobras sobre a gola. De perfil, o tecido se afasta da bochecha. Nas costas, a dobra acompanha a nuca.
- A franja continua cobrindo os olhos. O laço fica escondido sob o capuz e o guizo permanece à vista. O tecido cobre as frestas durante o gesto de colocar e tirar o capuz.
- A mudança é visual. A corrida, os tempos das animações e a proteção contra chuva permanecem iguais.

## 1.9.26 — Corrida de quatro e ativação imediata

- De frente e de costas, Yuna apoia uma mão após a outra, recolhe as pernas e usa os pés para impulsionar o corpo. A passada acompanha os sons originais do jogo. A corrida lateral mantém os quadros anteriores.
- Com pelo menos 15 de estamina, Z ativa a postura de quatro diretamente, em repouso ou em movimento. Se Yuna precisar guardar um item, ele ainda precisa caber no inventário. A saída mantém a animação de 0,4 s.
- Os testes conferem o apoio de cada mão e pé, o movimento do quadril e da cabeça, a entrada sem animação intermediária e a recusa com estamina insuficiente. O servidor local confirmou a troca com 15 de estamina e a recusa com 14, a entrada correndo e o armazenamento de um machado ao entrar em repouso.

## 1.9.25 — Cabelo sobre a gola na vista de costas

- Na postura feral de costas, as pontas do cabelo ficam sobre a gola e sob a cauda. Com o capuz levantado, a borda dele também cobre a gola.
- A cabeça desce um pouco menos durante a corrida de costas para manter a base da cauda visível. O balanço do tronco, a posição das mãos e dos pés e as animações de frente e de lado permanecem iguais.

## 1.9.24 — Curvatura do moletom na postura feral

- A inclinação entre a nuca e o quadril determina o desenho do moletom de frente e de costas. O bolso encurta, a barra acompanha o quadril e o capuz dobrado se acomoda sobre as costas. Uma costura cobre a base da cauda.
- A mudança vale para o moletom da Yuna no repouso feral, na corrida, na aterrissagem e nas transições. Os trajes do guarda-roupa usam os quadros originais de cada roupa. A corrida lateral, os golpes e o gesto de ajustar o capuz foram preservados.
- A verificação das 368 combinações de pose, vista e capuz confirmou contato da roupa com a cabeça e as duas mangas. O servidor local sem interface carregou a postura feral, testou seis direções com e sem capuz, trocou um traje e voltou à postura normal. A prévia visual foi feita com os sprites do projeto e os movimentos compilados.

## 1.9.23 — Profundidade e encaixe do moletom

- A postura feral ganhou perspectiva de frente e de costas. As peças mais próximas da câmera ficam um pouco maiores e as mais distantes, menores. A diferença de escala desaparece quando Yuna se levanta.
- A amplitude de inclinação do tronco na corrida caiu de 18,1° para 14,2° de frente e 12,2° de costas. Os ombros acompanham a rotação do moletom e a gola cobre a junção com a cabeça durante o impulso.
- A verificação dos quadros compilados confirmou a sobreposição da gola e das mangas em 368 combinações de pose, vista e capuz. O servidor local carregou a corrida nas seis direções, a parada e a saída com Z.
- [Prévia da postura feral](tools/yuna_feral.gif)

## 1.9.22 — Saída do modo feral e balanço da corrida

- Corrige o travamento ao apertar Z depois de carregar a Yuna de quatro. Durante a pausa da previsão de movimento, o cliente podia continuar vendo o último quadro da postura e entrar em repouso repetidamente.
- A corrida alterna extensão, apoio nas mãos e impulso dos pés. O tronco se inclina, o quadril avança e a cauda acompanha a passada. Cabeça, mãos e pés conservam a escala. Em repouso, a Yuna desloca o peso mantendo os quatro apoios.
- A simulação com o código nativo do cliente reproduziu o ciclo em seis casos da versão anterior. A correção passou pelos seis com uma única entrada em repouso por caso.
- No servidor local, o teste carregou a postura salva, acionou o comando de Z, confirmou o retorno à postura em pé e verificou a reativação, a corrida, a interrupção por golpe e a saída por estamina zerada.
- [Prévia da animação](tools/yuna_feral.gif)

## 1.9.21 — Postura e corrida felinas

- A Yuna se abaixa ao entrar no modo selvagem. Quando para de correr, ela amortece a passada e continua de quatro, com respiração e movimento de cauda.
- A corrida própria usa passadas curtas e apoios alternados. Cabeça, mãos e pés mantêm a mesma escala nas três vistas.
- Ao sair com a tecla Z, ela recolhe os pés e se ergue em 12 quadros (0,4 s). O fim da estamina também usa a transição quando ela está livre para se levantar.
- O servidor de teste confirmou a pose de quatro em 80 amostras ao longo de oito segundos, após a corrida e com sanidade baixa. A saída levou 0,4 s e pôde ser interrompida por um golpe.
- [Prévia da sequência](tools/yuna_feral.gif)

## 1.9.20 — Mangas e mãos no provador

- Separa o punho do moletom do desenho da mão. Pulseiras e luvas usam as camadas de vestuário do jogo.
- Roupas cosméticas passam a usar os braços descobertos da Yuna onde não trazem uma manga própria. O punho do moletom volta ao remover a roupa.
- A animação de capuz e a patada usam a mesma camada de punho das animações do jogo.
- Validação no servidor local com blusa de manga curta e pulseira, roupa sem manga e retorno ao moletom. As prévias usaram os quadros de idle e do gesto de mãos.

## 1.9.19 — Chegada do Blink, sombras e provador

- Durante os 0,2 s após o Blink, o servidor descarta posições previstas do lado da partida e aceita posições próximas à chegada. O cliente local recebe a direção confirmada, limpa o caminho antigo e corrige a rotação na atualização após a simulação.
- Quando Yuna solta um hospedeiro, as sombras de sanidade perdem os alvos de combate e perseguição associados ao animal. Os golpes pendentes entre eles são interrompidos. O fantasma também deixa de transferir aggro de sombras para o hospedeiro.
- No provador, a Yuna fica em repouso ao experimentar acessórios de mão. Os acessórios continuam sendo aplicados ao modelo.

- Os testes simularam mensagens de movimento atrasadas e reproduziram a troca de acessório com a rotina nativa do provador. No servidor do DST, com a sanidade da Yuna a 3%, Crawling Horror e Terrorbeak soltaram o cão e mantiveram a Yuna como alvo elegível. A figura no cliente gráfico ainda precisa de confirmação visual.

## 1.9.18 — Provador, repouso, luz e construção nas tocas

- O título em inglês é **Yuna - The Nekomimi**.
- As duas poses de mão aberta do provador têm palmas menores e punhos que se encaixam nas mangas. Em repouso, os quadros de piscada mantêm a boca `:3`.
- A luz da toca independe da visão felina ao alternar o modo selvagem. A visão volta a funcionar fora da toca quando a noite e a postura permitem.
- O Blink cancela o destino anterior antes de deslocar a Yuna e sincroniza a previsão do cliente na chegada.
- A prévia e o servidor bloqueiam estruturas e colocação de itens nas tocas, inclusive para convidados. A fabricação de itens de inventário continua disponível.

- A simulação usou Yuna e Wilson em uma toca de toupeira à noite. Verificou as regras de visão, o bloqueio da fogueira e do muro, a fabricação do machado, a saída e a rotação do Blink por 0,2 s após a chegada. As prévias usam os quadros do gesto nativo do provador e do repouso. A confirmação visual no cliente gráfico continua pendente.

## 1.9.17 — Pacote para a Workshop

- O jogo fornece as falas genéricas em tempo de execução. Yuna tem uma tabela independente para as próprias falas e as adaptações em português.
- O retrato ganhou uma moldura com lua e guizo. O ícone, a textura das letras e os 21 quadros finais de efeito do fantasma usam desenhos próprios gerados por código.
- A descrição do mod usa hífens simples e credita Dragon Wolf Leo pelo Extended Sample Character DST. Os [créditos para a página da Workshop](CREDITOS_WORKSHOP.txt) incluem as referências do projeto e o uso de IA.

- O ZIP extraído passou na suíte Lua e no servidor dedicado local em inglês e português. Yuna e Wilson simulados compartilharam a toca. O teste conferiu dieta, inspeções, entrada, saída, possessão de coelho e retorno ao corpo. A primeira execução em inglês perdeu a projeção antes da possessão. A causa ficou indeterminada. A falha não reapareceu nas duas execuções finais nem em quatro ciclos consecutivos de entrada, saída e possessão. A validação com clientes gráficos remotos continua pendente.

## 1.9.16 — Dieta carnívora

- Yuna come carnes, peixes e pratos classificados como carne pelo DST. Carne dá 15% a mais nos ganhos de vida, fome e sanidade. A cura de pratos de peixe continua em 25% acima do valor original.
- Carne de monstro crua, cozida, seca e pratos com a mesma propriedade perdem as penalidades próprias de vida e sanidade para a Yuna. A dieta é a mesma em pé e no modo selvagem.

## 1.9.15 — Yuna em primeiro na seleção

- O título usa **Yuna - Gata Espiritual** em português e **Yuna - The Nimble Nekomimi** em inglês. O nome da personagem é **Yuna** nos dois idiomas.
- As fichas e o guia técnico documentam os títulos da seleção e os nomes que aparecem na lista de mods.

## 1.9.14 — Nome em português e guias atualizados

- O menu do DST em português exibe **Yuna - Gata Espiritual**. A seleção da personagem usa o título **Gata Espiritual** quando o mundo está em português.
- As fichas nos dois idiomas reúnem os controles de convite, as regras dos moradores e depósitos, os indicadores de mapa e a saída ao reconectar. O guia técnico registra o que foi conferido sobre o prazo no servidor e as limitações dos testes de rede.
- As duas línguas passaram na suíte. O ZIP, a pasta do projeto e a instalação da Steam foram comparados arquivo por arquivo.

## 1.9.13 — Convite para visitar tocas

- **Shift + botão direito** permite que Yuna cave e libere uma toca de coelho, de toupeira ou um tronco oco para outros personagens por 10 segundos. A travessia usa o salto do buraco de minhoca. O prazo só impede novas entradas. Quem já iniciou o salto pode entrar, e os convidados podem voltar à superfície mesmo depois da saída da Yuna.
- No servidor de teste, Wilson visitou a toca e saiu após o prazo. Wendy concluiu o salto após o fechamento da janela e voltou à superfície quando o tronco foi destruído. A câmera, a luz e o áudio locais também foram testados com um visitante que usava Wilson.

## 1.9.12 — Clique direito no tronco do Catcoon

- **Entrar no tronco** tem prioridade no botão direito da Yuna. O botão esquerdo continua exibindo **Vasculhar**. A escolha de entrada das tocas de coelho e toupeira continua usando a ação anterior.
- O teste com o seletor nativo reproduziu o botão direito vazio com a prioridade anterior e confirmou a caminhada até o tronco, a entrada e a saída com a nova ação.

## 1.9.11 — Tronco oco do Catcoon

- Yuna pode entrar pelo tronco oco. A planta tem sete ladrilhos e quatro orientações, com madeira, musgo, folhas e samambaias. A saída usa o desenho do próprio tronco.
- A sala apresenta o Catcoon quando ele está abrigado ou quando volta. O depósito usa os itens que ele guardou e devolve ao tronco o que ficar no chão. Se o tronco for destruído, a sala fecha e os visitantes, o morador presente e os itens soltos voltam à superfície.
- O tronco e as tocas compartilham a reserva de espaços. O contador do Catcoon acompanha a mesma vaga durante a visita. Os testes abriram o tronco junto com uma toca de coelho, conferiram a volta do morador e a coleta, e reabriram um mundo salvo com a sala ocupada. As sete pepitas voltaram ao depósito e o tronco ficou com um único morador abrigado.

## 1.9.10 — Luz noturna estável nas tocas

- A luz da toca também é reaplicada depois da atualização da simulação. Isso evita que a iluminação externa escureça o chão em quadros alternados à noite. A correção afeta apenas a imagem da visitante e mantém os efeitos da visão noturna ao voltar à superfície.
- A simulação com os componentes de iluminação e pós-atualização do DST reproduziu 45 quadros escuros em 90 na versão anterior. Na versão nova, os 90 quadros ficaram estáveis com a visão noturna desligada. Também foram verificadas as mudanças de fase e a restauração ao sair.

## 1.9.9 — Tocas de toupeira

- Yuna pode entrar pelo montinho de uma toupeira. A moradora aparece apenas quando volta para casa e usa a saída durante o período em que está ativa. O depósito mostra os itens reais, incluindo os que a toupeira deixa durante a visita.
- Os itens recolhidos ficam com a visitante. O restante volta ao depósito ao fechar ou recarregar a sala. Ao cavar a entrada, os itens da sala ficam na superfície.
- Tocas de toupeira e coelho compartilham a reserva de espaços. O teste com duas Yunas conferiu salas distintas, a chegada da toupeira, a coleta e a devolução de itens, e a escavação de uma entrada sem fechar a outra sala. Após salvar e reabrir um mundo com a sala aberta, as sete pepitas voltaram ao montinho, a toupeira ficou abrigada e a sala antiga foi liberada.

## 1.9.8 — Saída do coelho durante o dia

- O morador pode sair de manhã enquanto Yuna permanece na toca. Se ela o assustar durante o dia, ele corre até a saída. A esquiva nativa tem prioridade quando Yuna se aproxima do caminho.
- A passagem move o mesmo coelho para a superfície, confirma que ele ainda pertence à toca e restaura o vínculo com a casa. O mod usa a janela diurna e respeita o fechamento da entrada e a primavera.

## 1.9.7 — Volta do coelho quando a superfície está inativa

- Ao entardecer, o morador de uma toca visitada pode voltar mesmo quando a distância da superfície deixou sua IA inativa. O servidor usa o tempo estimado de caminhada, checa o caminho direto e só traz o mesmo animal. Uma armadilha no caminho impede a volta simulada. Coelhos ativos voltam pela IA normal.

## 1.9.6 — Visibilidade no mapa durante visitas

- O ícone de Yuna e os marcadores de rastreamento desaparecem dos mapas dos outros jogadores durante a visita a uma toca. Na superfície, os marcadores voltam a seguir as regras do DST. Cada visitante recebe esse tratamento de forma independente.

## 1.9.5 — Abrigo e som nas tocas

- O teto protege as visitantes, o coelho e itens soltos da chuva. A umidade acumulada antes da entrada continua sujeita à secagem normal. O interior bloqueia raios e a queda de sapos. Relógio, estações e temperatura continuam compartilhados.
- A luz âmbar permanece estável durante o dia, o entardecer, a noite e a lua cheia. Pequenos pontos de luz iluminam o ninho, as raízes e os cogumelos. A visitante deixa de ver gotas, respingos, neve, granizo lunar e pólen. O retorno com **X** preserva a iluminação da toca. Ao subir, a luz volta a acompanhar a visão atual de Yuna.
- A visitante ouve o ambiente subterrâneo, sem as ondas e a paisagem sonora da superfície. A chuva acompanha a tempestade real e os trovões ficam abafados. Passos, coelhos, vozes e música conservam seus volumes.
- Os testes em servidor dedicado temporário usaram três personagens, uma sala compartilhada e duas salas independentes. Foram conferidos umidade, imunidade de outra fonte, raios, sapos, saída, escavação, morte e remoção da visitante. O teste da câmera e dos componentes locais do DST em Lua cobriu 144 plantas, cinco distâncias de câmera, mudanças de fase, clarão e visão felina. O volume percebido e o resultado na tela ainda precisam de avaliação no cliente gráfico.
- No servidor descartável, a morte forçada de personagens criados por `SpawnPrefab` registrou `Could not find anim [death] in bank [ghost]`. O aviso também apareceu na superfície com Wilson e Yuna. Todos passaram ao estado de fantasma e a sala foi liberada.

## 1.9.4 — Pássaros na borda da toca

- O filtro de pouso agora cobre toda a sala, inclusive a faixa escura além do piso. As aves da superfície continuam usando as regras do jogo.
- O mod interrompe o pouso de aves selvagens que chegam à toca por outra via. A última visitante já não leva esses pássaros para a superfície ao sair. A proteção preserva aves capturadas, guardadas, vinculadas ou sob possessão.
- Na versão 1.9.3, 46 de 200 buscas encontraram pontos de pouso na borda e dois corvos ficaram presos no ar. Na 1.9.4, as 200 buscas retornaram zero pontos. O teste de 729 posições na sala também passou. O servidor descartou um corvo forçado a pousar durante a saída e preservou a ave no inventário. Com a toca aberta, uma ave pousou na superfície e outra foi capturada por uma armadilha.

## 1.9.3 — Abertura original, bordas da toca e câmera após a projeção

- A saída no centro volta a usar a abertura de coelho da superfície, com a mesma escala da versão 1.9.0. Clique nela com o botão direito para subir.
- As raízes e a terra [desaparecem aos poucos no preto](tools/yuna_burrow_floor.png). O fundo passou de 160 para 224 unidades de lado. O jogo agora carrega uma textura por banco para evitar que o fundo exiba recortes do piso.
- Cada visitante desenha somente o interior da sala indicada pela sua saída. O fundo é local e desaparece ao sair. Duas Yunas que entram pela mesma abertura continuam juntas.
- A câmera continua próxima depois de voltar ao corpo com X ou perder o alvo de possessão. Sair da toca restaura o enquadramento anterior.
- A validação cobriu as 144 plantas em 7.000 sementes, três Yunas simuladas em duas salas e cinco distâncias com os scripts de câmera do DST. O teste de servidor foi feito sem renderização. A aparência em jogo ainda requer conferência no cliente.

## 1.9.2 — Piso contínuo, escada visível e controle de aves

- O [chão da toca](tools/yuna_burrow_floor.png) agora tem uma única peça por sala, com raízes e pedras apenas no contorno externo. As 144 plantas mantêm as galerias e posições de ninho da versão anterior.
- A [escada de madeira](tools/yuna_burrow_ladder.png) identifica a saída no centro e fica em uma camada acima do piso. Clique nela com o botão direito para subir.
- O gerador de pássaros ignora o terreno da toca, inclusive em pedidos diretos de armadilhas. A geração normal na superfície continua habilitada.
- A comparação de 7.000 sementes cobriu todas as plantas. O servidor dedicado reconheceu os 144 desenhos e a saída. Em uma sala com 15 células, 750 buscas por pontos de pouso falharam como esperado. Um pássaro surgiu na superfície. A aparência final ainda requer conferência no cliente gráfico.

## 1.9.1 — Interior subterrâneo e isolamento das tocas

- O chão usa uma camada invisível de colisão, sem desenho próprio no minimapa. Só as visitantes da mesma toca recebem a vista de terra, raízes, pedras, palha e fundo escuro. A alteração preserva o mar do mundo normal.
- As salas ficam em áreas inacessíveis nas margens do mapa. O servidor verifica o espaço a cada entrada e devolve à superfície quem entrar sem passar pela toca. Uma vaga pode ser reutilizada quando sai a última visitante.
- Em dois mapas de teste, 24 pedidos simultâneos abriram 17 e 22 salas distintas. Os pedidos excedentes foram bloqueados. O número disponível varia com o mapa e outras salas virtuais. O servidor dedicado validou a captura do coelho, a saída, o isolamento e a recuperação do terreno após reiniciar.
- O [desenho de referência do chão](tools/yuna_burrow_floor.png) mostra a composição das camadas antes da iluminação e da câmera do jogo. A aparência final ainda precisa de conferência no cliente gráfico.

## 1.9.0 — Tocas de coelho

- Yuna pode entrar nas tocas em pé com o botão direito. Ela salta na abertura, levanta terra e emerge no interior. O mesmo botão na abertura central leva de volta. A câmera se aproxima e a exploração do mapa de superfície pausa durante a visita.
- Cada toca tem uma disposição estável de galerias, chão, vegetação e ninho. A sala virtual existe durante a visita e é compartilhada entre as Yunas que usaram a mesma entrada.
- A caça acompanha o coelho original da toca. Se estiver fora, morto ou capturado, entrar não cria outro. A morte e a captura continuam sob controle do jogo.
- A saída de emergência devolve as visitantes à superfície se a entrada for cavada. A posição de reconexão fica do lado de fora.
- Testes locais em servidor dedicado cobriram o percurso a pé, a identidade do coelho, a captura por armadilha, a toca vazia, a morte, a remoção da toca e a recuperação do mundo. Com cinco Yunas simuladas, quatro salas ficaram abertas ao mesmo tempo e todas foram encerradas. A apresentação visual ainda precisa de conferência em um cliente gráfico.

## 1.8.12 — Blink instantâneo no corpo da Yuna

- O botão do meio agora faz a Yuna se teletransportar até 5,5 unidades no próprio corpo. O rastro azul, o som e a janela de invulnerabilidade são compartilhados com o Blink da possessão.
- O Blink no corpo respeita os obstáculos no destino e as barreiras de teleporte do DST. Se não houver destino válido, o comando não gasta mana nem inicia a recarga.
- Custa 10 de mana, concede 0,4 s de invulnerabilidade e tem 1,5 s de recarga compartilhada. Funciona em pé, de quatro e durante a meditação, que termina se o salto ocorrer.

## 1.8.11 — Alminha acima do animal possuído

- Uma alminha azulada sinaliza a presença da Yuna aos outros jogadores. Ela acompanha a criatura no chão, no ar e no Blink, e desaparece ao sair da posse.
- Confirmado em servidor com PvP desligado que outros jogadores podem atacar um hospedeiro normalmente atacável. O dano continua sujeito ao alcance e às proteções do jogo. Se o hospedeiro morrer, o choque espiritual segue a regra existente.

## 1.8.10 — Fundo do guizo e bloqueio do capuz

- O espaço do Guizo Espiritual ganhou um [fundo próprio de bronze e lua crescente](tools/yuna_bell_slot.png). A carga continua indicada na durabilidade do item.
- Com chapéu equipado, o atalho do capuz fica bloqueado. Equipar um chapéu durante o gesto cancela a animação. O capuz e a gola voltam a aparecer ao retirar o chapéu se o capuz já estava levantado.
- Verificada a patada de mãos vazias no modo selvagem no servidor de teste. O jogo toca `yuna_claw_swipe` e aplica o golpe junto ao rastro. Fora da postura, usa a animação normal de soco. Equipada, Yuna usa a animação da arma.

## 1.8.9 — Moletom sem estampa

- Removida a estampa de gatinho do peito, com o capuz levantado ou abaixado. O bolso, o remendo e o guizo continuam visíveis.
- A seleção agora mostra a Yuna [em pé na pose de repouso](yuna_nekomimi/bigportraits/yuna.png), com os braços abaixados. Também foram atualizadas as [poses da personagem](tools/yuna_corpo.png), a [animação do capuz](tools/yuna_hood.gif) e a [folha de peças](tools/yuna_pecas.png).

## 1.8.8 — Capuz sem faixa marrom

- A abertura do capuz agora tem uma borda única em creme, com sombras claras nas dobras e na gola. [Frente, perfil e costas](tools/yuna_capuz_gola.png).
- Com o capuz levantado, a franja permanece sobre os olhos e as mechas ficam dentro da abertura. Nas costas, o tecido cobre todo o cabelo. A versão sem capuz mantém o penteado e o laço.
- A [animação de vestir e tirar o capuz](tools/yuna_hood.gif) recolhe as mechas ao subir pela nuca. Foram revisados os [quadros intermediários](tools/yuna_capuz_transicao.png) e as [poses de repouso, meditação, corrida e ataque](tools/yuna_hood.png). Os tempos e as mecânicas continuam iguais.

## 1.8.7 — Inglês e português do Brasil

- O idioma padrão do mod passa a ser inglês. Para usar português brasileiro, selecione **Language → Português (Brasil)** nas opções da Yuna e recarregue o mundo. Em servidores dedicados, a opção é `YUNA_LANGUAGE = "pt_BR"`. O menu de configuração usa o idioma do próprio DST.
- A seleção de personagem, as falas, o Guizo Espiritual, a receita, a exaustão, as dicas de projeção e fantasma e os 40 rótulos da barra de possessão têm textos nos dois idiomas. As falas comuns em português usam o catálogo já instalado com o jogo.
- Revisadas a [ficha em português](FICHA_YUNA.md) e as instruções de instalação. Adicionado o [guia em inglês](YUNA_GUIDE.md). O controle do fantasma com `X`, as distâncias, os limites de tempo e a prioridade do guizo equipado agora estão documentados.
- Testados um mundo com a opção padrão e outro com português do Brasil. Os valores de combate, custos, controles e saves continuam iguais.

## 1.8.6 — Blink durante a possessão

- O Blink preserva a passada, o voo e o movimento subterrâneo da criatura. Ao perseguir um alvo, o animal recalcula o caminho a partir do destino.
- Duas faixas de névoa azulada com faíscas acompanham a direção e a distância do teleporte. O efeito é calculado em cada cliente, sem mudar a cor do animal ou iluminar a tela inteira.
- O teleporte continua instantâneo e mantém o custo de 10 de mana, a recarga de 1,5 s, a proteção de 0,4 s e as restrições de terreno. O rolamento da Yuna fora da possessão permanece igual.

## 1.8.5 — Garras contra colmeias e ninhos

- De mãos vazias, Yuna pode clicar com o botão esquerdo em colmeias, vespeiros e outras estruturas que aceitam ataques corpo a corpo. O dano padrão é de 27,2 em pé e 40,8 na postura selvagem. Estruturas não ativam o combo, o sangramento ou a emboscada.
- Examinar com a tecla de inspeção e interações como colher continuam disponíveis. As garras respeitam as restrições de ataque a aliados, muros e alvos que exigem ataque forçado.
- A mudança só oferece a ação de atacar. Cortar árvores, minerar e demolir continuam exigindo as ferramentas adequadas.

## 1.8.4 — Armadilhas durante a possessão

- O servidor verifica o contato com armadilhas a cada atualização da posse. Mesmo ao correr, a criatura pode acionar uma armadilha armada para sua espécie. O DST cuida da animação, da isca, do desgaste e da recompensa.
- Aves ficam protegidas durante a decolagem, o voo e a descida. Ao tocar o chão, podem ser capturadas pela armadilha de pássaros.
- A captura encerra a posse sem causar dano de choque espiritual. Yuna continua como espírito projetado ou fantasma, conforme entrou na posse.
- Testei em servidor local a captura de corvo, coelho, aranha, sapo e tordo. O tordo passou em voo e foi capturado ao pousar. O sapo rendeu pernas de sapo. Os testes Lua também cobrem incompatibilidade de espécie, alcance, imunidade e saída como fantasma.

---

## 1.8.3 — Porquinho de gengibre, voo e retrato

- A seleção de hospedeiros reconhece o Gingerbread Pig da Festa de Inverno, que usa a etiqueta `character`. Durante a posse, a reação de susto e a troca do porquinho por migalhas ao se afastar dos jogadores ficam pausadas. A caça volta a funcionar ao soltar.
- As aves com as animações de corvo e papagaio-do-mar têm novos ciclos de voo em movimento e parado. O bico fica quase horizontal ao avançar. A decolagem e o pouso usam as animações do jogo.
- O [retrato da Yuna](yuna_nekomimi/bigportraits/yuna.png) agora cabe inteiro na moldura nas duas versões da seleção de personagem. O ícone quadrado ganhou espaço nas bordas.

---

## 1.8.2 — Exaustão e limite de fome

- Na emergência, Yuna volta com 1 HP. A base de vida, fome e sanidade permanece em 150 na configuração padrão. A fome começa com 70% bloqueados e a vida e a sanidade com 90%. O jogo calcula os percentuais sobre a barra inteira, inclusive para os efeitos de sanidade baixa.
- Uma camada azul marca a parte bloqueada de cada barra. Em 5 minutos, o espaço é liberado aos poucos. Curar, comer e recuperar sanidade continuam necessários para preencher esse espaço. Se outra penalidade impuser um teto menor, ele prevalece.
- Os limites iniciais de vida, fome e sanidade são 15, 45 e 15. Depois de 2 min e 30 s, os limites passam a 83, 98 e 83. Ao fim de 5 minutos, voltam a 150 e outra emergência fica disponível.
- A exaustão em andamento continua depois de recarregar a partida. Saves antigos que omitiram a fome por ela estar no teto anterior preservam a quantidade que estava disponível.

---

## 1.8.1 — Possessão de NPCs de outros mods

- O servidor identifica NPCs móveis de outros mods pelo registro de criaturas do DST e comunica a elegibilidade ao cliente. A seleção por clique, a busca com Espaço e a posse como fantasma usam essa identificação.
- O ataque básico também funciona quando o próprio NPC escuta o evento de combate `doattack`. A barra oculta os comandos de ataque de criaturas pacíficas e o especial quando falta uma ação compatível.
- Especiais compatíveis com ícone desconhecido usam uma estrela roxa desenhada em pixel art. A [folha de ícones](tools/yuna_actions.png) reúne 40 desenhos.
- Os testes em Lua cobrem o ataque por evento, a posse de NPCs pacíficos, o ícone genérico e a proteção de chefes e seguidores de outros jogadores.

---

## 1.8.0 — Barra de habilidades e voo manual

- Desenhei [39 ícones de pixel art](tools/yuna_actions.png) à mão. A barra aparece durante a possessão, mostra os comandos disponíveis e acompanha as teclas de projeção e Blink configuradas no mod.
- O servidor informa a recarga do ataque, do especial e do Blink. Cada ícone tem contagem em décimos e uma sombra circular que diminui durante a recarga. O Blink escurece com menos de 10 de mana.
- O ícone de especial acompanha o estado e o alvo da criatura, incluindo decolar ou pousar, cavar ou emergir, entrar ou sair do casco e dar o bote ou expelir uma bola de pelo.
- Aves comuns se movem no chão com WASD, inclusive com Shift. Espaço ou F alterna entre decolar e pousar. Durante a posse, um susto não dispara a fuga automática do pássaro.
- Testei em servidor local do DST a posse de um corvo, a decolagem, o pouso e as recargas independentes de ataque e uivo do cão. Testes Lua cobrem a troca dos ícones, a contagem e a ocultação de ações indisponíveis.

---

## 1.7.8 — Controle do guaxinim ao levar um golpe

- O guaxinim possuído pula o chiado automático que travava o controle quando era atingido ou depois de certos botes. Ao possuir um guaxinim que já está chiando, a animação é encerrada.
- O dano, o recuo normal do golpe e o bote continuam disponíveis. O guaxinim volta a chiar normalmente depois de ser solto.
- Um servidor temporário do DST confirmou o chiado antes da posse e após soltar, o mesmo dano durante a posse, o recuo normal, o retorno do movimento e a execução do bote.

---

## 1.7.7 — Animação subterrânea da toupeira

- A toupeira possuída usa o ciclo nativo de andar debaixo da terra. Virar durante a escavação muda a direção sem reiniciar a animação, e possuir uma toupeira enterrada preserva sua posição subterrânea.
- Shift aumenta a velocidade de deslocamento enquanto ela cava, mantendo a reprodução da animação no ritmo original. Espaço ou F continua alternando entre emergir e se enterrar.
- No servidor de teste do DST, a toupeira nativa e a possuída começaram a cavar uma vez e se moveram a 2,75 unidades/s sem Shift. A possuída chegou a 4,26 unidades/s com Shift, manteve o ciclo ao virar e voltou à pose subterrânea ao parar.

---

## 1.7.6 — Seleção de possessão e ataque

- O retorno sem um guizo carregado corta **90%** dos máximos de vida, fome e sanidade no início. Com atributos de 150, os três limites começam em 15. A recuperação e o intervalo de emergência continuam com cinco minutos de jogo. Yuna volta com 1 HP.
- Na projeção, clique numa criatura elegível a até 24 unidades. A alma segue o alvo escolhido e possui ao chegar a 5 unidades, respeitando o vínculo de 36 unidades até o corpo. **Espaço** seleciona a criatura elegível mais próxima. O fantasma também se aproxima e possui com o botão direito.
- Durante a possessão de uma criatura de combate, um clique esquerdo mantém o alvo marcado. A criatura se aproxima e usa seus ataques repetidamente com a recarga normal. O comando termina quando o alvo morre, sai de alcance ou deixa de ser válido. WASD permite reassumir o movimento manual.
- Num servidor de teste, a projeção e o fantasma chegaram aos alvos escolhidos. O hospedeiro perseguiu e acertou um inimigo, e o movimento manual cancelou o alvo. Os testes em Lua também cobriram a nova penalidade e sua recuperação.

---

## 1.7.5 — Postura selvagem e ficha da Yuna

- A visão felina funciona na fase de noite durante toda a postura selvagem. Yuna continua enxergando parada ou atacando de quatro. Sair da postura ou amanhecer desliga o efeito.
- De quatro, Yuna gasta 2 de estamina/s parada, 3,5/s atacando ou 5,5/s correndo. Quando a estamina zera, a postura termina. A seta da barra indica a intensidade do consumo.
- Golpes causam 15% a mais de dano de combate após a armadura enquanto Yuna está de quatro. Fora da postura o multiplicador é removido. Velocidade, dano causado e gasto de fome preservam os valores anteriores.
- A seleção de personagem e a descrição do mod mostram as habilidades e os custos da postura. A [ficha completa da Yuna](FICHA_YUNA.md) reúne atributos, controles, passivas, mana, guizo e riscos da possessão.
- Em um servidor temporário do DST, o mesmo golpe tirou 20 de vida fora da postura e 23 de quatro. O teste confirmou visão à noite com Yuna parada, perda de estamina e retirada da visão e da vulnerabilidade ao esgotar a barra.

---

## 1.7.4 — Visão noturna durante a corrida

- A visão felina liga somente na fase de noite e enquanto Yuna está correndo de quatro. Ela desliga ao parar, atacar, sair do modo selvagem ou amanhecer. Entrar no modo selvagem com Yuna parada nunca liga a visão.
- Nas cavernas, a condição usa o horário do relógio da caverna. Na superfície, noites de lua cheia conservam a iluminação do jogo.
- A opção antiga **Sempre** passa a exigir a corrida noturna, inclusive em mundos já salvos. A opção **Desativada** continua disponível. O servidor decide quando a proteção da visão felina vale e envia esse estado ao cliente.
- O teste em um servidor local passou durante o dia, no entardecer, com Yuna parada à noite, durante a corrida à noite, ao parar e ao amanhecer. Os testes em Lua também cobriram cavernas, lua cheia e o efeito replicado.

---

## 1.7.3 — Encaixe e ritual do Guizo Espiritual

- Yuna tem um encaixe próprio para o guizo na barra de equipamentos. O novo encaixe aparece só nela, sem ocupar um quadrado comum ou tomar o lugar do chapéu, da roupa ou da arma. Para mover um guizo antigo, equipe-o pelo inventário.
- O guizo equipado aparece com o percentual de carga, pode ser recarregado com **Shift + V** e fica equipado ao morrer nos modos com fantasma. Guizos carregados no inventário comum também continuam válidos.
- O aviso da recarga agora preserva a pose de meditação. A animação de fala do jogo interrompia essa pose e cancelava o ritual antes de aplicar a carga.
- O contorno ganhou uma linha preta mais grossa, e o sprite no chão ficou cerca de 44% maior que na 1.7.2. O ícone mantém as dimensões do quadrado do inventário.
- Em um servidor temporário do DST, verificamos o identificador do novo encaixe, a atualização da variável de rede, o guizo chegando a 100%, o consumo do combustível e a retenção do item quando o inventário é derrubado.

---

## 1.7.2 — Tamanho do Guizo Espiritual

- Reduz o ícone no inventário de 128 para 64 pixels e deixa uma margem na parte inferior para a durabilidade. A alteração vale para o guizo vazio e carregado.
- Aumenta o sprite no chão em 2,25 vezes, mantendo o mesmo desenho e ponto de apoio.

---

## 1.7.1 — Ícone e sprite do Guizo Espiritual

- Registra no prefab o atlas, a textura e a animação do Guizo Espiritual. Corrige o quadrado do inventário que mostrava só o percentual e o item invisível no chão.
- Um servidor de teste local carregou a animação do guizo vazio e trocou para a do guizo carregado. O teste em Lua passou a conferir a lista de arquivos de arte do prefab.

---

## 1.7.0 — Guizo no inventário

- O Guizo Espiritual virou um item com desenho original de bronze e uma lua crescente. O ícone fica esverdeado com a carga ativa. O quadrado do inventário mostra **100%** com uma carga ou **0%** quando a carga é gasta. A contagem da exaustão segue disponível no HUD.
- Yuna inicia com um guizo carregado. Ao carregar um save anterior, a carga que estava salva na personagem é convertida em um guizo físico uma única vez. Depois disso, o próprio inventário salva o item e a durabilidade.
- Nos modos com fantasma, o guizo permanece com Yuna após a morte. Ele usa os espaços do inventário principal, para que a queda da mochila não afete o retorno. Em modos que obrigam a escolher outro personagem após morrer, a queda de itens segue a regra do mundo.
- **Shift + V** procura o item antes de começar a meditação. Sem ele, Yuna avisa que precisa do guizo. A recarga leva três segundos e confere o mesmo item, a mana e o combustível antes de gastar os recursos.
- Com o guizo carregado em mãos, o retorno pelos próprios ossos consome a carga ao reviver e deixa o guizo vazio no inventário. Se o guizo estiver vazio ou tiver sido perdido, valem os cinco minutos de exaustão e intervalo da emergência.
- A fabricação nas abas **Personagem** e **Magia** cria um guizo vazio por 2 pepitas de ouro, 1 seda e 1 Combustível do Pesadelo. A receita fica disponível quando Yuna não estiver levando um guizo. Use o ritual para carregar o item novo.
- Os testes simulados passaram com o guizo retido na morte, com uma tentativa de recarga sem item, com descarte durante a recarga e com a conservação da carga nos saves anteriores.

[Desenho do guizo](tools/yuna_spirit_bell.png)

---

## 1.6.1 — Receita do Guizo Espiritual

Quando o indicador mostrar **Guizo 0/1**, abra a aba **Personagem** ou **Magia** e procure **Guizo Espiritual**. O ícone é o sino dourado do jogo. A receita funciona desde o início, sem estação de ciência. Só Yuna viva e de volta ao próprio corpo pode fabricar.

| Como restaurar a carga | Custo | Como usar |
| --- | --- | --- |
| Fabricar o Guizo Espiritual | 2 pepitas de ouro, 1 seda e 1 Combustível do Pesadelo | Menu de fabricação. Funciona com zero de mana. |
| Ritual de meditação | 50 de mana e 1 Combustível do Pesadelo | Shift + V por 3 segundos de meditação. |

- A fabricação restaura **1/1** diretamente na personagem, mesmo com o inventário cheio. O guizo continua ligado à Yuna quando ela morre. O retorno pelos ossos consome a carga.
- O servidor bloqueia a fabricação com carga cheia, durante o ritual, em projeção ou como fantasma. A receita fica disponível novamente quando a carga é gasta. A contagem de cinco minutos da exaustão é preservada.
- A carga restaurada continua salva ao desconectar. A atualização mantém as cargas e os tempos de exaustão da versão 1.6.0.
- Os testes em Lua 5.1 cobriram o bloqueio para outros personagens, a cobrança dos ingredientes, a tentativa de fabricar em duplicidade, o inventário cheio, o retorno com a carga fabricada e a persistência da exaustão. A cobrança também foi conferida com funções do construtor do DST e inventário simulado. Falta validar o menu e a sincronização em partida real.

---

## 1.6.0 — Guizo espiritual e balanceamento

### Como usar o guizo

- Cada Yuna começa com **1/1 carga**, inclusive ao abrir um save da versão anterior pela primeira vez. O guizo é uma habilidade exclusiva dela. Não ocupa espaço, não cai no chão e não pode ser transferido.
- Como fantasma livre, chegue a até **5 unidades** e clique com o **botão direito nos ossos da morte atual**. O servidor verifica a personagem, o dono e a morte. O retorno consome a carga e remove os ossos somente depois da confirmação. Yuna volta com **1 de vida**, sem custo de mana. Resgates por aliados e outras formas de ressurreição do jogo preservam a carga.
- Para recarregar em vida, use **Shift + V** e complete **3 segundos** de meditação com pelo menos **50 de mana** e **1 Combustível do Pesadelo** no inventário. O servidor confere ambos no início e no fim e só cobra ao concluir. Interromper o ritual preserva os recursos. Se você alterou a tecla de meditação, use Shift com a tecla escolhida. **V** sozinho continua sendo a meditação comum.
- O indicador junto da mana mostra a carga e o tempo restante. Como fantasma, a faixa no topo e a dica sobre os ossos indicam quando o retorno está disponível.

### Emergência com o guizo vazio

- Sem carga, o mesmo clique nos próprios ossos permite voltar com **1 de vida**. Uma única contagem de **300 segundos de jogo** controla a exaustão e o bloqueio de outra emergência. Não há recarga automática do guizo.
- A exaustão corta **70% dos máximos de vida, fome e sanidade**. Os tetos retornam gradualmente ao normal. Aumentar os tetos não recupera pontos nas barras. Outras penalidades do jogo continuam valendo.

| Tempo após a emergência | Teto de cada atributo com base 150 e sem outras penalidades |
| --- | ---: |
| Imediatamente | 45 |
| 1 min | 66 |
| 2 min | 87 |
| 3 min | 108 |
| 4 min | 129 |
| 5 min | 150 |

- Se Yuna morrer de novo com o guizo vazio durante esse tempo, ainda pode possuir animais, esperar a contagem terminar como fantasma ou usar os meios de resgate do mundo. É possível recarregar em vida e gastar uma carga normal durante a exaustão. Isso preserva o tempo restante.
- A carga, a identificação da morte e o tempo restante são salvos ao desconectar. O relógio volta a correr ao entrar. Em um save antigo com Yuna já morta e sem identificador de morte, a migração procura os ossos mais próximos do mesmo usuário e da mesma personagem.

### Mana e possessão

- Fantasma livre recupera **3 de mana/s**, inclusive em movimento. Projeção livre com o corpo vivo recupera **1/s**. Yuna viva e em repouso recupera **1/s** e meditando recupera **3,5/s**.
- Possuir um animal requer **5 de mana disponíveis** e independe da carga e da exaustão. A possessão mantém o consumo de **2/s** para animais pacíficos e **3,5/s** para animais de combate. Chefes e jogadores continuam bloqueados.
- Se o animal morre com Yuna viva e ainda no controle, ela recebe **metade da vida efetivamente perdida durante a possessão**, somada até o limite da vida máxima do animal na entrada. A conta inclui o golpe fatal e desconta a parte do golpe que excedeu a vida restante. Cura não apaga perdas anteriores.
- Exemplo com um animal de 100 de vida máxima já ferido ao ser possuído. Se ele começa com 40 e morre sem curar, Yuna sofre 20. Se as perdas somadas chegarem a 120 por causa de curas, o choque fica limitado a 50. Soltar antes da morte ou possuir como fantasma evita o choque. Cada nova possessão começa uma conta nova.

### Outros ajustes

- As garras passam de 34 para **27,2** de dano padrão, ou **40,8** no modo selvagem. O terceiro acerto recupera **2 de estamina** em vez de 8. O multiplicador de 1,5×, o sangramento, a corrida e a esquiva mantêm os valores anteriores.
- A visão noturna padrão exige o modo selvagem. O capuz levantado sem chapéu protege **70%** da chuva. Mundos com configurações salvas podem manter os valores anteriores de dano das garras e visão noturna.
- Pratos preparados de peixe dão **25% a mais de cura positiva**. Uma porção que curava 40 passa a curar 50. Fome e sanidade seguem a receita. Carnes voltam a aplicar as penalidades normais.

### Verificação

Os 16 scripts passaram pela compilação de sintaxe em Lua 5.1. O teste em [tools/test_yuna_balance.lua](tools/test_yuna_balance.lua) simula os componentes do jogo e cobre o guizo, os 300 segundos de recuperação, a reconexão, a possessão, o dano, os atalhos, as regras de balanceamento e o indicador de mana. A partida real e a sincronização entre dois clientes ainda precisam de validação dentro do DST.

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
- [Poses no jogo renderizadas pelo código](tools/yuna_poses.png) · [Poses com capuz](tools/yuna_hood.png)

## Controles e Atalhos Padrão

| Tecla / Botão | Ação | Observações |
| :--- | :--- | :--- |
| **`X`** | Projeção Espiritual / Voltar ao Corpo | Deixa o corpo no chão e flutua como espírito (`>= 5` de mana). Pressionar novamente volta ao corpo. |
| **`Z`** | Modo selvagem | Mais velocidade e dano causado. Gasta estamina até parada e recebe 15% a mais de dano de golpes. Exige 15 de estamina para entrar. |
| **`H`** | Capuz de gatinho | Levantado sem chapéu, protege 70% da chuva e habilita a Caça Furtiva no entardecer, à noite e nas cavernas. |
| **Botão do meio** | Blink | Teleporte de até 5,5 unidades no corpo da Yuna ou no animal possuído. Custa 10 de mana e recupera em 1,5 s. Atalho configurável. |
| **`V`** | Meditação | Senta e recupera **`+3.5` mana/s**, **`+2.5` sanidade/min**, **`+0.5` vida/s** e **`+10` estamina/s**, consumindo **`-0.5` fome/s**. |
| **Fabricação → Personagem ou Magia** | Guizo Espiritual | Sem um guizo no inventário, fabrique um item vazio com 2 pepitas de ouro, 1 seda e 1 Combustível do Pesadelo. |
| **`Shift + V`** | Carregar o guizo | Em vida e com o guizo vazio equipado ou no inventário, medite por 3 segundos. Custa 50 de mana e 1 Combustível do Pesadelo ao concluir. |
| **`Shift`** (possuindo animal) | Correr / Acelerar | Multiplica velocidade (`1.55x` terrestre / `13.0` voo de pássaro) e animação (`1.45x`). |
| **`Espaço`** (possuindo animal) | Habilidade Especial | Decolar/pousar (pássaro), emergir/esconder (toupeira), casco (slurtle/snurtle/rocky/spider_hider), isca (worm) ou ataques especiais de `CREATURE_SPECIALS`. |
| **Botão esquerdo** | Atacar ou selecionar | Garras desarmada (27,2 de dano padrão ou 40,8 no modo selvagem). Na projeção, segue uma criatura para possuir. Com um hospedeiro de combate, fixa o alvo de ataque. |
| **Botão direito** | Possuir, soltar ou reviver | Clique em um animal para segui-lo e possuir ao chegar perto. Durante a possessão, solte o animal. Como fantasma livre, clique nos próprios ossos para usar uma carga ou a emergência disponível. |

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
  - O choque ao morrer o animal corresponde à metade das perdas reais de vida durante a possessão, limitadas à vida máxima do animal na entrada.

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
- **Aggro e regras de segurança:** inimigos continuam hostis ao animal possuído (tag `yuna_possessed` + tag temporária `character` + scan de aggro `0.5s`); jogadores (`isplayer`) e chefes nunca podem ser possuídos; o choque só atinge Yuna viva se o animal morrer durante a possessão.

### Possessão como fantasma e retorno pelos próprios ossos
- O servidor identifica a morte atual e o dono de `skeleton_player` ou `shallow_grave_player`. O botão direito usa uma carga ou a emergência disponível, a até 5 unidades dos ossos. Yuna volta com 1 de vida.
- O guizo vazio não impede a possessão. Veja as regras atuais de recarga e exaustão na [ficha da Yuna](FICHA_YUNA.md#guizo-espiritual).

### Sistema de Mana (`0–100`) & `YunaManaBadge`
- Barra azul vertical (**top-down**, `circular_meter = false`) ao lado dos status padrão, com ícone e setas de taxa.
- **Recuperação** de 1 de mana/s em repouso ou projeção livre em vida, 3/s como fantasma livre e 3,5/s meditando.
- **Possessão** requer 5 de mana disponíveis para começar e consome 2/s em animal pacífico ou 3,5/s em animal de combate.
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

### Blink no corpo e durante a posse

- O salto tenta as distâncias de 5,5, 4,5, 3,5, 2,5 e 1,5 unidades, nessa ordem. O rastro termina onde o personagem chega.
- No próprio corpo, Yuna respeita as regras nativas de teleporte. Durante a posse, o salto respeita o alcance da projeção e o terreno da criatura.
- São 10 de mana, 1,5 s de recarga compartilhada e 0,4 s de invulnerabilidade.

### Estamina (`0–100`), `YunaStaminaBadge` & Modo Selvagem `1.5x`
- Inspirado no multiplicador do *red mode* do mod de referência **芒伊木** (`3027486043`).
- `externaldamagemultipliers:SetModifier(inst, 1.5, "yuna_quad_dmg")` no modo de 4 patas (`27,2` → **`40,8`** nas garras, período `0.28s`).
- Exige **`>= 15`** de estamina para entrar no modo selvagem; ao zerar, sai automaticamente.
- **Dreno no modo selvagem** de 5,5/s correndo, 3,5/s atacando e 2/s parada. Golpes causam 15% a mais de dano de combate após a armadura durante a postura.
- **Recuperação fora do modo selvagem:** `+10.0/s` meditando, `+7.5/s` parado/em projeção, `+4.5/s` andando.
- Badge dourado posicionado logo abaixo da **Mana** (oculto durante possessão de animal e em modo fantasma).

### HUD de Vida do Animal Possuído (`YunaAnimalHealthBadge`)
- Ao possuir um animal, os medidores pessoais da Yuna (`heart`, `stomach`, `brain`, `moisturemeter`, `boatmeter`, `yuna_stamina`) ficam ocultos e o badge **`YunaAnimalHealthBadge`** aparece no lugar do coração, mantendo a **Mana** visível.
- Sincronizado via netvars `_yuna_animal_hp` e `_yuna_animal_maxhp` (`healthdelta` + dedupe no `UpdateProjection`), com rótulo `HP/Max` (ou `∞` para peixes sem vida), pulsos de dano/cura e alerta abaixo de `25%`.

### Proteção do capuz
- O capuz levantado sem chapéu concede 70% de proteção contra chuva. Equipar um chapéu ou abaixar o capuz remove o bônus.

### Dieta da Yuna
- Só a cura positiva de pratos preparados de peixe recebe o multiplicador de 1,25. Fome, sanidade e penalidades alimentares seguem as regras do jogo.

### Passivas Felinas de Combate (`yuna_skills.lua`)
- **Garras Sangrentas (combo de 3 golpes no modo selvagem):** desarmada em 4 patas, o **3º acerto** dentro de `3.5s` causa **`+15`** de dano instantâneo, aplica sangramento (**`6` dano/s por `4s` = `24` total**, FX `minotaur_blood1`), `shadowstrike_slash_fx` e recupera **`+2` de estamina**.
- **Caça Furtiva (emboscada noturna com capuz):** com capuz levantado (sem chapéu), ao entardecer, à noite ou em cavernas, fora de combate há `>= 8s` e fora de recarga (`10s`), partículas vermelhas (**`yuna_ambush_fx`**) ficam ativas ao redor da Yuna e o primeiro golpe causa **`+75%` de dano bônus** (mínimo `15`, FX `shadowstrike_slash2_fx`).

---

## Arquivos Principais Criados / Modificados

- `yuna_nekomimi/modinfo.lua` — configurações de teclas (`Mouse3` padrão em `KEY_DODGE`, `KEY_MEDITATE`, etc.) e descrição atualizada.
- `yuna_nekomimi/modmain.lua` — registro de prefabs/stategraphs/RPCs, hooks de `skeleton_player`, `shallow_grave_player`, `playercontroller`, `hoverer`, `statusdisplays` e handlers de `Mouse3`.
- `yuna_nekomimi/scripts/prefabs/yuna.lua` — Mana, Estamina, netvars (`_yuna_vessel`, `_yuna_animal_hp`, `_yuna_skeleton`), capuz com 70% de proteção, dieta de peixes, `1.5x` dano selvagem, anti-fuga fantasma, revive `1` HP.
- `yuna_nekomimi/scripts/prefabs/yuna_spirit_bell.lua` — item com durabilidade, ícones e retenção na morte nos modos com fantasma.
- `yuna_nekomimi/scripts/yuna_bell.lua` — limite da receita, vínculo com os ossos, ritual, carga, retorno, exaustão e persistência.
- `yuna_nekomimi/scripts/yuna_projection.lua` — projeção, possessão, habilidades, controle de vida e cálculo do choque por animal.
- `yuna_nekomimi/scripts/yuna_skills.lua` — `Dodge`/Blink, `ToggleMeditate` (+partículas +HP/fome), `AttachCombatPassives` (Garras Sangrentas + Caça Furtiva + FX vermelho).
- `yuna_nekomimi/scripts/yuna_spirit_controls.lua` — controles cliente, hoverer sem sobreposição, highlights de visão espiritual/esqueleto, banner de fantasma/mana, labels de especiais e `Mouse3 blink`.
- `yuna_nekomimi/scripts/prefabs/yuna_spirit.lua` — entidade do espírito projetado + `Dissipate()`.
- `yuna_nekomimi/scripts/prefabs/yuna_meditate_fx.lua` — partículas azuis `VFXEffect` da meditação.
- `yuna_nekomimi/scripts/prefabs/yuna_ambush_fx.lua` — partículas vermelhas `VFXEffect` da Caça Furtiva.
- `yuna_nekomimi/scripts/widgets/yuna_mana_badge.lua` — medidor de mana e tempo de exaustão.
- `yuna_nekomimi/scripts/widgets/yuna_stamina_badge.lua` — HUD de Estamina top-down.
- `yuna_nekomimi/scripts/widgets/yuna_animal_health_badge.lua` — HUD de Vida do animal possuído.
- `tools/generate_yuna_sprites.py` — calibração `calibrate_dst_gamma`.
- `tools/verify_mod.py` — lista de arquivos obrigatórios e validação binária atualizada.
- `tools/test_yuna_balance.lua` — testes com componentes simulados em Lua 5.1.

## Créditos

Yuna é uma personagem de fã gratuita e não oficial, baseada nos esboços originais do criador. O desenvolvimento teve auxílio de IA no código, na arte procedural, na localização e nos testes.

- Modelo base da personagem e configuração do Spriter. [Extended Sample Character DST, de Dragon Wolf Leo](https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether)
- Inspiração para a movimentação no modo selvagem e a projeção espiritual. [MangEM (芒伊木), de Mem-芒伊木 e colaboradores](https://steamcommunity.com/sharedfiles/filedetails/?id=3027486043)
- Don't Starve Together e Don't Starve Mod Tools são da Klei Entertainment.

[Guia completo da personagem, controles e mecânicas](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE.md)
