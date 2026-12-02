# Arquitetura

Referência da organização técnica do jogo. As regras de negócio estão em [REGRAS.md](REGRAS.md); as convenções de código, em [PADROES.md](PADROES.md); as decisões que justificam esta arquitetura, em [decisions/](decisions/README.md).

**Estado (01/12/2026):** a F1 (protótipo técnico) implementou o núcleo, a entrada, a grade de construção, o terreno com elevação, a navegação e a cena de protótipo. Os demais módulos são criados na fase indicada em [ROADMAP.md](ROADMAP.md); a árvore de diretórios no fim deste documento marca o que já existe.

## 1. Visão geral

Herologia é um RPG para PC, single-player, com **lógica 2D** e **apresentação 2.5D isométrica** em pixel art. Os pilares (combate em tempo real, exploração, sobrevivência, coleta, construção e administração de bases, criaturas, progressão e uma narrativa com várias tradições mitológicas) têm peso equivalente; a base não é um sistema secundário, e a arquitetura trata os módulos dela com o mesmo cuidado dos demais. A arquitetura segue quatro ideias:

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
| **core** | Eventos globais, relógio, registro de definições, sessão, save, preferências e entrada | shared | Definições de `data/`, saves, preferências | `EventBus`, `Settings`, `DataRegistry`, `GameSession` (autoloads); `WorldClock`, `SaveStore`, `DefinitionRegistry`, `InputActions`, `PlayerSettings` | GER-003, TMP-001, TMP-002, PER-*, ACE-001, ACE-002 | Registro recusa ID duplicado; relógio pausa; save ida e volta; toda ação com atalho de teclado e de gamepad | F1 |
| **shared** | Funções puras e tipos utilitários | nada | — | `IsoMath`, geração de IDs | VIS-001, GER-003 | Conversões de coordenadas | F0 |
| **character** | Movimento, atributos, recursos do jogador | core, components | Ações de entrada, equipamento, modificadores | Atributos derivados, posição lógica, sinais de estado | MOV-*, PRG-002 | Conversão de entrada; atributos derivados | F1–F2 |
| **components** | Vida, Vigor, Energia, efeitos, habilidades compartilhadas | core | Dano, curas, efeitos | Sinais de mudança e derrota | CMB-002 a CMB-005 | Limites, regeneração, acúmulo | F2–F4 |
| **combat** | Ações de combate, cálculo de dano e tabela de afinidades | components, core | Atacante, alvo, habilidade, definições de afinidade | Resultado do dano, eventos de abate | CMB-001, CMB-006, CMB-007 | Cada etapa do cálculo; tabela só com afinidades existentes | F3 (básico), F4 |
| **inventory** | Inventário, equipamento, armazenamento, durabilidade | core | Itens de coleta, produção, loot | Contrato `MaterialProvider`, sinais de mudança | INV-* | Empilhamento, transbordo, transferência | F2 |
| **world** | Regiões, transições, recursos, regeneração, exploração, eventos, influência das regiões | core, inventory (via contrato) | Ações de coleta, tempo | Estado das regiões, mapa revelado, influência | COL-*, MUN-001 a MUN-003 | Regeneração por tempo; sequência de coleta; região carregável de forma independente | F1 (cena de teste), F2–F9 |
| **creatures** | Espécies, instâncias, vínculo (captura), equipe, afinidade, capacidades | core, components | Ações de captura, tempo, comida | Instâncias de criatura, aptidões por capacidade | CRI-* | Chance de captura, instância independente, classificação válida | F1 (navegação), F3, F5 |
| **base** | Grade de construção, posicionamento, obras, produção, trabalhadores, armazenamento da base, funcionamento à distância | core, inventory e creatures (via contratos) | Pedidos de construção, materiais, trabalhadores, tempo | Estruturas, filas de produção e tarefas, relatório de retorno | CON-*, PRD-*, TRB-*, TMP-003 | Validação por motivo; equivalência entre simulação detalhada e à distância | F1 (grade), F3, F6–F7 |
| **progression** | Talentos, especializações, pesquisa | core | Experiência, pontos | Modificadores para outros módulos | PRG-* | Requisitos de talento | F8 |
| **survival** | Fome, cansaço e, depois, clima | core, components | Tempo, consumo, configuração de dificuldade | Penalidades como modificadores | SOB-* | Penalidade gradual, configuração desligada | F2 |
| **quests** | Objetivos e progresso de missões | core (só eventos) | Eventos do jogo | Progresso, recompensas | MUN-004 | Avanço por evento | F3 |
| **threats** | Ameaças à base e eventos regionais | core, world, base (via contratos) | Tempo, influência, configuração | Avisos e eventos de ameaça | MUN-005 a MUN-007 | Aviso prévio; nenhuma perda irreversível | F9 |
| **knowledge** | Diário de conhecimento | core (só eventos) | Descobertas | Entradas e desbloqueios | — | Persistência e desbloqueio | F8 |
| **presentation** | Ordenação, luz, sombra, oclusão, shaders, VFX | adaptadores (leitura) | Estado e sinais | Imagem | VIS-* | Checklist visual manual | F1 |
| **ui** | Telas e HUD, navegáveis por foco | domínio (leitura e pedidos) | Sinais | Pedidos do jogador | GER-006, ACE-003 a ACE-006 | Fluxos navegáveis sem mouse | F1 em diante |

