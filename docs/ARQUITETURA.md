# Arquitetura

Referência da organização técnica do jogo. As regras de negócio estão em [REGRAS.md](REGRAS.md); as convenções de código, em [PADROES.md](PADROES.md); as decisões que justificam esta arquitetura, em [decisions/](decisions/README.md).

**Estado (16/12/2026):** a F1 implementou o núcleo, a entrada, a grade de construção, o terreno com elevação, a navegação e a cena de protótipo; a F2, personagem, inventário, equipamento, consumíveis, baú, coleta, itens no chão e região em dados; a F3, obras com materiais, componentes compartilhados, combate, criaturas vinculadas e selvagens, fabricação e missões. Os demais módulos são criados na fase indicada em [ROADMAP.md](ROADMAP.md); a árvore de diretórios no fim deste documento marca o que já existe.

## 1. Visão geral

Herologia é um RPG para PC, single-player, com **lógica 2D** e **apresentação 2.5D isométrica** em pixel art. Os pilares (combate em tempo real, exploração, coleta, construção e administração de bases, criaturas, progressão e uma narrativa com várias tradições mitológicas) têm peso equivalente; a base não é um sistema secundário, e a arquitetura trata os módulos dela com o mesmo cuidado dos demais. A arquitetura segue quatro ideias:

1. **A lógica não depende da apresentação** (GER-001). Regras de jogo vivem em classes de domínio testáveis sem cena; nós e cenas são adaptadores que mostram e alimentam esse domínio.
2. **Dados fora do código.** Itens, criaturas, estruturas, receitas, talentos e habilidades são definições em `Resource` (`.tres`) dentro de `data/`. Balancear não exige mudar código.
3. **Módulos com contratos explícitos** (GER-004). Pedidos passam por contratos pequenos; notificações passam por sinais.
4. **Estado persistível por construção.** Todo estado que sobrevive ao fechamento do jogo é um dado simples com identificadores estáveis (PER-001).

```mermaid
flowchart TB
    UI[UI<br/>menus, HUD, inventário, construção]
    PRES[Apresentação 2.5D<br/>sprites, ordenação, luz, sombra, VFX]
    NODES[Adaptadores de cena<br/>CharacterBody2D, áreas, navegação]
    DOM[Domínio<br/>regras, estado, serviços dos módulos]
    CORE[Núcleo<br/>eventos, relógio, registro de dados, sessão]
    DATA[(Definições<br/>data/*.tres)]
    SAVE[(Saves JSON<br/>user://saves)]

    UI --> DOM
    PRES --> NODES
    NODES --> DOM
    DOM --> CORE
    CORE --> DATA
    CORE --> SAVE
    DOM -. sinais .-> NODES
    DOM -. sinais .-> UI
```

Leia "A → B" como "A depende de B". As setas tracejadas são notificações: o domínio emite sinais e não sabe quem está ouvindo.

## 2. Camadas e responsabilidades

| Camada | Onde | Contém | Não pode |
|---|---|---|---|
| Núcleo | `src/core/` | Barramento de eventos, relógio do mundo, registro de definições, serviço de save, sessão de jogo | Conhecer regras de um módulo específico |
| Compartilhado | `src/shared/` | Utilitários puros (coordenadas, identificadores, matemática) | Ter estado ou depender de nós da cena |
| Domínio | `src/<modulo>/` | Estado e regras de cada módulo, em classes `RefCounted` | Ler sprites, luzes, câmera ou entrada |
| Adaptadores de cena | `src/<modulo>/` (cenas `.tscn` e scripts de nó) | Física, navegação, entrada, ligação entre nó e domínio | Decidir regras de jogo por conta própria |
| Apresentação | `src/presentation/` | Ordenação visual, iluminação, sombras, shaders, partículas, animação | Mudar estado do jogo |
| Interface | `src/ui/` | Telas e HUD | Calcular regras; ela pede ao domínio |

Por que o domínio fica em `RefCounted` e não em nós: testes sem árvore de cena são rápidos e determinísticos, e a simulação resumida de regiões fora de foco (TMP-003) precisa rodar sem cena carregada.

## 3. Módulos

