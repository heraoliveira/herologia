# Estratégia de testes

Os testes fazem parte da arquitetura: cada módulo nasce com os testes das regras que implementa. Este documento diz o que testar, como organizar e quando uma funcionalidade está validada.

## 1. Estado atual

| Item | Situação em 16/12/2026 (F3) |
|---|---|
| Framework | GUT 9.7.1 em `addons/gut/`, Godot 4.7.2 |
| Suíte automatizada | 30 arquivos, **219 testes, todos passando** (executados em modo headless no Godot 4.7.2 para Linux, a mesma versão do Windows). A F1 terminou com 84, a preparação da F2 com 154 e a F2 com 170; a revisão de 16/12/2026 acrescentou as regressões (184) a F3 chegou a 216 e a revisão de 25/12/2026, a 219 |
| Cobertura por regra | GER-002, GER-003, GER-005 a GER-007, VIS-001, VIS-003, MOV-001, CMB-002, CMB-008, COL-001 a COL-007, INV-001 a INV-009, PER-006, PRG-007 a PRG-011, CON-001 a CON-010, CMB-001, CMB-003, CMB-004, CMB-006, CMB-007, CMB-009, CMB-010, CRI-001 a CRI-005, CRI-011, CRI-012, MUN-004, MUN-009, MUN-010, PRD-004, PER-001 a PER-005, TMP-001, TMP-002, TMP-005, TRB-004 (navegação), ACE-001, ACE-002, ACE-008 |
| Integração | IsoMath × TileMapLayer; malha de navegação com rota pela rampa; save e load da sessão inteira; migrações 1 → 2 → 3 com os saves de exemplo de cada formato; região do protótipo em dados contra a da F1 (somas de verificação); coleta com inventário, chão e relógio; contextos de entrada e interface do inventário (uso, baú, ficha e investimento de pontos) com entrada simulada de gamepad; retirada de baú com itens que joga o conteúdo no chão; o loop pela sessão (missões avançando por coleta e obra, vínculo, derrota de selvagem e do jogador); a cena do protótipo sem tela (criatura hostil persegue e acerta o jogador; ataque do jogador derrota uma criatura); validação de todo o conteúdo de `data/` e de dados inválidos de propósito |
| Ferramenta de captura | 23 cenários (a F2 acrescentou arbustos, baú, inventário com baú e ficha; a F3, obra planejada e estruturas novas à noite, bancada e combate) com capturas e conferência de save, load, construção, navegação e baú. Os 13 da F1 foram rodados no Linux (renderização por software) e no Windows (RTX 3060 Ti, Forward+ e Compatibility), com o mesmo resultado; os da F2 e da F3, no Linux |
| Medição de renderizadores | Feita na máquina de desenvolvimento (ADR 0011). Hardware mais fraco: adiado para o estágio E, por decisão da direção |
| Manual | `tests/manual/visual_2_5d.md`: aprovado pela direção em 02/12/2026 para o estado atual. O teste físico com gamepad não foi realizado, por decisão da direção: não conta como aprovado nem como falha e não bloqueia a F2. `tests/manual/f2_gameplay.md` e `f3_gameplay.md`: roteiros das sessões manuais da F2 e da F3, a serem feitas pela direção |

## 2. Ferramentas

| Ferramenta | Uso | Situação |
|---|---|---|
| **GUT 9.7.1** | Testes unitários e de integração em GDScript | Instalado em `addons/gut/` e versionado com o projeto |
| Godot 4.7.x em modo `--headless` | Rodar os testes pela linha de comando | Definido |
| `tools/check_docs.py` (Python 3) | Conferir a documentação | Criado |
| Ferramenta de captura (`-- --capture=PASTA`) | Capturas dos cenários do protótipo e conferência de integração | Criada na F1 |
| Medição (`-- --benchmark=ARQUIVO`, `tools/benchmark_renderers.ps1`) | Tempo de quadro com luzes e criaturas, nos dois renderizadores | Criada na F1 |
| `tools/art/gen_prototype_art.py` (Python 3 com Pillow) | Regerar a arte provisória que resta (o poste de luz) | Criado na F1 |
| `tools/art/gen_characters.py`, `gen_props.py`, `gen_buildings.py`, `gen_terrain.py`, `gen_vegetation.py` (Python 3 com Pillow e numpy) | Regerar a arte procedural (personagem, criatura, recursos, ícones, construções, terreno) | F1 e F2 (ADR 0014) |
| `tools/art/gen_terrain.py`, `gen_vegetation.py`, `gen_buildings.py` (Python 3 com Pillow e numpy) | Regerar a arte procedural de `assets/generated/` (ADR 0014) | Criados na F1 |
| Saves de exemplo (`tests/fixtures/saves/format_vN/`) | Um save por versão de formato, que precisa continuar carregando (PER-002) | Versão 1 (F1) e versão 2 (F2) |
| Dados inválidos (`tests/fixtures/data_invalid/`) | Definições com erro de propósito, para a validação em duas etapas (GER-007) | Criados na preparação da F2 |
| Profiler e monitores do Godot | Testes de desempenho | Uso a partir da Fase 1 |

