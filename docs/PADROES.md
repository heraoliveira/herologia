# Padrões de desenvolvimento

Convenções para Godot 4.7.x e GDScript. A base é o [guia de estilo oficial do GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html); este documento registra só o que é específico do projeto ou o que o guia deixa em aberto.

## 1. Idioma

| O quê | Idioma | Exemplo |
|---|---|---|
| Código: classes, funções, variáveis, sinais, arquivos, pastas | Inglês | `BuildValidator`, `can_place()`, `item_added` |
| Identificadores de definição | Inglês, `categoria.nome` | `item.oak_wood`, `creature.grey_wolf` |
| Comentários e documentação interna (`##`) | Português | `## Devolve o motivo da recusa, ou OK.` |
| Documentação em `docs/` | Português | — |
| Textos para o jogador | Chave de tradução, com o texto em português na tabela (GER-006) | `tr("ui.inventory.full")` |

Motivo: as APIs do Godot são em inglês, e misturar idiomas no código dificulta a leitura. Ver [ADR 0008](decisions/0008-idioma-e-traducao.md).

## 2. Nomes

| Elemento | Padrão | Exemplo |
|---|---|---|
| Arquivo e pasta | `snake_case` | `build_validator.gd`, `src/base/` |
| Cena | `snake_case.tscn`, mesmo nome do script raiz | `player.tscn` + `player.gd` |
| `class_name` | `PascalCase`, único no projeto | `class_name BuildValidator` |
| Definições (`Resource`) | Sufixo `Definition` | `ItemDefinition`, `BuildingDefinition` |
| Instâncias | Sufixo `Instance` quando houver ambiguidade | `CreatureInstance`, `BuildingInstance` |
| Contratos | Nome do papel, sem prefixo `I` | `MaterialProvider` |
| Função e variável | `snake_case` | `apply_damage()` |
| Privado | Prefixo `_` | `_occupied_cells` |
| Constante e enum | `UPPER_SNAKE_CASE` / `PascalCase` para o enum | `const MAX_STACK := 99`, `enum PlacementError { NONE, OCCUPIED }` |
| Sinal | Verbo no passado | `item_added`, `construction_completed` |
| Booleano | `is_`, `has_`, `can_` | `is_built`, `can_place()` |
| Arquivo `.tres` | Nome do ID sem a categoria | `data/items/oak_wood.tres` para `item.oak_wood` |

## 3. Tipagem

- **Tipagem estática obrigatória** em variáveis, parâmetros, retornos e laços. O `project.godot` liga os avisos `untyped_declaration` e de acessos inseguros.
- Use `:=` quando o tipo é óbvio pela expressão; declare o tipo quando não for (`var cells: Array[Vector2i] = []`).
- Coleções tipadas: `Array[ItemStack]`, `Dictionary[StringName, int]` (dicionários tipados existem desde o Godot 4.4).
- `Variant` só na fronteira com dados não tipados (JSON do save, sinais genéricos), convertido logo em seguida.
- Identificadores de definição em `StringName`; identificadores de instância em `String`.

## 4. Organização de um script

Ordem dentro do arquivo, conforme o guia oficial: `@tool` → `class_name` → `extends` → `##` doc da classe → sinais → enums → constantes → `@export` → variáveis públicas → privadas → `@onready` → `_init`/`_ready` e demais métodos virtuais → métodos públicos → privados.

Cada script tem uma responsabilidade. Se a descrição de uma classe precisa de "e" duas vezes, divida.

## 5. Domínio, nós e cenas

- **Regras e estado** em classes `RefCounted` (ou `Resource` para definições). Elas não usam `get_node`, `Input`, câmera nem sprites (GER-001).
- **Nós** adaptam: leem entrada, cuidam de física e navegação, mostram o estado e repassam pedidos ao domínio.
- **Composição antes de herança:** componentes como nós filhos (`HealthComponent`) ou objetos de domínio compostos. Herança só para especialização real e rasa.
- **Referências a nós:** `%NomeUnico` (nós de nome único da cena) ou `@export var x: Node2D`. Evite caminhos longos (`$A/B/C/D`) e `get_parent()` em cadeia.
- **Configuração** por `@export` ou definição em `data/`. Números de balanceamento nunca ficam soltos no código.

## 6. Comunicação

Resumo da [ADR 0003](decisions/0003-comunicacao-entre-modulos.md):
- Para baixo: chamada direta. Para cima: sinal.
- Entre módulos: contrato injetado pela `GameSession`, para pedidos; sinal do serviço ou `EventBus`, para notificações.
- Conecte sinais em código com `signal.connect(callable)`; quem conecta é responsável por desconectar se viver menos que o emissor.
- Não use `call_deferred` para esconder problema de ordem de inicialização; corrija a ordem.

## 7. Tratamento de erros

GDScript não tem exceções. O projeto usa três níveis:

| Situação | Como tratar | Exemplo |
|---|---|---|
| Falha esperada de regra (o jogador tentou algo inválido) | Devolver um resultado com o motivo; nada é alterado (GER-005) | `can_place()` devolve `PlacementError.OCCUPIED` |
| Erro de dados ou de arquivo (save corrompido, definição inválida) | Devolver `Error` ou resultado, registrar com `push_error()` e recusar a operação inteira | `load_save_data()` devolve `ERR_INVALID_DATA` |
| Erro de programação (contrato violado, estado impossível) | `assert()` com mensagem; aparece no editor e nos testes | `assert(quantity > 0, "quantity must be positive")` |

- Nunca ignore um `Error` devolvido pela engine (`FileAccess`, `DirAccess`, `JSON.parse`).
- `assert()` não roda em builds de exportação: não ponha lógica necessária dentro dele.

## 8. Estado, memória e ciclo de vida

- Nó removido da cena é liberado com `queue_free()`. Objetos `RefCounted` são liberados quando ninguém os referencia: evite ciclos de referência (use `WeakRef` ou IDs).
- Estado de partida vive na `GameSession`, nunca em autoloads (ver ARQUITETURA, seção 9).
- Entidades referenciam umas às outras por ID quando o dado precisa sobreviver ao save (PER-001).
- Nós dinâmicos (projéteis, partículas) muito frequentes podem usar *pooling*, mas só depois de uma medição mostrar a necessidade.

## 9. Desempenho

- Lógica de jogo em ticks do `WorldClock` (TMP-002); `_process` só para apresentação e `_physics_process` só para física.
- Desligue o processamento de nós parados (`set_process(false)`).
- Não crie arrays e dicionários novos a cada quadro em caminhos quentes.
- Rotas recalculadas só quando algo muda (TRB-004).
- Otimização sempre começa por uma medição com o profiler; registre o antes e o depois na entrega.

## 9.1. Entrada

- Ações do `InputMap` em inglês e `snake_case`, agrupadas por prefixo: `move_left`, `attack_primary`, `build_rotate`, `inventory_toggle`.
- Toda ação nova recebe atalho de teclado ou mouse **e** de gamepad (ACE-001); o teste de entrada falha se faltar um.
- Toda ação nova entra num contexto em `InputActions` (mundo, construção ou interface modal, ACE-008); o teste de conflitos falha se ela dividir um botão com outra ação do mesmo contexto.
- Comandos do jogo chegam pelo `InputRouter` (`action_pressed`, `get_vector`, `is_held`), nunca por `Input` direto: assim só o contexto ativo responde. Interfaces usam o foco do Godot e as ações `ui_*`.
- Quem abre uma tela ou modo empilha o próprio contexto (`InputRouter.contexts.push(contexto, self)`) e o tira ao fechar (`pop(self)`).
- Textos de interface que mostram atalhos usam o atalho do dispositivo ativo, nunca um nome de tecla fixo.

## 10. Depuração

- `print()` não fica no código entregue. Para diagnóstico permanente, use um sinal ou uma opção de depuração desligada por padrão.
- Visualizações de depuração (grade de ocupação, rotas, áreas de colisão) ficam atrás de uma tecla ou opção de desenvolvimento e são removidas das exportações.

## 11. Dados e recursos

- Definições em `data/<tipo>/`, um arquivo por definição, com o script de definição no módulo (`src/inventory/item_definition.gd`).
- Toda definição tem `id: StringName` preenchido e validado (GER-003).
- Assets exportados em `assets/`; arquivos-fonte de arte em `source_art/`, que tem `.gdignore`.
- Texturas de pixel art: filtro *nearest* (padrão do projeto) e sem *mipmaps*.

## 12. Dependências

- Prefira os recursos nativos do Godot.
- Um addon ou ferramenta nova só entra com ADR (motivo, alternativa nativa avaliada, licença e versão).
- Addons ficam em `addons/` e são versionados no repositório, com a versão anotada no README, para o projeto abrir igual em qualquer máquina.

## 13. Documentação do código

- Toda classe pública tem um `##` dizendo o que ela é e qual regra ou documento a governa.
- Funções públicas não triviais têm `##` com o que devolvem e quando falham.
- Comentário explica o porquê, não repete o que o código diz.

## 14. Git

- Commits pequenos, com mensagem no formato `tipo(escopo): descrição` em português (ex.: `feat(inventory): empilhamento por categoria`). Tipos: `feat`, `fix`, `test`, `docs`, `refactor`, `chore`, `perf`.
- Uma mudança de regra leva código, testes, REGRAS.md e, se for o caso, o documento de design no mesmo conjunto de commits.
- Nada de `privado/`, credenciais ou arquivos gerados (`.godot/`) no Git.
- Commits, push e PR são autorizados quando coerentes: sempre num branch, com PR para a `main`.