| Módulo | Responsabilidade | Depende de | Recebe | Disponibiliza | Regras | Testes principais | Fase |
|---|---|---|---|---|---|---|---|
| **core** | Eventos globais, relógio, registro e validação de definições, sessão (raiz de composição), save e migrações, preferências, entrada por contextos | shared | Definições de `data/`, saves, preferências, entrada | `EventBus`, `Settings`, `InputRouter`, `DataRegistry`, `GameSession` (autoloads); `WorldClock`, `SaveStore`, `SaveMigrations`, `DefinitionRegistry`, `InputActions`, `InputContexts`, `PlayerSettings`, `NewGameState` | GER-003, GER-007, TMP-001, TMP-002, TMP-005, PER-*, ACE-001, ACE-002, ACE-008 | Registro recusa ID duplicado e referência quebrada; relógio não perde nem repete tempo; save ida e volta e migração; contextos de entrada | F1–F2 |
| **shared** | Funções puras e tipos utilitários | nada | — | `IsoMath`, geração de IDs | VIS-001, GER-003 | Conversões de coordenadas | F0 |
| **character** | Movimento, atributos e fórmulas do jogador, combate do jogador (ataque, habilidade, esquiva, lançamento do vínculo) | core, components, combat | Ações de entrada, modificadores por fonte (equipamento, efeitos), tempo | `CharacterStats` (consumidor do relógio; compõe `ModifierSet` e `ResourcePools`), `CharacterSettings`, `PlayerCombat`, posição lógica | MOV-*, PRG-002, PRG-007 a PRG-011, CMB-002, CMB-008, CMB-010 | Fórmulas, limites, modificadores, regeneração por intervalo, efeitos | F1–F3 |
| **components** | Vida, Vigor, Energia, modificadores e efeitos compartilhados entre jogador, criaturas e inimigos (CMB-003) | core | Dano, curas, efeitos, tempo | `ResourcePools`, `ModifierSet`, `StatModifier`, `StatIds` | CMB-002, CMB-003, CMB-005, PRG-009, PRG-010 | Limites, regeneração, efeitos com duração | F3 (extraídos do `CharacterStats`) |
| **combat** | Golpes, cálculo de dano, afinidades, acerto e resolução | components, core, world (terreno e alcance) | Atacante, alvo, golpe, definições de afinidade | `CombatSettings` (tabela de afinidades, esquiva, derrota), `AttackDefinition`, `AttackRunner`, `DamageCalculator`, `CombatGeometry`, `Combatant`, `CombatService` (sinais `struck` e `defeated`) | CMB-001, CMB-003, CMB-004, CMB-007, CMB-010 | Cada etapa do cálculo; tabela só com afinidades existentes; acerto por forma lógica; recarga | F3 (básico), F4 |
| **inventory** | Itens, inventário em espaços, equipamento, durabilidade, provedor de materiais | core, components (`StatModifier`), character (uso de consumíveis) | Itens de coleta, transferências, pedidos da interface | `Inventory` e `Equipment` (API pública: `fit_count`, `add`, `take`, `put`, `move`, `move_to`, `transfer_to`), `ItemStack`, `ItemDefinition`, `ItemUse` (uso de consumíveis sobre o `CharacterStats`), `MaterialProvider` (inventário e baús em ordem, CON-008) | INV-001 a INV-005, INV-007, INV-008 | Empilhamento, transbordo, recusa atômica, transferência, durabilidade, equipamento | F2 |
| **world** | Regiões em dados, terreno, recursos e coleta, itens no chão, regeneração, transições, exploração, eventos, influência | core, inventory (API pública) | Ações de coleta, tempo | `RegionDefinition`, `RegionState` (consumidor do relógio), `RegionBuilder`, `GatheringService`, `WorldItems`, `ItemTransfer` | COL-*, MUN-001 a MUN-003, MUN-009 | Regressão da região do protótipo; coleta sem perda; montes no chão; regeneração no instante certo | F1 (cena de teste), F2–F9 |
| **creatures** | Espécies, traços, instâncias vinculadas, equipe, vínculo, companheiras e selvagens no mundo | core, components, combat (golpes e participantes) | Vínculo, tempo, comandos | `SpeciesDefinition`, `CreatureTraitDefinition`, `CreatureSettings`, `CreatureInstance`, `CreatureRoster` (consumidor do relógio), `Binding`; nós `CompanionCreature`, `WildCreature`, `CreatureDirector` | CRI-001 a CRI-005, CRI-011 a CRI-013, CMB-009 | Chance de vínculo monotônica e com teto; instância independente; equipe limitada; save | F1 (navegação), F3, F5 |
| **base** | Grade de construção, posicionamento, obras, produção, trabalhadores, armazenamento da base, funcionamento à distância | core, inventory e creatures (via contratos) | Pedidos de construção, materiais, trabalhadores, tempo | Estruturas com estado de obra (consumidor do relógio), entrega de materiais, devolução, armazenamento, ponto de descanso; `ConstructionSettings` | CON-*, INV-009, CMB-006, PRD-*, TRB-*, TMP-003 | Validação por motivo; equivalência entre simulação detalhada e à distância | F1 (grade), F3, F6–F7 |
| **crafting** | Receitas e fabricação manual | core, inventory | Pedido de fabricação, provedor de materiais | `RecipeDefinition`, `Crafting` | PRD-001, PRD-004 | Tudo ou nada; excedente | F3 |
| **progression** | Talentos, especializações, pesquisa | core | Experiência, pontos | Modificadores para outros módulos | PRG-* | Requisitos de talento | F8 |
| **quests** | Missões em dados, progresso por eventos, itens de missão | core (só eventos), inventory (recompensas) | Eventos do jogo (`EventBus`) | `QuestDefinition`, `QuestObjective`, `QuestLog` | MUN-004, MUN-010, INV-006 | Avanço por evento; cadeia; entrega; save | F3 |
| **threats** | Ameaças à base e eventos regionais | core, world, base (via contratos) | Tempo, influência, configuração | Avisos e eventos de ameaça | MUN-005 a MUN-007 | Aviso prévio; nenhuma perda irreversível | F9 |
| **knowledge** | Diário de conhecimento | core (só eventos) | Descobertas | Entradas e desbloqueios | — | Persistência e desbloqueio | F8 |
| **presentation** | Ordenação, luz, sombra, oclusão, shaders, VFX | adaptadores (leitura) | Estado e sinais | Imagem | VIS-* | Checklist visual manual | F1 |
| **ui** | Telas e HUD, navegáveis por foco | domínio (leitura e pedidos), `InputRouter` | Sinais | Pedidos do jogador | GER-006, ACE-003 a ACE-008 | Fluxos navegáveis sem mouse; contexto modal | F1 em diante (inventário na F2) |