Nenhuma outra dependência de teste deve entrar sem ADR. Se surgir necessidade (por exemplo, testes de propriedade ou de captura de tela), registre a recomendação antes de instalar.

## 3. Tipos de teste

| Tipo | O que verifica | Onde | Quando é obrigatório |
|---|---|---|---|
| Unitário | Uma classe de domínio ou função pura, sem árvore de cena | `tests/unit/<modulo>/` | Para toda regra de REGRAS.md implementada |
| Integração | Dois ou mais módulos juntos, por meio dos contratos reais | `tests/integration/` | Para todo contrato entre módulos (ex.: obra + `MaterialProvider` + inventário) |
| Persistência | Salvar e carregar devolve o mesmo estado; saves antigos continuam carregando | `tests/integration/persistence/` + `tests/fixtures/saves/` | Para todo módulo com estado (PER-005) e toda nova versão de formato |
| Validação de dados | Todas as definições de `data/` são válidas (IDs, referências, limites) | `tests/integration/data/` | A partir da primeira definição em `data/` |
| Regressão | Um bug corrigido não volta | Junto do módulo afetado | Para todo bug corrigido |
| Comportamento de cena | Um nó real com o domínio real, numa cena mínima (ex.: personagem colide com obstáculo) | `tests/integration/scenes/` | Quando a regra depende de física ou navegação |
| Desempenho | Tempo de tick e de quadro em cenários de carga | `tests/performance/` (execução manual) | Na F1 (orçamento de luzes), na F5 (criaturas), na F7 (base) e no estágio E |
| Manual de gameplay | O que só uma pessoa avalia: leitura visual, sensação de controle, ordenação, iluminação | `tests/manual/*.md` (checklists) | Em toda fase com parte visual ou de sensação |
| Sessão de teste com jogador | Se o loop é compreensível e divertido, com quem não implementou | `tests/manual/playtest_*.md` | Fim da F3, fim do estágio C e a cada arco do estágio D |

## 4. Organização e nomes

- A pasta de testes espelha `src/`: o teste de `src/inventory/inventory.gd` fica em `tests/unit/inventory/test_inventory.gd`.
- Arquivos começam com `test_`. Funções de teste começam com `test_` e dizem o comportamento em inglês, no padrão do código: `test_stack_overflows_into_new_slot`, `test_capture_chance_never_exceeds_cap`.
- Cada teste que verifica uma regra cita o identificador dela num comentário logo acima: `# REGRA: INV-001`.
- Dados de teste pequenos são criados no próprio teste. Saves e definições de exemplo ficam em `tests/fixtures/`.
- Um teste verifica um comportamento. Prefira vários testes curtos a um teste longo com muitos `assert`.

## 5. Regras para testes confiáveis

- **Sem aleatoriedade solta:** tudo que sorteia recebe um `RandomNumberGenerator` com semente fixa no teste.
- **Sem tempo real:** testes avançam o `WorldClock` manualmente; nada espera segundos de verdade.
- **Sem estado global entre testes:** cada teste cria a própria `GameSession` ou os próprios serviços. Autoloads não guardam estado de partida (ver ARQUITETURA, seção 9).
- **Sem órfãos:** testes que criam nós os liberam; use `add_child_autofree` / `autofree` do GUT e `assert_no_new_orphans` em testes de cena.
- **Sem arquivos reais do jogador:** testes de save usam uma pasta temporária em `user://test_saves/`, apagada no `after_each`.
- **Bordas primeiro:** zero, máximo, cheio, vazio, inexistente, duplicado. São elas que encontram os bugs.

## 6. Critérios de cobertura

Cobertura não é medida em porcentagem de linhas. O critério é por regra:
- Toda regra **Definida**, **Proposta** ou **Premissa** que já tenha implementação precisa de pelo menos um teste que a cite, ou de um item num checklist manual, quando não for automatizável.
- Sistemas críticos têm também testes de borda e de integração: **save e load**, **inventário**, **grade de construção**, **cálculo de dano**, **captura** e **produção por intervalo** (PRD-002).
- Antes de fechar uma fase, procure em REGRAS.md as regras da fase e confirme que cada uma tem teste ou checklist.

## 7. Sistemas críticos e testes previstos