Notas:
- "Fase" é quando o módulo nasce; ele cresce nas fases seguintes.
- Os módulos `quests` (P-16), `threats` (P-25) e `knowledge` (P-29) não estavam na tabela original do design; as três propostas foram aprovadas.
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
    survival --> core
    quests --> core
    base --> core
    combat --> components
    creatures --> components
    character --> components
    base -. MaterialProvider .-> inventory
    world -. ItemSink .-> inventory
    base -. WorkerProvider .-> creatures
    character -. modificadores .-> progression
    character -. modificadores .-> survival
    threats -. contratos .-> base
    threats --> world
```

Leia "A → B" como "A depende de B", a mesma convenção do diagrama da seção 1. As linhas tracejadas são contratos: o módulo de origem conhece só o contrato, nunca a classe concreta do destino.

Regras para manter o grafo saudável:
- **Sem ciclos.** Se dois módulos precisam conversar nos dois sentidos, um deles usa sinal ou evento para a volta.
- **Contratos pequenos.** `MaterialProvider` tem algo como `has_materials(cost)`, `reserve(cost)`, `consume(reservation)` e `release(reservation)`; não expõe pilhas nem espaços.
- **Modificadores em vez de dependência direta.** Progressão e sobrevivência produzem modificadores (por exemplo, +10% de velocidade de coleta). Quem calcula o valor final aplica a lista de modificadores sem saber de onde vieram.
- **Configuração de dificuldade:** fica num objeto da `GameSession`, salvo com a partida. Os módulos leem só o valor que lhes interessa (ex.: a sobrevivência lê a intensidade de fome) e nunca conhecem as predefinições (DIF-001).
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
- **Regiões como unidades independentes:** cada região tem a sua definição (cena, recursos, espécies, influência) e pode ser carregada sozinha, para o jogo crescer por arcos sem reestruturação.
- **Conteúdo narrativo em dados:** missões e diálogos são definições, não código. A ferramenta de diálogo (própria ou addon) é uma decisão Pendente, a registrar em ADR antes do conteúdo do Ato I. O conteúdo narrativo fica fora do repositório público (ADR 0013).
- **Validação de dados:** ao iniciar (e num teste automatizado), o `DataRegistry` confere IDs únicos e no formato certo, referências existentes (receitas apontam para itens que existem) e valores dentro dos limites.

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
- A lógica de base, necessidades e produção roda em **ticks fixos** (TMP-002), disparados pelo relógio, e não em `_process`.
- **Base e regiões à distância (TMP-003):** a direção definiu que a base continua funcionando de forma coerente com o jogador longe. A técnica, aprovada com os requisitos R1 a R12 do design (continuidade, equivalência, ordem dos eventos, necessidades, rotinas, filas, estoques, ameaças, atualização do tempo, custo, relatório de retorno, trabalho fora da base), é a simulação por segmentos da [ADR 0006](decisions/0006-tempo-e-simulacao.md), implementada na F7.
- **Para não fechar portas antes da decisão:** desde a F2, todo sistema que evolui com o tempo é escrito como "avançar um intervalo", com o tick sendo só um intervalo pequeno. Isso serve a qualquer técnica que venha a ser escolhida.

## 8.1. Entrada e acessibilidade

Ver [ADR 0009](decisions/0009-entrada-e-acessibilidade.md) e as regras ACE-001 a ACE-006.
- Toda entrada passa por ações do `InputMap`, com atalhos de teclado e mouse e de gamepad desde a F1. Nenhum script lê teclas ou botões diretamente.
- A mira tem dois modos: posição do mouse ou direção do analógico direito. O personagem recebe só a direção da mira, não o dispositivo.
- Preferências do jogador (remapeamento, escala de interface, tamanho de texto, contraste, tremor e clarões) ficam em `user://settings.json`, fora do save, e são aplicadas pelo `Settings` do núcleo.
- A interface usa um `Theme` com tamanhos derivados de uma escala base e navegação por foco em todas as telas.

## 9. Inicialização

Os autoloads são quatro e carregam nesta ordem (definida em `project.godot`):

1. `EventBus`: só sinais; não depende de nada.
2. `Settings`: registra o mapa de ações (`InputActions`), lê as preferências do jogador e aplica remapeamento antes de qualquer tela; acompanha o último dispositivo usado (teclado ou gamepad).
3. `DataRegistry`: carrega e valida as definições de `data/` (`DefinitionRegistry`).
4. `GameSession`: tem o `SaveStore` (leitura e gravação de arquivos, que não conhece os módulos, só o contrato de dados salvos) e cria os serviços de domínio de uma partida (nova ou carregada), injeta os contratos e os descarta ao sair para o menu.