Notas:
- "Fase" é quando o módulo nasce; ele cresce nas fases seguintes.
- Os módulos `quests` (P-16), `threats` (P-25) e `knowledge` (P-29) não estavam na tabela original do design; as três propostas foram aprovadas. O módulo `survival` foi retirado em 02/12/2026 com a sobrevivência do jogador (SOB-001 e SOB-002 revogadas).
- As fases seguem o roadmap revisado em 01/12/2026 (estágios A a E).

## 4. Dependências entre módulos

```mermaid
flowchart LR
    core --> shared
    components --> core
    inventory --> core
    world --> core
    creatures --> core
    progression --> core
    quests --> core
    base --> core
    combat --> components
    combat --> world
    creatures --> components
    creatures --> combat
    character --> core
    character --> components
    character --> combat
    inventory --> components
    inventory --> character
    crafting --> inventory
    quests --> inventory
    world --> inventory
    base --> inventory
    base -. MaterialProvider .-> inventory
    base -. WorkerProvider .-> creatures
    character -. modificadores .-> progression
    threats -. contratos .-> base
    threats --> world
```

Leia "A → B" como "A depende de B", a mesma convenção do diagrama da seção 1. As linhas tracejadas são contratos: o módulo de origem conhece só o contrato, nunca a classe concreta do destino.

- **`components`:** desde a F3 os recursos e os modificadores são componentes (CMB-003). `StatModifier` e a lista de estatísticas (`StatIds`) moram aqui, para o inventário e as criaturas não dependerem do personagem.
- **`combat --> world`:** o acerto usa o terreno lógico (nível e rampas) e a regra de alcance de `Interaction` (VIS-003).
- **`creatures --> combat`:** companheiras e selvagens são participantes do combate e usam `AttackRunner`; o combate não conhece criaturas.
- **`quests --> inventory`:** a missão entrega a recompensa no inventário; as missões recebem acontecimentos só pelo `EventBus`, ligado pela sessão (MUN-004).
- **`world --> inventory`:** o mundo usa a API pública do inventário (`fit_count`, `add`, `take`, `put`) e as pilhas (`ItemStack`); o inventário não conhece o mundo. Por ser uma dependência num sentido só, para um módulo mais baixo, não precisa de contrato separado.
- **`base --> inventory`:** uma construção com armazenamento (o baú, INV-009) guarda um `Inventory` próprio, criado e salvo pela `BaseState`. É a mesma dependência num sentido só de `world --> inventory`: a base usa a API pública e o inventário não conhece a base. O pedido de materiais das obras (F3) continua indo pelo contrato `MaterialProvider`.
- **`inventory --> character`:** equipamentos declaram `StatModifier` e validam a estatística alvo em `CharacterStats.is_stat`. O personagem não conhece o equipamento: a `GameSession` entrega a ele os modificadores do equipamento por fonte (PRG-010).
- **Raiz de composição:** `src/core/session/` (`GameSession`, `NewGameState`) e `src/core/save/migrations/` criam e ligam os serviços de todos os módulos. Ficam acima dos módulos e não são importados por nenhum deles; o resto do núcleo continua sem conhecer módulos.