| Sistema | Testes que não podem faltar |
|---|---|
| Coordenadas (VIS-001 a VIS-003) | Ida e volta célula ↔ ponto; bordas dos losangos; elevação desloca só o visual; compatibilidade com `TileMapLayer.map_to_local` na cena do protótipo |
| Save (PER-*) | Ida e volta de cada módulo; migração de cada versão antiga; save corrompido recusado inteiro; escrita atômica preserva o arquivo anterior em falha |
| Inventário (INV-*) | Empilhar, transbordar, recusar sem espaço, transferir entre contêineres sem perder nem duplicar |
| Construção (CON-*) | Um teste por motivo de recusa; rotação gira a área ocupada; revalidação quando o terreno muda; cancelar devolve materiais |
| Dano (CMB-001) | Cada etapa da fórmula; dano mínimo 1; multiplicador elemental |
| Captura (CRI-002) | Teto de 95%; menos vida nunca reduz a chance; condição especial obrigatória |
| Produção (PRD-002) | Mesmo resultado por ticks e por intervalo único |
| Relógio e consumidores (TMP-005) | Intervalo pequeno dá os ticks esperados; intervalo grande e acima do orçamento é entregue inteiro; passos pequenos e um intervalo grande dão o mesmo estado; salto entrega todo o período uma vez; pausa não avança; passos param nos instantes de mudança dos consumidores |
| Coleta e itens no chão (COL-*) | Ferramenta exigida; entrega no inventário; excedente no chão sem perda nem duplicação; falha ao largar não consome o recurso; montes por célula com pilhas e estado; recolher parcial; nada some com o tempo; save dos montes |
| Personagem (PRG-007 a PRG-011, CMB-008) | Fórmulas dos derivados; tetos e limites; ordem fixo → percentual; remoção por fonte; investimento; gasto tudo ou nada; corrida e atraso do Vigor; regeneração igual em passos pequenos e num intervalo; efeitos negativos encurtados pela Vitalidade |
| Contextos e interface (ACE-003, ACE-008) | Mesmo botão com papéis diferentes por contexto e nunca dois no mesmo; modal bloqueia o mundo; fechar devolve o contexto anterior; foco previsível pelo direcional; confirmar e cancelar; equipar pela interface |
| Dados | Nenhum ID duplicado ou fora do formato; nenhuma referência quebrada |
| Afinidades e classificação (CMB-007, CRI-004) | Tabela de multiplicadores só com afinidades existentes; Neutro vale 1; espécie sem família ou com mais de 2 afinidades é recusada; trocar a lista de afinidades nos dados não quebra o cálculo |
| Entrada (ACE-001, ACE-002) | Toda ação do jogo tem atalho de teclado ou mouse e de gamepad; remapeamento sobrevive a reiniciar |
| Dificuldade (DIF-001, DIF-002) | Cada configuração afeta só o seu sistema; mudar a configuração no meio da partida vale imediatamente e é salva; nenhum conteúdo checa a dificuldade para liberar acesso |
| Garantias de perda (MUN-007, CRI-007) | Nenhum evento, ameaça ou derrota apaga estrutura, criatura, pesquisa ou progresso de história, em todas as configurações fora do modo Permanente |
| Base à distância (TMP-003, PRD-002) | Um teste por requisito R1 a R12, comparando a simulação detalhada com a simulação à distância nas mesmas condições (depende da decisão técnica) |

## 8. Regressão

1. Ao encontrar um bug, escreva primeiro o teste que o reproduz e confirme que ele falha.
2. Corrija o bug e confirme que o teste passa.
3. Rode a suíte inteira: a correção não pode quebrar outro teste.
4. Se o bug revelou uma regra que não estava escrita, acrescente-a em REGRAS.md.

## 9. Integração entre fases

Ao terminar uma fase, além dos testes da própria fase:
- a suíte inteira das fases anteriores precisa passar;
- um save da fase anterior (guardado em `tests/fixtures/saves/`) precisa carregar na versão nova;
- os checklists manuais das fases anteriores que tocam sistemas alterados são repetidos.

## 10. Como executar

Pré-requisitos: Godot 4.7.x (o GUT já vem em `addons/gut/`). Na primeira vez (e depois de criar classes novas com `class_name`), importe o projeto para o Godot montar o cache de classes.

Windows (PowerShell), com o caminho do executável na variável `GODOT`:

```powershell
$env:GODOT = "C:\caminho\para\Godot_v4.7.2-stable_win64_console.exe"
./tools/run_tests.ps1
```

Linux ou macOS:

```bash
GODOT=/caminho/para/godot ./tools/run_tests.sh
```

Os dois scripts rodam `--import` e depois o GUT em modo headless com `.gutconfig.json`. O código de saída é diferente de zero se algum teste falhar.

Pelo editor: abra o painel do GUT (aba inferior) e clique em "Run All".