Os serviços de domínio **não são autoloads**: eles pertencem à sessão. Isso evita estado preso entre partidas e permite criar uma sessão isolada em cada teste.

## 10. Persistência

Ver [ADR 0005](decisions/0005-persistencia.md) e as regras PER-001 a PER-005.

- Cada participante do save implementa o contrato: uma chave fixa (`"clock"`, `"base"`, `"player"`...), `to_save_data() -> Dictionary` com só tipos JSON (números, textos, booleanos, listas e dicionários), `validate_save_data(data) -> Error`, que confere sem mudar nada, e `load_save_data(data) -> Error`. A versão do formato de cada módulo vai dentro do próprio dicionário (`"version"`).
- Serviços de domínio são registrados pela `GameSession`; participantes de cena (jogador, criatura) se registram ao entrar na árvore e saem ao sair. Uma partida nova troca só os serviços de domínio.
- O `SaveStore` monta um documento `{format_version, game_version, saved_at, modules: {...}}`, grava em `user://saves/<slot>/save.json` de forma atômica e mantém três backups.
- Carregar: lê o arquivo → valida a estrutura → aplica migrações em ordem → cada participante valida a sua parte → só então todos aplicam. Qualquer falha cancela aquele arquivo inteiro, e a `GameSession` tenta os backups do mais recente ao mais antigo; se usar um, avisa (`EventBus.game_loaded` com `from_backup`). Um save de versão mais nova que o jogo nunca é trocado por um backup.
- Migrações ficam em `src/core/save/migrations/`, uma por versão, e cada uma tem um save de exemplo em `tests/fixtures/saves/`.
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
| História revelada no repositório público | O repositório é público. Conteúdo narrativo fica num repositório privado montado em `content_private/`, ignorado pelo Git ([ADR 0013](decisions/0013-conteudo-narrativo-e-repositorio-publico.md)) |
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
├── assets/prototype/      ✅ Arte PROVISÓRIA gerada por tools/art (personagem e criatura, ainda não substituídos)
├── assets/generated/      ✅ Arte procedural gerada por tools/art (ADR 0014): blocos do terreno, vegetação, construções
├── data/                  ✅ Definições .tres
│   ├── buildings/         ✅ caixote, cabana, mureta (protótipo)
│   └── config/            ✅ relógio, velocidades
├── locale/                ✅ strings.csv (pt_BR e en)
├── src/
│   ├── core/              ✅ EventBus, Settings, DataRegistry, GameSession, relógio, save, entrada, preferências
│   ├── shared/            ✅ IsoMath, InstanceId
│   ├── world/             ✅ TerrainMap, TerrainTileSet, NavigationBuilder, PropFactory
│   ├── base/              ✅ BuildGrid, BaseState, BuildingDefinition/Instance, BuildingView, BuildController
│   ├── character/         ✅ ElevationBody, PlayerCharacter, MovementSettings
│   ├── creatures/         ✅ CompanionCreature (protótipo de navegação)
│   ├── presentation/      ✅ oclusão, dia e noite, luz radial, folhas de sprite, 8 direções, arte gerada (GeneratedArt), terrain/ (shader do chão)
│   ├── ui/                ✅ HUD do protótipo
│   ├── prototype/         ✅ cena do protótipo técnico, captura e medição
│   ├── components/        ⏳ F2  vida, vigor, energia, efeitos, habilidades
│   ├── inventory/         ⏳ F2
│   ├── survival/          ⏳ F2
│   ├── combat/            ⏳ F3 (básico) / F4
│   ├── quests/            ⏳ F3
│   ├── progression/       ⏳ F8
│   ├── knowledge/         ⏳ F8
│   └── threats/           ⏳ F9
├── content_private/       ⏳ F9  repositório privado de conteúdo narrativo, ignorado (ADR 0013)
├── source_art/            ⏳ quando houver  arquivos-fonte de arte, com .gdignore
├── tests/
│   ├── unit/              ✅ core, base, shared, world
│   ├── integration/       ✅ data, persistence, world
│   ├── manual/            ✅ checklist visual 2.5D
│   ├── fixtures/          ✅ saves de exemplo por versão de formato (PER-002)
│   └── results/           Resultados locais de medição e captura (ignorados)
├── tools/                 ✅ testes, documentação, arte provisória, medição (ignorados pelo Godot)
└── privado/               Fora do Git e ignorado pelo Godot
```

Por que assim:
- **Módulo por pasta**, com cenas e scripts juntos, é a organização recomendada pelo Godot e deixa cada sistema fácil de achar.
- **`data/` separado de `src/`**: os scripts de definição (`ItemDefinition`) ficam no módulo; os arquivos `.tres` com o conteúdo ficam em `data/`, onde o design mexe sem tocar em código.
- **`assets/` só com arquivos exportados** que o jogo usa; os arquivos de trabalho ficam em `source_art/`, fora da importação do Godot.
- Shaders e efeitos ficam em `src/presentation/`, porque são código que precisa de revisão como qualquer outro.