Regras para manter o grafo saudável:
- **Sem ciclos.** Se dois módulos precisam conversar nos dois sentidos, um deles usa sinal ou evento para a volta.
- **Contratos pequenos.** `MaterialProvider` tem algo como `has_materials(cost)`, `reserve(cost)`, `consume(reservation)` e `release(reservation)`; não expõe pilhas nem espaços.
- **Modificadores em vez de dependência direta.** Progressão, equipamentos e efeitos produzem modificadores (por exemplo, +10% de velocidade de coleta). Quem calcula o valor final aplica a lista de modificadores sem saber de onde vieram.
- **Configuração de dificuldade:** fica num objeto da `GameSession`, salvo com a partida. Os módulos leem só o valor que lhes interessa (ex.: as ameaças leem a frequência configurada) e nunca conhecem as predefinições (DIF-001).
- **Pontos de atenção:** a base é o módulo com mais integrações (inventário, criaturas, mundo, tempo, save). Ela entra no roadmap depois que esses contratos existem, a F1 valida a grade e a F3 uma construção simples real; o sistema completo vem nas F6 e F7.

## 5. Comunicação

Ver [ADR 0003](decisions/0003-comunicacao-entre-modulos.md).

| Situação | Mecanismo | Exemplo |
|---|---|---|
| Pai e filho na mesma cena | Chamada direta para baixo, sinal para cima | O personagem chama `play("walk")` no sprite; o componente de vida emite `depleted` |
| Um módulo pede algo a outro | Contrato (classe base ou objeto com métodos conhecidos) injetado pela sessão | A obra pede materiais ao `MaterialProvider` |
| Algo aconteceu e vários podem se interessar | Sinal do serviço do módulo ou do `EventBus` | `EventBus.creature_captured(instance_id)` alimenta missões, conquistas e HUD |
| Configuração vinda de dados | `DataRegistry.get_definition(id)` | A obra lê a `BuildingDefinition` |

O `EventBus` só declara sinais. Ele não guarda estado e não tem lógica. Sinais globais são poucos e documentados no próprio arquivo; eventos internos de um módulo ficam no serviço do módulo.

## 6. Dados

Ver [ADR 0004](decisions/0004-modelagem-de-dados.md).

| Tipo de dado | Forma | Onde | Muda durante o jogo? | Persistido? |
|---|---|---|---|---|
| Definição estática | `Resource` com `class_name` (ex.: `ItemDefinition`) | `data/<tipo>/*.tres` | Não (GER-002) | Não; só o ID é referenciado |
| Configuração do jogo | `Resource` de configuração | `data/config/` | Não | Não |
| Instância dinâmica | Classe `RefCounted` com `to_save_data()` e `from_save_data()` | Estado do módulo | Sim | Sim |
| Estado temporário | Campos de nó ou de domínio marcados como transitórios | Adaptadores | Sim | Não |
| Dado derivado | Calculado sob demanda ou em cache invalidável | Domínio | Sim | Não (é recalculado) |
| Preferências do jogador | JSON | `user://settings.json` | Sim | Sim, fora do save |