Integração contínua: o workflow `.github/workflows/testes.yml` (ADR 0019) roda a conferência da documentação e a suíte em todo push e pull request, com o mesmo Godot.

Conferência da documentação:

```bash
python tools/check_docs.py
```

Capturas dos cenários do protótipo (gravadas na pasta indicada, com um `relatorio.txt`):

```powershell
& $env:GODOT --path . -- --capture=C:/caminho/para/capturas
```

Medição dos renderizadores (Windows; cerca de 2 minutos, abre janelas em 1920 × 1080):

```powershell
./tools/benchmark_renderers.ps1
```

Também dá para rodar a captura e a medição pelo editor, sem linha de comando: crie na raiz do projeto um `override.cfg` (ignorado pelo Git) com `[herologia]` e `debug/capture_output="res://tests/results/capturas"` ou `debug/benchmark_output="res://tests/results/medicao.json"`, e pressione F5. Apague o arquivo depois.

## 11. Quando uma funcionalidade está validada

Uma funcionalidade só é considerada validada quando:
- os testes das regras que ela implementa existem e passam;
- os testes de integração dos contratos que ela usa passam;
- o estado dela salva e carrega (quando tem estado);
- a suíte inteira passa, sem testes desligados sem justificativa escrita;
- o checklist manual correspondente foi feito por alguém, com data e resultado anotados no próprio checklist;
- a documentação (REGRAS.md e, se for o caso, ARQUITETURA.md) descreve o que foi implementado.

Se algum item não puder ser verificado, a entrega diz qual e por quê. "Funciona na minha máquina" sem teste não conta como validado.

## 12. Protocolo de comparação de renderizadores (PD-09)

Executado na F1, com a mesma cena de teste nos dois renderizadores (Forward+ e Compatibility). O objetivo é decidir com dados, e não por suposição, qual atende o jogo.

1. **Cena:** o terreno do protótipo com dois níveis de elevação, 1, 8 e 24 luzes `Light2D` com sombras, oclusores em árvores e construções, `CanvasModulate` do ciclo de dia e noite, um shader de efeito ambiental, um sistema de partículas por luz e 30 criaturas animadas.
2. **Medir em cada renderizador:** tempo médio e pior quadro (monitores do Godot), uso de memória de vídeo e tempo de inicialização.
3. **Avaliar visualmente, lado a lado em capturas:** nitidez da pixel art em escala inteira, qualidade das sombras 2D, comportamento dos shaders, partículas e eventuais diferenças de cor ou mistura.
4. **Hardware:** a máquina de desenvolvimento e pelo menos uma máquina modesta (placa integrada), para medir a compatibilidade real.
5. **Recursos:** conferir na documentação da versão 4.7 quais recursos usados pela cena têm limitação em cada renderizador e registrar as que afetarem o jogo.
6. **Registro:** resultados num ADR novo, que confirma ou substitui a escolha de renderizador da ADR 0001. Feito em 01/12/2026: [ADR 0011](decisions/0011-renderizador.md).

## 13. Roteiro da sessão de teste do protótipo de gameplay (F3)

- **Quem:** pelo menos uma pessoa que não implementou, de preferência duas (uma com teclado e mouse, outra com gamepad).
- **Duração:** de 30 a 60 minutos, sem instrução além das missões do jogo.
- **Observar e anotar:** onde a pessoa trava; se entende como coletar, construir, lutar, vincular uma criatura e seguir as missões; se volta à base por vontade própria; o que ela tenta fazer e o jogo não deixa.
- **Perguntas ao final:** o que foi mais interessante; o que foi chato ou confuso; se continuaria jogando, e por quê.
- **Registro:** um arquivo `tests/manual/playtest_AAAA-MM-DD.md` com observações e a decisão tomada (seguir, ajustar ou reprojetar).

## 14. Validação de escala, elevação e ordenação (PD-10)

Executada na F1, com a direção aprovando visualmente o resultado. Cada item vira um caso no checklist `tests/manual/visual_2_5d.md`:
- resolução-base e escala inteira em 1920 × 1080 e 2560 × 1440;
- escala dos sprites contra o tile, com personagem, criatura pequena, criatura grande e árvore;
- projeção 2:1 e leitura das diagonais;
- altura lógica de um nível de elevação, subindo e descendo rampas e escadas;
- ordenação: personagem atrás e na frente de árvore, parede, construção de várias células e estrutura alta;
- oclusão: transparência ou recorte quando o personagem fica escondido;
- construções com mais de um nível, plataformas e passagens por baixo;
- luzes e sombras sobre elementos em níveis diferentes.
O resultado vira ADR e atualiza as premissas de projeção e coordenadas no design e em REGRAS.md. Feito em 01/12/2026: [ADR 0012](decisions/0012-solucao-2-5d.md); o checklist foi aprovado pela direção em 02/12/2026.