- **Identificadores:** definições usam `categoria.nome`; instâncias, um ID gerado de 32 caracteres hexadecimais (GER-003).
- **Relacionamentos:** sempre por ID. Uma instância de criatura guarda `species_id`, nunca a referência ao `Resource`; a referência é resolvida pelo `DataRegistry`.
- **Fonte única:** um dado tem um dono. A quantidade de um item está no inventário que o contém; a lista de estruturas, no registro da base. Ninguém mantém cópias que precisem ser sincronizadas.
- **Classificação das criaturas em dados (CRI-004, CMB-007):** afinidades, famílias, origens e capacidades são definições em `data/affinities/`, `data/families/`, `data/origins/` e `data/capabilities/`, e a tabela de multiplicadores de afinidade é um `Resource` em `data/config/`. Assim o combate começa antes da taxonomia final, e trocar a lista não muda código. Ver [ADR 0010](decisions/0010-taxonomia-de-criaturas-em-dados.md).
- **Regiões como unidades independentes (MUN-009, ADR 0018):** cada região é uma `RegionDefinition` em `data/regions/` (tamanho, chão, níveis, rampas, objetos fixos, recursos posicionados, estruturas iniciais, pontos de partida, semente da variação) e pode ser carregada sozinha. `RegionBuilder` monta o terreno lógico a partir dela, sempre do mesmo jeito; o que muda em jogo fica em `RegionState` (recursos coletados e quando voltam) e em `WorldItems` (montes no chão), salvos à parte.
- **Conteúdo narrativo em dados:** missões e diálogos são definições, não código. A ferramenta de diálogo (própria ou addon) é uma decisão Pendente, a registrar em ADR antes do conteúdo do Ato I. O conteúdo narrativo fica em `data/`, no próprio repositório, que é privado (ADR 0015).
- **Validação de dados em duas etapas (GER-007, ADR 0018):** ao iniciar (e num teste automatizado), o `DefinitionRegistry` confere cada definição sozinha (`validate()`: formato do ID, categoria, campos obrigatórios, limites, coerência interna) e, depois de carregar todas, as referências (`validate_references(registry)`, declarado por cada classe de definição com `check_reference`). Referência quebrada ou de categoria errada recusa a definição, e as que dependiam dela caem em cascata. As mensagens dizem o arquivo, o ID, o campo e a referência.

## 7. Espaços de coordenadas e apresentação 2.5D

Ver [ADR 0002](decisions/0002-logica-e-apresentacao-2-5d.md) e as regras VIS-001 a VIS-005.

| Espaço | Tipo | Usado por |
|---|---|---|
| Célula lógica | `Vector2i` | Construção, ocupação, regras de terreno, coleta |
| Ponto de chão | `Vector2` (posição do nó) | Física, navegação, distância e alcance |
| Elevação | `int` (nível lógico) | Colisão entre níveis, navegação, construção, ordenação |
| Deslocamento visual | `Vector2` (filhos visuais do nó) | Sprite, sombra, efeitos |

- `IsoMath` (`src/shared/iso/iso_math.gd`) converte célula ↔ ponto de chão na projeção 2:1 de 32 × 16 px, e elevação → deslocamento visual.
- A entidade tem um nó raiz no ponto de chão com a colisão de pé. O sprite é filho, deslocado pela elevação. Assim, a física e a navegação do Godot trabalham no plano do chão e o sprite pode subir sem mover a colisão.
- A ordenação visual começa com `y_sort_enabled` e ganha regras específicas para estruturas altas e de várias partes (VIS-004). As regras finais saem do protótipo da Fase 1 (PD-10).
- Iluminação: `Light2D`, `LightOccluder2D`, `CanvasModulate` e shaders ficam em `src/presentation/` e não alteram colisão nem regras.

## 8. Tempo e simulação

- O `WorldClock` é o único relógio do mundo (TMP-001). Ele avança só fora de pausa.
- **Entrega integral do tempo (TMP-005, [ADR 0016](decisions/0016-entrega-integral-do-tempo.md)):** sistemas que evoluem com o tempo são consumidores do relógio (`add_consumer`): recebem `advance_time(from, to)` e, se tiverem instantes de mudança, declaram `next_time_boundary(after)`. O relógio separa o tempo do mundo (`elapsed_seconds`) do já entregue (`processed_seconds`); por quadro entrega no máximo `max_ticks_per_frame` passos (ticks fixos, TMP-002, ou passos maiores quando atrasado) e guarda o resto, sem descartar. Saltos e saves entregam tudo (`catch_up`). Nada roda regra em `_process`.
- Consumidores na F2: `RegionState` (retorno de recursos) e `CharacterStats` (regeneração e fim de efeitos).
- **Base e regiões à distância (TMP-003):** a direção definiu que a base continua funcionando de forma coerente com o jogador longe. A técnica, aprovada com os requisitos R1 a R12 do design (continuidade, equivalência, ordem dos eventos, necessidades, rotinas, filas, estoques, ameaças, atualização do tempo, custo, relatório de retorno, trabalho fora da base), é a simulação por segmentos da [ADR 0006](decisions/0006-tempo-e-simulacao.md), implementada na F7.
- Todo sistema que evolui com o tempo é escrito como "avançar um intervalo", com o tick sendo só um intervalo pequeno; testes comparam passos pequenos com um intervalo grande (PRD-002, R2).

## 8.1. Entrada e acessibilidade

Ver [ADR 0009](decisions/0009-entrada-e-acessibilidade.md) e as regras ACE-001 a ACE-006.
- Toda entrada passa por ações do `InputMap`, com atalhos de teclado e mouse e de gamepad desde a F1. Nenhum script lê teclas ou botões diretamente.
- **Contextos (ACE-008, [ADR 0017](decisions/0017-contextos-de-entrada.md)):** mundo, construção e interface modal. O `InputRouter` (autoload) mantém a pilha de contextos (`InputContexts`) e só deixa passar as ações do contexto ativo (`action_pressed`, `get_vector`, `is_held`). Interfaces recebem a entrada antes, pelo foco; com uma modal aberta, o que sobrar é consumido e nada chega ao mundo. Quem abre um contexto o empilha com o próprio dono e o tira ao fechar. Um teste garante que nenhum contexto tem duas ações no mesmo botão.
- A mira tem dois modos: posição do mouse ou direção do analógico direito. O personagem recebe só a direção da mira, não o dispositivo.
- Preferências do jogador (remapeamento, escala de interface, tamanho de texto, contraste, tremor e clarões) ficam em `user://settings.json`, fora do save, e são aplicadas pelo `Settings` do núcleo.
- A interface usa um `Theme` com tamanhos derivados de uma escala base e navegação por foco em todas as telas.

## 9. Inicialização

Os autoloads são cinco e carregam nesta ordem (definida em `project.godot`):

1. `EventBus`: só sinais; não depende de nada.
2. `Settings`: registra o mapa de ações (`InputActions`), lê as preferências do jogador e aplica remapeamento antes de qualquer tela; acompanha o último dispositivo usado (teclado ou gamepad).
3. `InputRouter`: pilha de contextos de entrada e única porta dos comandos do jogo (ACE-008). Depende só do mapa de ações já registrado.
4. `DataRegistry`: carrega e valida as definições de `data/` nas duas etapas (`DefinitionRegistry`).
5. `GameSession`: tem o `SaveStore` (leitura e gravação de arquivos, que não conhece os módulos, só o contrato de dados salvos) e cria os serviços de domínio de uma partida (nova ou carregada), injeta os contratos e os descarta ao sair para o menu.

Os serviços de domínio **não são autoloads**: eles pertencem à sessão. Isso evita estado preso entre partidas e permite criar uma sessão isolada em cada teste.

## 10. Persistência

Ver [ADR 0005](decisions/0005-persistencia.md) e as regras PER-001 a PER-005.

- Cada participante do save implementa o contrato: uma chave fixa (`"clock"`, `"base"`, `"player"`...), `to_save_data() -> Dictionary` com só tipos JSON (números, textos, booleanos, listas e dicionários), `validate_save_data(data) -> Error`, que confere sem mudar nada, e `load_save_data(data) -> Error`. A versão do formato de cada módulo vai dentro do próprio dicionário (`"version"`).
- Serviços de domínio são registrados pela `GameSession`; participantes de cena (jogador, criatura) se registram ao entrar na árvore e saem ao sair. Uma partida nova troca só os serviços de domínio.
- O `SaveStore` monta um documento `{format_version, game_version, saved_at, modules: {...}}`, grava em `user://saves/<slot>/save.json` de forma atômica e mantém três backups.
- Carregar: lê o arquivo → valida a estrutura → aplica migrações em ordem → cada participante valida a sua parte → só então todos aplicam. Qualquer falha cancela aquele arquivo inteiro, e a `GameSession` tenta os backups do mais recente ao mais antigo; se usar um, avisa (`EventBus.game_loaded` com `from_backup`). Um save de versão mais nova que o jogo nunca é trocado por um backup.
- **Formato 3 (F3):** módulos novos `creatures` (criaturas vinculadas, equipe e comandos), `fauna` (selvagens: Vida das feridas e volta das ausentes) e `quests` (missões ativas, concluídas e itens de missão); `base` ganha o estado de obra das estruturas não prontas e o ponto de descanso; sai `companion` (a criatura da cena virou criatura vinculada). Migração 2 → 3 determinística.
- **Formato 2 (F2):** módulos `clock` (com `processed_seconds`), `base`, `player` (com `region_id`), `companion`, `character`, `inventory`, `equipment`, `world_items` e `region`. `GameSession.save_game` entrega todo o tempo pendente antes de salvar (R9). Na F2, as construções com armazenamento ganharam o campo opcional `storage` dentro de `base`, sem mudar o número do formato: saves anteriores não têm baús e continuam carregando.
- **Retirar construções:** passa por `GameSession.remove_building`, que joga no chão o conteúdo de um baú antes de tirá-lo (INV-009) e desfaz tudo se o chão recusar.
- Migrações ficam em `src/core/save/migrations/save_migrations.gd`, uma função por versão, determinísticas e sem cena; cada versão de formato tem um save de exemplo em `tests/fixtures/saves/format_vN/`. A migração 1 → 2 preserva o que existia e dá aos módulos novos o começo de uma partida nova (`NewGameState`, o mesmo da partida nova), com IDs derivados do conteúdo.
- Nunca se salva referência a nó, `NodePath`, `Resource` ou `Object`.

## 11. Segurança e integridade

| Risco | Tratamento |
|---|---|
| Save ou preferências modificados executando código | Saves e preferências em JSON; nenhum `Resource`, `ConfigFile` ou objeto desserializado (PER-004). Na F1 foi confirmado que um `ConfigFile` forjado executa script ao ser lido; por isso as preferências saíram dele |
| Ferramentas de desenvolvimento em builds públicas | Ações `debug_*`, captura e medição só existem em builds de depuração (`InputActions.debug_tools_enabled()`) |
| Save corrompido por queda de energia | Escrita atômica e backups (PER-003) |
| Estados inválidos | Operações atômicas com motivo de falha (GER-005); validação no carregamento |
| Dados de definição inconsistentes | Validação do `DataRegistry` no início e em teste |
| Conteúdo privado publicado | `privado/` no `.gitignore` e com `.gdignore` (o Godot não importa nem exporta a pasta). Quando o `export_presets.cfg` for criado, o filtro de exclusão deve conter `privado/*, docs/*, tools/*, tests/*` |
| Acesso ao repositório | O repositório é privado ([ADR 0015](decisions/0015-repositorio-privado.md)); o conteúdo narrativo fica em `data/`, junto do resto |
| Credenciais no repositório | `.gitignore` cobre `.env` e chaves; Godot 4 guarda credenciais de exportação em `.godot/`, que também é ignorado |
| Dependências externas | Só com justificativa registrada em ADR; addons ficam em `addons/` com a versão anotada no README |

## 12. Desempenho

Os riscos da especificação (muitas criaturas, bases grandes, iluminação) são tratados por desenho, e medidos a partir da fase em que aparecem:
- Ticks fixos em vez de lógica por quadro.
- Rotas recalculadas só quando algo muda (TRB-004); `AStarGrid2D` para tarefas em grade e `NavigationAgent2D` para movimento livre.
- Simulação resumida fora da região ativa.
- Medição do protótipo (ADR 0011): com 31 criaturas e 24 luzes com sombra, 0,49 ms por quadro em Forward+ e 1,52 ms em Compatibility numa RTX 3060 Ti. Repetir a medição a cada estágio com `tools/benchmark_renderers.ps1`.
- Cenários de teste de carga (por exemplo, 30 criaturas e 15 estruturas) descritos em [TESTES.md](TESTES.md).

## 13. Estrutura de diretórios

Legenda: ✅ existe hoje · ⏳ criado na fase indicada. Diretórios vazios não são criados antes da hora.

```
herologia/
├── AGENTS.md  CLAUDE.md  README.md            ✅
├── project.godot  .gutconfig.json             ✅ (cena principal: protótipo técnico)
├── .gitignore  .gitattributes  .editorconfig  ✅
├── docs/                  ✅ Documentação técnica e ADRs (ignorada pelo Godot)
├── addons/gut/            ✅ GUT 9.7.1
├── assets/prototype/      ✅ Arte PROVISÓRIA gerada por tools/art (só o poste de luz da F1)
├── assets/generated/      ✅ Arte procedural gerada por tools/art (ADR 0014): blocos do terreno, vegetação, construções, recursos, monte no chão, ícones de itens, personagem e três espécies de criatura
├── data/                  ✅ Definições .tres
│   ├── buildings/         ✅ caixote, cabana, mureta, baú, fogueira, cama, bancada, cerca (com custo e tempo de obra)
│   ├── affinities/        ✅ afinidades de combate (CMB-007)
│   ├── attacks/           ✅ golpes do jogador e das criaturas
│   ├── creatures/         ✅ species/ (espécies) e traits/ (famílias, origens, capacidades)
│   ├── recipes/           ✅ receitas da bancada
│   ├── quests/            ✅ missões de tutorial
│   ├── config/            ✅ relógio, velocidades, personagem, inventário, partida nova, combate, criaturas, obras
│   ├── items/             ✅ materiais, ferramenta, armas, equipamentos, consumíveis, dispositivo de vínculo, item de missão
│   ├── resources/         ✅ rochas, galhos, arbustos de frutinhas e hortelã (recursos coletáveis)
│   └── regions/           ✅ região do protótipo
├── locale/                ✅ strings.csv (pt_BR e en)
├── src/
│   ├── core/              ✅ EventBus, Settings, InputRouter, DataRegistry, GameSession, relógio, save e migrações, entrada, preferências
│   ├── shared/            ✅ IsoMath, InstanceId
│   ├── world/             ✅ terrain/, navigation/, props/, region/ (regiões em dados), gathering/ (coleta e interação), items/ (itens no chão), fauna/ (selvagens)
│   ├── base/              ✅ BuildGrid, BaseState, BuildingDefinition/Instance, BuildingView, BuildController
│   ├── character/         ✅ ElevationBody, PlayerCharacter, PlayerCombat, MovementSettings, stats/ (atributos e fórmulas)
│   ├── creatures/         ✅ espécies, instâncias, equipe, vínculo; CompanionCreature, WildCreature, view/ (CreatureDirector)
│   ├── presentation/      ✅ oclusão, dia e noite, luz radial, folhas de sprite, 8 direções, arte gerada (GeneratedArt), terrain/ (shader do chão)
│   ├── ui/                ✅ HUD do protótipo, painel de tempo, inventory/, crafting/ (bancada), world/ (barra de Vida)
│   ├── prototype/         ✅ cena do protótipo técnico, captura e medição
│   ├── inventory/         ✅ itens, inventário, equipamento
│   ├── components/        ✅ ResourcePools, ModifierSet, StatModifier, StatIds (CMB-003)
│   ├── combat/            ✅ afinidades, golpes, dano, acerto, CombatService
│   ├── crafting/          ✅ receitas e fabricação
│   ├── quests/            ✅ missões, objetivos, QuestLog
│   ├── progression/       ⏳ F8
│   ├── knowledge/         ⏳ F8
│   └── threats/           ⏳ F9
├── source_art/            ⏳ quando houver  arquivos-fonte de arte, com .gdignore
├── tests/
│   ├── unit/              ✅ core, base, character, combat, creatures, inventory, quests, shared, world
│   ├── integration/       ✅ data, gameplay, input, persistence, scene, world
│   ├── helpers/           ✅ ConstructionHelper (obra pronta pelo caminho normal)
│   ├── manual/            ✅ checklist visual 2.5D e roteiros das sessões manuais
│   ├── fixtures/          ✅ saves de exemplo por versão de formato (PER-002) e dados inválidos de propósito (GER-007)
│   └── results/           Resultados locais de medição e captura (ignorados)
├── tools/                 ✅ testes, documentação, arte provisória, medição (ignorados pelo Godot)
└── privado/               Fora do Git e ignorado pelo Godot
```

Por que assim:
- **Módulo por pasta**, com cenas e scripts juntos, é a organização recomendada pelo Godot e deixa cada sistema fácil de achar.
- **`data/` separado de `src/`**: os scripts de definição (`ItemDefinition`) ficam no módulo; os arquivos `.tres` com o conteúdo ficam em `data/`, onde o design mexe sem tocar em código.
- **`assets/` só com arquivos exportados** que o jogo usa; os arquivos de trabalho ficam em `source_art/`, fora da importação do Godot.
- Shaders e efeitos ficam em `src/presentation/`, porque são código que precisa de revisão como qualquer outro.
