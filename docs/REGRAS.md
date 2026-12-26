# Regras de negócio

Este documento é a **fonte oficial das regras de negócio** do jogo. O código, os testes e os dados devem obedecer ao que está aqui. Se o código e este documento discordarem, um dos dois está errado: corrija antes de seguir.

- A visão e a especificação completas ficam no documento de design privado (`privado/preludio.md`, fora do Git). Este arquivo reproduz só o que a implementação precisa respeitar.
- Cada regra tem um **identificador estável**. Um identificador nunca é reaproveitado: uma regra removida fica marcada como **Revogada**, com o motivo.
- Testes que verificam uma regra citam o identificador dela num comentário (`# REGRA: INV-001`). Assim, buscar o identificador no repositório mostra onde a regra é implementada e testada.

## Estados

| Estado | Significado | O que a implementação faz |
|---|---|---|
| **Definido** | Decisão estabelecida ou aprovada pela direção | Implementa como está |
| **Proposto** | Proposta da análise, aguardando aprovação | Pode implementar se a fase precisar, deixando fácil de mudar; avisa na entrega |
| **Premissa** | Assumida para permitir o planejamento | Implementa; valida quando o roadmap mandar |
| **Pendente** | Depende de decisão ou teste | Não implementa sem antes resolver a pendência |
| **Revogada** | Não vale mais | Nada; fica só para histórico |

As referências "§" apontam para seções do documento de design. Os códigos P-nn, PA-nn e PD-nn são propostas, premissas e pendências registradas nele (seções 9, 11 e 12).

**Revisões de 01/12/2026:** na primeira, a direção aprovou as propostas e premissas anteriores, com exceções; na segunda, aprovou todas as decisões que estavam abertas (P-22 a P-32, requisitos da base à distância, dificuldade, ameaças, taxonomia). O protótipo técnico (F1) validou as premissas de projeção, coordenadas e elevação e decidiu o renderizador. Os estados abaixo refletem as duas revisões e o protótipo. **Números citados nas regras (espaços, limites, percentuais, durações) são parâmetros provisórios de protótipo:** a estrutura da regra vale, o número depende de testes (PD-05) e fica em dados, nunca no código.

**Revisão da F1 (01/12/2026):** regras aprovadas no design que ainda não estavam reproduzidas aqui entraram (CRI-010, PRG-005, PRG-006, MUN-008, MUN-009 e ACE-007), TMP-003 ganhou os requisitos R1 a R12, MUN-005 e DIF-001 ganharam os detalhes aprovados, e CRI-004 ganhou a lista de origens. Duas regras nasceram da implementação: o motivo "alguém no caminho" de CON-002 (P-33) e o comportamento da criatura companheira (CRI-011, P-34).

**Revisão de 02/12/2026:** a direção aprovou P-33 e P-34 (agora Definidas) e **retirou a sobrevivência do jogador** (fome e cansaço): SOB-001 e SOB-002 foram revogadas e a configuração "Sobrevivência" saiu de DIF-001. As necessidades das criaturas (CRI-006, TRB-003) não mudam: são administração da base, não sobrevivência do jogador. Clima e temperatura continuam existindo como efeitos do mundo (MUN-005, MUN-008), sem barra de necessidade no jogador.

**Preparação da F2 (02/12/2026):** a direção decidiu que o excedente da coleta cai no chão (COL-001, COL-004 a COL-006) e autorizou o projeto a especificar os atributos (PRG-007 a PRG-011, CMB-008). Entraram também GER-007 (validação em duas etapas), TMP-005 (nenhum intervalo perdido), COL-007 (alcance) e ACE-008 (contextos de entrada). INV-006 continua valendo e passou para a F3. As decisões de design tomadas pelo projeto estão marcadas como **Definido (especificação do projeto, autorizada pela direção)**; os números são provisórios e ficam em `data/config/character.tres`.

**F2 (15/12/2026):** consumíveis (INV-008) e baús (INV-009) entraram como propostas do projeto (P-35 e P-36), aguardando a aprovação da direção. Os atalhos do inventário mudaram para caber "usar" e as páginas (ver ACE-008).

**F3 (16/12/2026):** o protótipo do loop trouxe obras com materiais (CON-009, CON-010), combate básico (CMB-009, CMB-010, CMB-006 especificado), vínculo e criaturas da equipe (CRI-012, CRI-013), fabricação (PRD-004) e missões (MUN-010, INV-006). As decisões novas são propostas do projeto (P-37 a P-44), aguardando a direção.

## Prefixos

| Prefixo | Domínio | Prefixo | Domínio |
|---|---|---|---|
| GER | Regras gerais e invariantes de arquitetura | CRI | Criaturas e captura |
| VIS | Apresentação 2.5D e coordenadas | TRB | Trabalhadores e tarefas |
| MOV | Movimentação | CON | Construção |
| CMB | Combate | PRD | Produção, armazenamento e economia da base |
| COL | Coleta de recursos | PRG | Progressão de atributos e talentos |
| INV | Inventário e equipamentos | MUN | Mundo, regiões, exploração e missões |
| SOB | Sobrevivência (revogado em 02/12/2026) | TMP | Tempo e simulação |
| PER | Persistência | DIF | Dificuldade e punições |
| ACE | Entrada e acessibilidade | | |

## Como mudar uma regra

1. Confirme a decisão no documento de design (seção correspondente ou seção 9).
2. Atualize a regra aqui: texto, estado e origem.
3. Procure o identificador no repositório e ajuste código, dados e testes afetados.
4. Faça as três mudanças no mesmo conjunto de commits. Uma regra nunca muda só no código.

---

## GER · Regras gerais

### GER-001 · Lógica independente da apresentação
**Estado:** Definido · **Origem:** §1.1, §3, §8
- **Regra:** nenhuma regra de gameplay depende de sprites, luzes, sombras, shaders, partículas ou ordenação visual. A apresentação lê o estado do jogo; ela nunca o decide.
- **Validação:** os testes de lógica rodam sem cena visual. Remover a camada visual de uma entidade não muda o resultado de nenhuma regra.

### GER-002 · Definição separada de instância
**Estado:** Definido · **Origem:** §3.2
- **Regra:** dados de definição (o que é um item, uma espécie, uma estrutura) são imutáveis durante o jogo. Tudo o que varia (nível, durabilidade, quantidade, estado, posição) pertence à instância.
- **Restrições:** nunca altere um `Resource` de definição em tempo de execução.
- **Validação:** teste de que duas instâncias da mesma definição evoluem de forma independente.

### GER-003 · Identificadores estáveis
**Estado:** Definido (PA-07)
- **Regra:** definições têm identificador `categoria.nome` em minúsculas, único no jogo inteiro e nunca reaproveitado. Instâncias persistentes têm identificador único gerado na criação, que não muda durante a vida delas.
- **Validação:** a validação de dados recusa identificadores duplicados ou fora do formato.

### GER-004 · Módulos se comunicam por contratos
**Estado:** Definido · **Origem:** §3.1
- **Regra:** um módulo não acessa o estado interno de outro. Pedidos usam um contrato explícito (por exemplo, a construção pede materiais a um provedor de materiais, sem conhecer o inventário). Notificações usam sinais ou o barramento de eventos.
- **Validação:** revisão de código; o mapa de dependências em `docs/ARQUITETURA.md` não pode ter ciclos.

### GER-005 · Estados inválidos são recusados
**Estado:** Definido · **Origem:** princípios do projeto
- **Regra:** quantidades nunca ficam negativas, nenhuma célula tem duas ocupações incompatíveis e nenhuma referência aponta para entidade inexistente. Operações que levariam a isso falham por inteiro e devolvem o motivo, sem aplicar mudança parcial.
- **Validação:** testes de borda em cada operação que muda estado.

### GER-006 · Textos como chaves de tradução
**Estado:** Definido (P-21)
- **Regra:** nenhum texto visível ao jogador é escrito direto no código ou nas cenas. Todo texto usa uma chave de tradução.
- **Validação:** um teste confere que toda chave citada no código existe na tabela de tradução.

### GER-007 · Validação de dados em duas etapas
**Estado:** Definido (ARQUITETURA, seção 6; ADR 0018)
- **Regra:** cada definição é conferida sozinha ao ser carregada (formato do ID, categoria, campos obrigatórios, limites e coerência entre os próprios campos). Depois de carregar todas, as referências entre definições são conferidas (itens, ferramentas, recursos, estruturas, regiões). Uma definição com referência quebrada ou de categoria errada é recusada, e as que dependiam dela também, em cascata. A mensagem diz o arquivo, o ID, o campo e a referência.
- **Validação:** `tests/unit/core/test_definition_validation.gd`, com definições inválidas de propósito em `tests/fixtures/data_invalid/`.

---

## VIS · Apresentação 2.5D e coordenadas

### VIS-001 · Projeção 2:1
**Estado:** Definido (PA-02, validado na F1, ADR 0012) · **Testes:** `tests/unit/shared/test_iso_math.gd`, `tests/integration/world/test_iso_math_tilemap.gd`
- **Regra:** a célula lógica é desenhada como losango de 32 × 16 px. A célula (x, y) tem o centro em ((x − y) × 16, (x + y) × 8) no plano projetado. A conversão inversa devolve a célula cujo losango contém o ponto.
- **Validação:** ida e volta entre célula e ponto devolve a mesma célula; pontos dentro do losango pertencem à célula; pontos além de um vértice pertencem à vizinha.

### VIS-002 · Três espaços de coordenadas
**Estado:** Definido (PA-03, validado na F1, ADR 0012)
- **Regra:** célula lógica (regras, ocupação), ponto de chão (física e navegação) e deslocamento visual (sprite, elevação e efeitos) são distintos. Física e navegação nunca usam o deslocamento visual.

### VIS-003 · Elevação lógica
**Estado:** Definido (PA-03 e ADR 0012); 16 px por nível validados na F1 · **Origem:** §3.5 · **Testes:** `tests/unit/world/test_terrain_map.gd`
- **Regra:** a elevação é um inteiro de nível lógico guardado no estado da entidade, independente da posição na tela. Cada nível sobe o sprite 16 px, sem mudar o ponto de chão.
- **Interações:** colisão, navegação, construção e ordenação consideram o nível lógico.

### VIS-004 · Ordenação visual
**Estado:** Definido (§2.1, §3.5 e ADR 0012)
- **Regra:** a ordenação usa Y-sort pelo ponto de chão: atores pelos pés, estruturas pelo centro da área ocupada, blocos de terreno elevado célula a célula. Quando um ator fica atrás de um objeto que cobre o desenho dele, o objeto fica translúcido (oclusão). Estruturas muito altas ou de várias partes podem ganhar regras próprias quando aparecerem.
- **Validação:** checklist `tests/manual/visual_2_5d.md` e capturas da ferramenta de captura (personagem atrás e na frente de árvore, cabana, penhasco).

### VIS-005 · Pixel art nítida
**Estado:** Definido (PA-02, validado na F1) · **Origem:** §7
- **Regra:** resolução-base 640 × 360, ampliação por escala inteira e filtro *nearest*. Iluminação e efeitos não podem borrar a pixel art.

---

## MOV · Movimentação

### MOV-001 · Oito direções e movimento livre
**Estado:** Definido · **Origem:** §2.1
- **Regra:** o personagem se move em tempo real em 8 direções, sem andar de tile em tile. "Para cima" na entrada é "para cima" na tela, com a mesma velocidade no chão em qualquer direção: na projeção 2:1 o deslocamento vertical na tela é a metade do horizontal, e a diagonal da entrada segue a borda das células.
- **Validação:** `test_ground_direction_keeps_ground_speed`; checklist manual de movimento.

### MOV-002 · Velocidade por modificadores
**Estado:** Definido · **Origem:** §2.1
- **Regra:** a velocidade final é a base do personagem com modificadores de terreno, equipamento, efeitos e atributos (Agilidade com teto, P-04). Correr gasta Vigor (CMB-002).
- **Restrições:** a velocidade final tem um mínimo maior que zero, exceto com efeito de imobilização.

### MOV-003 · Colisão sólida
**Estado:** Definido · **Origem:** §2.1
- **Regra:** árvores, rochas, paredes e estruturas bloqueiam o movimento. A colisão usa a forma lógica do objeto no chão, não o sprite.

---

## CMB · Combate

### CMB-001 · Cálculo centralizado de dano
**Estado:** Definido (§2.2 e P-06); valores Pendentes (PD-05)
- **Regra:** todo dano passa pelo calculador central, na ordem: base → escala por atributo → multiplicador de afinidade (CMB-007) → crítico → mitigação `dano × 100 / (100 + defesa)` → modificadores de status → arredondamento para inteiro, mínimo 1.
- **Restrições:** efeitos visuais não alteram colisão nem dano (§2.2).
- **Validação:** testes de cada etapa e do mínimo de 1.

### CMB-002 · Recursos de combate
**Estado:** Definido (P-05)
- **Regra:** Vida (zero derrota), Vigor (corrida, esquiva, bloqueio, ataque carregado; regeneração rápida) e Energia (habilidades e magias; regeneração lenta). Uma ação sem recurso suficiente não acontece.

### CMB-003 · Componentes compartilhados
**Estado:** Definido · **Origem:** §2.2
- **Regra:** jogador, inimigos e criaturas usam os mesmos componentes de vida, vigor, efeitos e habilidades, sem herdar de uma classe de personagem comum.
- **Implementação (F3):** `ResourcePools` (Vida, Vigor, Energia), `ModifierSet` (fontes e efeitos), `AttackDefinition`/`AttackRunner` (golpes e recargas) e `Combatant` (participante do combate) são usados pelo personagem, pelas criaturas vinculadas e pelas selvagens.

### CMB-004 · Habilidades com recarga
**Estado:** Definido · **Origem:** §2.2
- **Regra:** cada habilidade tem custo e tempo de recarga definidos em dados. Durante a recarga, a habilidade não pode ser usada.

### CMB-005 · Efeitos de status
**Estado:** Definido (existência, §2.2); lista e regras de acúmulo Pendente (PD-05)
- **Regra:** efeitos têm duração, intensidade e origem. A forma de acumular (somar, renovar ou ignorar) é definida por efeito, em dados.

### CMB-006 · Derrota do jogador
**Estado:** Definido (P-15 e P-26)
- **Regra:** no nível padrão, o jogador reaparece no último ponto de descanso, mantém inventário e equipamento, perde parte da durabilidade do equipado (10%, provisório) e recebe "Exausto" por um tempo. As criaturas da equipe voltam exaustas à base. Outros níveis de penalidade vêm da configuração de dificuldade.
- **Especificação do protótipo (Proposto, P-39, F3):** o ponto de descanso é a cama ou fogueira pronta em que o jogador descansou por último (interagir com ela); sem nenhuma, o começo da região. A perda é 10% da durabilidade **máxima** de cada item equipado, arredondada para cima, no mínimo 1. "Exausto" é um efeito negativo em dados (`config.combat`: −20% de velocidade e −25% de poder físico por 120 s, reduzido pela resistência da Vitalidade, PRG-010). Recursos voltam cheios. No protótipo, sem estrutura que abrigue criaturas, a equipe fica descansando ao lado do jogador (CRI-007) em vez de voltar à base.

### CMB-007 · Afinidades como dados genéricos
**Estado:** Definido (PD-04 e P-30); listas iniciais em dados, provisórias até o balanceamento
- **Regra:** o combate trata afinidades como identificadores vindos de dados e usa uma tabela de multiplicadores também em dados. Nenhuma afinidade é escrita no código. Um ataque ou criatura sem afinidade é **Neutro** (multiplicador 1 contra tudo).
- **Validação:** a tabela de multiplicadores só referencia afinidades existentes; trocar a lista de afinidades não exige mudar código.


### CMB-008 · Custos de Vigor
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026); números provisórios em dados
- **Regra:** correr gasta Vigor por segundo (10/s); esquivar (20), bloquear (10 por golpe) e atacar carregado (25) gastam Vigor por ação. Sem Vigor, o personagem anda; uma ação sem Vigor suficiente não acontece (CMB-002). Depois de gastar Vigor, a regeneração espera um atraso curto (1 s).
- **Fases:** correr está implementado na F2 e esquivar na F3; bloqueio e ataque carregado usam estes custos quando entrarem (F4).
- **Validação:** `test_sprint_drains_vigor_and_regeneration_waits_the_delay`.


### CMB-009 · Inimigos e criaturas selvagens no protótipo
**Estado:** Proposto (P-37, F3); números provisórios em dados
- **Regra:** cada criatura selvagem nasce de um ponto de surgimento da região (espécie, célula, tempo de volta). A espécie define em dados Vida, defesa, poder, golpe, velocidade, temperamento (passiva, tímida ou hostil), raio de alerta, distância máxima de perseguição e o que deixa ao ser derrotada. Passiva vaga perto de casa; tímida foge de quem chega perto ou a ataca; hostil persegue quem entra no raio de alerta e volta para casa se for longe demais. Atingida, qualquer uma fica alerta por um tempo.
- **Derrota e volta:** derrotada, o que ela deixa cai num monte onde estava (COL-005), a equipe ganha experiência (CRI-001) e ela volta ao ponto dela depois do tempo de surgimento, pelo relógio do mundo (TMP-005). Vinculada ou fugida, também volta depois desse tempo (outra criatura da espécie).
- **Save:** a Vida de quem está ferida e o instante de volta de quem está ausente são salvos (`fauna`); a posição não: ao carregar, cada uma volta ao seu ponto.
- **Validação:** `test_wild_creature_returns_on_the_clock`, `test_defeating_a_wild_creature`.

### CMB-010 · Acerto, golpes e esquiva
**Estado:** Proposto (P-38, F3); tempos provisórios em dados
- **Regra:** o acerto é pela forma lógica no ponto de chão (GER-001, VIS-002): distância e ângulo em células, nunca pelo desenho. Golpes só acertam no mesmo nível lógico, ou passando por uma rampa (VIS-003). Cada golpe tem preparo, golpe ativo e recuperação em dados; acerta uma vez, no fim do preparo. Não há dano entre aliados (jogador e criaturas da equipe).
- **Jogador:** ataque da arma equipada (ou desarmado, se não houver ou se estiver quebrada, INV-005), uma habilidade em área com custo de Energia e recarga (CMB-004) e esquiva com custo de Vigor (CMB-008), deslocamento e invulnerabilidade curtos, em dados.
- **Validação:** `tests/unit/combat/test_combat.gd`.

---

## COL · Coleta de recursos

### COL-001 · Sequência de coleta
**Estado:** Definido · **Origem:** §2.3; excedente no chão decidido pela direção em 02/12/2026
- **Regra:** a coleta verifica ferramenta, habilidade e requisitos antes de começar; acontece por número de ações, com um intervalo mínimo entre elas (a Força encurta o intervalo da coleta pesada, PRG-008); adiciona o resultado ao inventário (INV-001); e então o objeto muda de aparência e entra em regeneração (ou não volta, se o recurso não regenerar).
- **Inventário cheio:** o que couber entra no inventário e o restante cai no chão, na célula do recurso (COL-004). A coleta nunca perde, duplica ou consome item em silêncio.
- **Estado (especificação do projeto, F2):** o progresso parcial de um recurso (ações já feitas) fica guardado sem prazo e vai no save. O intervalo entre ações é estado de momento: não vai no save e é esquecido ao carregar uma partida.
- **Validação:** `tests/integration/world/test_gathering.gd`; `test_gathering_works_right_after_loading_an_earlier_save`.

### COL-002 · Requisitos de ferramenta
**Estado:** Definido · **Origem:** §2.3
- **Regra:** cada recurso pode exigir um tipo e um nível mínimo de ferramenta. Ferramentas melhores aumentam a eficiência.
- **Implementação (F2, especificação do projeto):** entre as ferramentas do inventário que servem, vale a de maior nível que não esteja quebrada (INV-005); ela perde durabilidade a cada ação, não só ao concluir. A eficiência por nível de ferramenta entra quando houver o segundo nível de ferramenta nos dados (F3 em diante); até lá, um só nível existe e a regra não tem efeito observável.

### COL-003 · Regeneração de recursos
**Estado:** Definido (§2.3 e P-17); tempos Pendentes (PD-05)
- **Regra:** recursos regeneráveis voltam depois de um tempo do relógio do mundo (TMP-001), mesmo com a região fora de foco (TMP-003).
- **Interações:** o estado de cada recurso coletado é persistido (PER-001), por um identificador estável do recurso posicionado na região. O retorno acontece no instante certo mesmo num salto de tempo (TMP-005).

### COL-004 · Excedente no chão
**Estado:** Definido (decisão da direção, 02/12/2026)
- **Regra:** o que não cabe no inventário ao terminar uma coleta vira itens no chão, na célula do recurso. Itens de tipos diferentes e itens com estado próprio (durabilidade) caem cada um na sua pilha. O recurso só é marcado como coletado depois que todas as pilhas estão no inventário ou no chão; tudo o que a entrega usa é conferido antes de mudar qualquer coisa, então a entrega não falha no meio.
- **Validação:** `test_overflow_falls_on_the_ground_without_loss_or_duplication`.

### COL-005 · Montes de itens no chão
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026)
- **Regra:** itens no chão ficam em montes, um por célula. O que cai numa célula que já tem monte entra nele, somando pilhas iguais até o limite (INV-001) e mantendo cada item com estado separado (INV-005). Os montes são estado do jogo: têm identificador, região e célula, e são salvos e carregados (PER-001). Largar uma pilha do inventário no chão segue a mesma regra e é atômico: se o chão recusar, a pilha volta ao lugar.

### COL-006 · Recolher e permanência
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026)
- **Regra:** recolher um monte passa ao inventário o que couber, na ordem das pilhas; o resto continua no monte. Um monte só deixa de existir quando fica vazio. **Nada no chão desaparece sozinho** (MUN-007): desaparecimento automático, se um dia existir, precisa de decisão documentada da direção.

### COL-007 · Alcance da interação
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026); alcance provisório em dados
- **Regra:** o personagem coleta e recolhe o que está na própria célula ou nas vizinhas (alcance de 1 célula, distância de Chebyshev). Montes têm prioridade sobre recursos, para o jogador sempre conseguir recolher o que caiu; entre alvos do mesmo tipo vale o mais próximo e, no empate, o de menor identificador.
- **Nível (Proposto, revisão da F2):** o alvo precisa estar no mesmo nível lógico do personagem (VIS-003): do alto de um penhasco não se alcança o que está embaixo. Quem está numa rampa alcança os dois níveis.

---

## INV · Inventário e equipamentos

### INV-001 · Empilhamento
**Estado:** Definido (§2.4 e P-08); limites provisórios (PD-05)
- **Regra:** itens empilháveis iguais somam na mesma pilha até o limite da categoria (materiais 99, consumíveis 20, equipamentos e ferramentas 1). Itens com estado próprio (durabilidade, modificadores) não empilham.
- **Validação:** testes de soma, transbordo para nova pilha e recusa quando não há espaço.

### INV-002 · Espaços sem peso
**Estado:** Definido · **Origem:** §2.4
- **Regra:** a capacidade é medida em espaços. O peso existe só como informação e nunca afeta movimento nem capacidade.
- **Quantidade inicial:** 30 espaços (provisório), ampliáveis por talentos e estruturas (Definido, P-08).

### INV-003 · Inserção atômica
**Estado:** Definido (deriva de GER-005)
- **Regra:** adicionar itens ou cabe por inteiro ou devolve o que sobrou, sem perder itens em silêncio. Quem chamou decide o que fazer com o excedente.

### INV-004 · Espaços de equipamento
**Estado:** Definido · **Origem:** §2.4
- **Regra:** arma principal, arma secundária, cabeça, corpo, pernas e acessórios. Cada item só entra no espaço do tipo dele.
- **Implementação (F2, especificação do projeto):** dois espaços de acessório. Equipar um item no lugar de outro devolve o anterior ao mesmo espaço do inventário de onde o novo saiu; desequipar com o inventário cheio é recusado, sem perder nada.

### INV-005 · Durabilidade
**Estado:** Definido (P-08)
- **Regra:** equipamentos e ferramentas perdem durabilidade com o uso. Com durabilidade zero, o item fica inutilizável até ser reparado, sem ser destruído.

### INV-006 · Itens de missão
**Estado:** Definido (P-08)
- **Regra:** itens de missão ficam numa aba própria, não ocupam espaços e não podem ser vendidos nem descartados.
- **Fase:** implementada na F3, junto do sistema de missões (decisão da direção, 02/12/2026): os itens de missão ficam com as missões (MUN-010), não ocupam espaços e não podem ser largados nem guardados em baús.

### INV-007 · Transferência para armazenamento
**Estado:** Definido · **Origem:** §2.4
- **Regra:** itens passam entre inventário, baús e depósitos seguindo INV-001 e INV-003 em ambos os lados.
- **Implementação (F2):** na interface do baú, pegar e soltar entre a mochila e o baú soma pilhas iguais, troca pilhas diferentes ou move para um espaço vazio; nada é perdido nem duplicado.

### INV-008 · Consumíveis
**Estado:** Proposto (P-35, F2); valores provisórios em dados
- **Regra:** usar um consumível aplica os efeitos definidos nele e gasta uma unidade. Os efeitos possíveis são restaurar Vida, Vigor ou Energia (sem passar do máximo, PRG-009) e aplicar modificadores por um tempo (PRG-010). Um efeito com tempo, usado de novo, é renovado, e não somado.
- **Recusa:** usar um item que não é consumível, um espaço vazio, ou um consumível que não teria efeito nenhum (todos os recursos que ele restaura já estão cheios e ele não dá efeito com tempo) é recusado sem gastar o item, com mensagem ao jogador.
- **Validação dos dados:** só consumíveis restauram ou dão efeitos; um consumível tem pelo menos um efeito; modificadores com tempo exigem uma duração, e vice-versa.
- **Protótipo:** frutinhas restauram Vida; folhas de hortelã restauram Vigor e aceleram a regeneração de Vigor por um tempo. As duas vêm de arbustos novos da região de protótipo.

### INV-009 · Baús
**Estado:** Proposto (P-36, F2)
- **Regra:** uma estrutura pode ter armazenamento próprio (número de espaços na definição). O baú é a primeira: é posto pelo modo de construção, guarda itens seguindo INV-001 a INV-003 e é salvo com a base (PER-001).
- **Interação:** o botão de interagir, perto de algo, escolhe nesta ordem: monte no chão (COL-006), baú (abre o inventário com a grade do baú), recurso (COL-001). Entre baús igualmente perto, vale o de identificador menor, para a escolha ser estável.
- **Retirada:** desfazer um baú com itens joga todo o conteúdo num monte no chão, na célula do baú (COL-005); nada é perdido. Se o chão recusar, o baú fica onde está, intacto.
- **Protótipo:** o baú não custa materiais até a F3 trazer o custo das construções (CON-006).
- **Save:** o armazenamento é um campo opcional da construção no formato 2 (PER-004): saves anteriores continuam carregando; um armazenamento que não bate com a definição é recusado sem mudar o estado (GER-005).

---

## CRI · Criaturas e captura

### CRI-001 · Instância própria
**Estado:** Definido · **Origem:** §3.2
- **Regra:** uma criatura capturada tem instância própria (nível, experiência, afinidade, atributos individuais, tarefas), independente da definição da espécie.

### CRI-002 · Chance de captura
**Estado:** Definido (§2.5 e P-09); teto de 95% provisório
- **Regra:** a chance combina base da espécie, vida restante, estado, dispositivo e Espírito do jogador, limitada a um teto (95%, provisório). Só condições especiais da espécie chegam a 100%.
- **Exceções:** espécies podem exigir condições próprias (isca, ambiente, desafio); sem elas, a chance é zero.
- **Validação:** testes de limite e de monotonicidade (menos vida nunca reduz a chance).

### CRI-003 · Falha na captura
**Estado:** Definido (P-09)
- **Regra:** a criatura resiste ou foge, conforme a chance de fuga da espécie. O dispositivo usado é consumido.

### CRI-004 · Classificação das espécies em dados
**Estado:** Definido (P-30, aprovada em 01/12/2026); as listas ficam em dados e podem ser ajustadas antes do balanceamento
- **Regra:** a espécie declara em dados as **afinidades de combate** (1 ou 2, ou Neutro), a **família** (1), a **origem** (1) e as **capacidades** (0 ou mais). Nenhuma dessas listas é fixa no código.
- **Origens (P-22):** Natural (a maioria, com ecossistema e hábitos de dia e de noite próprios), Alterada (variante de uma espécie natural tocada por influência sobrenatural: mantém a família, ganha ou troca uma afinidade e um traço), Manifestação (forma de uma força sobrenatural, com condições especiais de vínculo), Regional ou de tradição, e Rara histórica (ligada a um acontecimento mítico). A origem é um campo separado da família: uma fera Alterada continua sendo uma fera.
- **Validação:** a validação de dados recusa espécie sem família, com mais de 2 afinidades ou com identificadores inexistentes.

### CRI-005 · Equipe ativa
**Estado:** Definido (P-09); tamanho em teste (PD-06: começa em 2, progressão até 4 a validar na F5)
- **Regra:** a equipe que acompanha o jogador tem tamanho limitado, que pode crescer com Espírito (papel a acrescentar à tabela de PRG-007 quando a F5 definir a fórmula) e talentos. As demais criaturas ficam na base. O tamanho é um parâmetro em dados; o experimento indicado pela direção começa com 2 e testa a progressão até 4.

### CRI-006 · Afinidade
**Estado:** Definido (§2.5 e P-09)
- **Regra:** afinidade de 0 a 100, que sobe com uso, alimentação e descanso e cai com exaustão e fome. Afeta obediência e produtividade.

### CRI-007 · Sem morte permanente
**Estado:** Definido (P-09)
- **Regra:** uma criatura derrotada fica exausta e volta à base para se recuperar; ela não é perdida. A única exceção possível é um modo opcional escolhido ao criar a partida (DIF-003).

### CRI-008 · Capacidades usadas por exploração e trabalho
**Estado:** Definido (P-30)
- **Regra:** capacidades (voo, natação, escavação, espiritual e outras) são etiquetas consultadas por exploração (acesso a lugares) e por trabalho (aptidão para tarefas). Nenhum sistema testa a espécie diretamente: testa a capacidade.

### CRI-009 · Seres que não são capturáveis
**Estado:** Definido (P-22)
- **Regra:** a definição de espécie indica se ela pode ser vinculada. Divindades e seres sagrados de tradições religiosas vivas nunca são vinculáveis.

### CRI-010 · Criação de criaturas
**Estado:** Definido (P-28); entra depois da administração da base (estágio D), para não pesar a primeira versão
- **Regra:** há duas formas. (1) Criaturas vinculadas da mesma espécie, ou de espécies compatíveis, geram ovos ou filhotes numa estrutura própria da base; o filhote herda traços dentro de limites e começa com afinidade alta. (2) Filhotes selvagens encontrados no mundo podem ser criados na base em vez de capturados.
- **Restrições:** sem mutação aleatória descontrolada; traços herdados com teto; o tempo de criação segue o relógio do mundo (TMP-001); o resultado depende de conforto, alimentação e afinidade.

### CRI-011 · Comandos à criatura companheira
**Estado:** Definido (P-34, nasceu na F1, aprovado em 02/12/2026); distâncias provisórias e, na F3, em dados
- **Regra:** a criatura que acompanha o jogador segue-o; mandada a um ponto, vai até ele pela malha de navegação e espera lá. Ela volta a seguir quando o jogador se afasta mais que a distância em que estava quando ela chegou, somada a uma margem (no protótipo: pelo menos 220 px, margem de 120 px).
- **F3:** as distâncias estão em dados (`config.creatures`) e o comando (esperar num ponto, com a distância de volta) é salvo com a equipe; ao carregar, ela continua esperando onde estava.


### CRI-012 · Vínculo no protótipo
**Estado:** Proposto (P-40, F3); números provisórios em dados
- **Regra:** chance = mín(teto, base da espécie × (1 + peso × Vida perdida/Vida máxima) + bônus do dispositivo + bônus de captura do Espírito) (CRI-002, PRG-008). Teto 95%; peso 2. A corda de vínculo é um dispositivo (item consumível próprio, fabricado na bancada), gasto em toda tentativa (CRI-003). Na falha, a criatura foge (sai do mundo até voltar ao ponto dela) com a chance de fuga da espécie, ou resiste. O jogador lança a corda na criatura selvagem mais próxima, no alcance (2,5 células) e no mesmo nível; se não houver alvo ou corda, nada é gasto.
- **Vinculada:** vira uma criatura do jogador (CRI-001), de nível 1, com números individuais sorteados (±10% de Vida, poder e defesa); entra na equipe se houver lugar, senão fica na base (CRI-005).
- **Validação:** `test_bind_chance_is_monotonic_and_capped`, `test_failed_binding_resists_or_flees`, `test_binding_spends_the_device_and_adds_the_creature`.

### CRI-013 · Criatura da equipe no mundo
**Estado:** Proposto (P-41, F3)
- **Regra:** cada criatura da equipe aparece no mundo como companheira: segue o jogador, obedece ao comando de ir e esperar (CRI-011) e luta contra criaturas hostis perto dele com o golpe da espécie. Usa os mesmos componentes do jogador (CMB-003). Derrotada, descansa: segue de longe, translúcida, sem lutar nem ser atingida, até recuperar metade da Vida (CRI-007).
- **Experiência:** cada criatura da equipe que não está descansando ganha a experiência da espécie derrotada (CRI-001). Por nível, Vida, poder e defesa crescem 10% (provisório).
- **Migração:** a criatura de cena da F1/F2 vira uma criatura vinculada de verdade (formato 3, PER-002).

---

## TRB · Trabalhadores e tarefas

### TRB-001 · Tarefa compatível
**Estado:** Definido (§2.5, §2.7 F e P-10)
- **Regra:** uma criatura só recebe tarefa compatível com a especialização dela.

### TRB-002 · Fila de prioridades
**Estado:** Definido (§2.7 F e P-10)
- **Regra:** tarefas têm prioridade de 1 a 5; em empate, vale a ordem de criação. Cada trabalhador pode ter função, estação, prioridade, horário e restrições.

### TRB-003 · Necessidades
**Estado:** Definido (§2.5 e P-10); limites provisórios
- **Regra:** trabalhar consome Energia; abaixo de um limite (20%, provisório), a criatura larga a tarefa e procura descanso.
- **Ambiguidade a resolver (Proposto, revisão da F2):** "Energia" aqui não é a Energia de combate (CMB-002, recurso de magia). Para os dois não se confundirem nos componentes compartilhados (CMB-003), a proposta é chamar a do trabalho de **Disposição**. Aguarda a direção; até lá, o código usa o nome Disposição só se a F6/F7 chegar antes da decisão. Sem alimento, a produtividade cai pela metade (provisório), sem morte nem fuga. Humor entra numa versão futura.

### TRB-004 · Rotas sob demanda
**Estado:** Definido · **Origem:** §3.4
- **Regra:** rotas são recalculadas só quando o destino ou a ocupação muda, nunca a cada quadro.

---

## CON · Construção

### CON-001 · Ocupação exclusiva
**Estado:** Definido · **Origem:** §2.7 B
- **Regra:** uma estrutura não pode ocupar células já ocupadas por outra estrutura incompatível. Decorações sem colisão podem dividir células quando a definição permitir.

### CON-002 · Validação de posicionamento
**Estado:** Definido · **Origem:** §2.7 B
- **Regra:** o posicionamento confere terreno, espaço, sobreposição, materiais disponíveis (para construção direta), acesso para trabalhadores, função naquele lugar e compatibilidade de altura e terreno. Uma falha devolve o motivo, para a prévia mostrar ao jogador.
- **Acréscimo da F1 (Definido, P-33, aprovado em 02/12/2026):** a área também é recusada se o personagem ou uma criatura estiver em cima dela, para ninguém ficar preso dentro de uma estrutura (`build.error.actor_in_the_way`).
- **Acréscimo da revisão da F2 (Proposto):** a área também é recusada se houver um monte de itens no chão nela (`build.error.items_on_ground`): o monte ficaria escondido embaixo da estrutura (COL-006).
- **Implementação:** os dois acréscimos são conferidos pela `BaseState` (domínio), com a sessão informando onde estão os atores e os montes; a prévia só mostra o motivo.
- **Validação:** um teste por motivo de recusa.

### CON-003 · Grade própria
**Estado:** Definido (§3.3 e PA-04)
- **Regra:** a ocupação vive na grade de construção, não no `TileMapLayer`. O terreno só informa se a célula aceita construção.

### CON-004 · Rotação
**Estado:** Definido (§2.7 B e PA-05)
- **Regra:** estruturas giram em passos de 90°, e a área ocupada gira junto. Uma orientação só é oferecida se tiver representação visual aprovada.
- **Validação:** a definição de estrutura sem arte é recusada, e um teste confere que toda estrutura tem a arte das quatro rotações (`test_every_building_has_art_for_all_rotations`).

### CON-005 · Estados da construção
**Estado:** Definido (§2.7 C e P-11)
- **Regra:** Planejada → Em construção → Concluída → Danificada → Demolida. Só estruturas Concluídas funcionam.

### CON-006 · Materiais e devolução
**Estado:** Definido (P-11); percentual de demolição provisório (PD-05)
- **Regra:** posicionar não consome materiais; eles são entregues aos poucos. Cancelar devolve 100% do entregue; demolir devolve uma parte (50%, provisório).

### CON-007 · Revalidação
**Estado:** Definido (P-11)
- **Regra:** o posicionamento é conferido de novo quando a obra começa e quando chegam materiais.

### CON-008 · Pedido de materiais por contrato
**Estado:** Definido · **Origem:** §3.1
- **Regra:** a construção pede materiais a um provedor (inventário pessoal ou depósitos), sem acessar o inventário diretamente (GER-004).


### CON-009 · Obra no protótipo
**Estado:** Proposto (P-42, F3); custos e tempos provisórios em dados
- **Regra:** posicionar cria a estrutura **Planejada**: ela reserva a área na grade, aparece translúcida e não bloqueia o movimento nem a navegação. O jogador entrega materiais interagindo com ela; eles saem do provedor (CON-008): o inventário do jogador e, depois, os baús prontos da base, em ordem de ID. A entrega é parcial: o que houver entra e o resto fica faltando. Com tudo entregue, a área é conferida de novo (CON-007): com alguém ou itens em cima, a obra espera, sem perder o entregue. Liberada, passa a **Em construção** e fica **Pronta** depois do tempo de obra da estrutura, pelo relógio do mundo (TMP-005), mesmo com o jogador longe. Só estruturas prontas funcionam (CON-005): o baú guarda itens, a bancada fabrica, cama e fogueira são ponto de descanso, a fogueira ilumina.
- **Desfazer:** cancelar uma obra não pronta devolve tudo o que foi entregue; demolir uma pronta devolve metade do custo de cada material, para baixo (`config.construction`). A devolução entra no inventário; o que não couber, e o que a estrutura guardava, cai num monte na célula dela (COL-004, INV-009).
- **Estrutura sem custo:** fica pronta ao ser posicionada.
- **Validação:** `tests/unit/base/test_construction.gd`.

### CON-010 · Estruturas existentes
**Estado:** Proposto (P-42, F3)
- **Regra:** as estruturas iniciais da região e as de saves anteriores à F3 entram prontas, sem custo retroativo. O estado da obra só aparece no save das que não estão prontas. Como não foram pagas, demoli-las não devolve materiais; só as que ficaram prontas recebendo materiais devolvem a parte de demolição (CON-006).

---

## PRD · Produção e economia da base

### PRD-001 · Receitas em dados
**Estado:** Definido · **Origem:** §3.2
- **Regra:** cada receita define ingredientes, resultado e duração em dados. A produção só começa com todos os ingredientes reservados.

### PRD-002 · Resultado igual por tick ou por intervalo
**Estado:** Definido (P-18 e requisitos R1 a R12 de P-27, aprovados em 01/12/2026; técnica na ADR 0006)
- **Regra:** produzir por ticks ou calcular o mesmo intervalo de uma vez (simulação resumida) dá o mesmo resultado, respeitando estoques, energia e alimentação.
- **Validação:** teste que compara as duas formas para os mesmos dados.

### PRD-003 · Armazenamento com capacidade
**Estado:** Definido (§2.7 E e §2.6); capacidade por estrutura Pendente (PD-05)
- **Regra:** depósitos têm capacidade própria, ampliável por melhorias e talentos. Produção sem espaço para o resultado pausa em vez de descartar.


### PRD-004 · Fabricação manual
**Estado:** Proposto (P-43, F3); receitas provisórias em dados
- **Regra:** numa bancada pronta, o jogador fabrica receitas de dados (PRD-001). Os ingredientes saem do mesmo provedor das obras (inventário e baús prontos, CON-008); a fabricação tira todos ou nenhum. No protótipo ela é imediata. O resultado entra no inventário; o que não couber cai na célula do jogador (COL-004). Receitas só usam ingredientes sem estado próprio; um resultado com estado sai um por vez.
- **Reparo (INV-005):** ainda não existe; no protótipo, uma ferramenta quebrada é substituída por outra fabricada na bancada (a picareta de pedra tem receita). O reparo entra com a base completa (F6).
- **Validação:** `test_crafting_takes_everything_or_nothing`.

---

## PRG · Progressão

### PRG-001 · Sem classe fixa
**Estado:** Definido · **Origem:** §2.6
- **Regra:** a identidade do personagem vem de atributos, equipamentos e especializações combináveis. Nenhuma escolha bloqueia outra especialização de forma permanente.

### PRG-002 · Papel dos atributos
**Estado:** Definido (§2.2 e P-04)
- **Regra:** Força (dano físico, coleta pesada), Agilidade (velocidade, esquiva, movimento com teto), Vitalidade (Vida, Vigor, resistência a efeitos), Inteligência (potência mágica, pesquisa, fabricação avançada) e Espírito (Energia e vínculo com criaturas).

### PRG-003 · Talentos de base
**Estado:** Definido · **Origem:** §2.6
- **Regra:** existem árvores de talentos dedicadas à construção e à administração. Elas não exigem investir em combate.

### PRG-004 · Progressão da base independente
**Estado:** Definido · **Origem:** §2.7 G
- **Regra:** a base tem progressão própria (melhorias, tecnologias, expansão), parcialmente independente do nível do personagem.

### PRG-005 · Conhecimento como progressão
**Estado:** Definido (P-29)
- **Regra:** a progressão não é só numérica. Um diário de conhecimento reúne entradas descobertas por exploração (vestígios, inscrições, fragmentos), observação de criaturas (hábitos, condições de vínculo, aptidões) e conversas. Entradas desbloqueiam receitas, estruturas, condições de captura, segredos de mapa e opções de diálogo. Entradas de uma tradição diferente exigem primeiro aprender a ler aquela tradição. Estruturas de pesquisa da base aceleram o estudo.
- **Interações:** COL, CRI-002 (condições de captura), MUN-002, PER-001 (o diário é persistido).

### PRG-006 · Estágios da base
**Estado:** Definido (P-24)
- **Regra:** a base evolui em estágios: **Refúgio → Assentamento → Bastião → Santuário**. Cada estágio é alcançado pela progressão da própria base (pesquisa, estruturas, conhecimento), não pelo nível do personagem. Cada estágio reduz a influência sobrenatural ao redor da base (MUN-008).
- **Liberdade:** a história nunca impõe planta nem lugar. O jogador escolhe onde construir entre os locais válidos, e cada ato da história pede no máximo uma estrutura-marco, posicionável em qualquer lugar da base.

### PRG-007 · Atributos
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026); números provisórios em dados
- **Regra:** os cinco atributos começam em 5, com mínimo 1 e máximo 50. O valor 5 é a **referência**: nele um atributo não dá bônus nem penalidade, e os bônus contam a partir dele. Os atributos só mudam por investimento (PRG-011) e por modificadores (PRG-010).
- **Papéis (PRG-002), cada um tocando mais de um pilar:**

| Atributo | Combate | Fora do combate |
|---|---|---|
| Força | Dano físico (+4% por ponto) | Coleta pesada mais rápida (+4% por ponto) |
| Agilidade | Vigor máximo (+3) e regeneração de Vigor (+1/s) | Velocidade de movimento (+1% por ponto, teto de +15%) |
| Vitalidade | Vida máxima (+10) e regeneração de Vida (+0,1/s), Vigor máximo (+4) | Resistência a efeitos negativos (−2% de duração por ponto, teto de 50%) |
| Inteligência | Potência mágica (+4% por ponto) | Fabricação e pesquisa mais rápidas (+3% por ponto) |
| Espírito | Energia máxima (+8) e regeneração de Energia (+0,12/s) | Captura (+1 ponto percentual por ponto) e ganho de afinidade (+2% por ponto) |

- **Equilíbrio:** cada ponto dá algo da ordem de 3% a 8% ao que o atributo governa, e nenhum atributo é só de combate. Vitalidade não dá dano, mas protege; Agilidade tem teto na velocidade e compensa com Vigor; Espírito sustenta magia e criaturas.

### PRG-008 · Valores derivados
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026); coeficientes provisórios em dados
- **Fórmulas** (A = valor final do atributo; Δ = A − 5):
  - Vida máxima = 80 + 10 × Vitalidade (130 no início).
  - Vigor máximo = 50 + 4 × Vitalidade + 3 × Agilidade (85).
  - Energia máxima = 40 + 8 × Espírito (80).
  - Regeneração por segundo de jogo: Vida 0,5 + 0,1 × Vitalidade (1,0); Vigor 15 + 1 × Agilidade (20); Energia 0,4 + 0,12 × Espírito (1,0).
  - Multiplicadores: movimento 1 + mín(0,01 × ΔAgilidade, 0,15); coleta pesada 1 + 0,04 × ΔForça; poder físico 1 + 0,04 × ΔForça; poder mágico 1 + 0,04 × ΔInteligência; fabricação 1 + 0,03 × ΔInteligência; ganho de afinidade 1 + 0,02 × ΔEspírito. Bônus de captura 0,01 × ΔEspírito. Resistência a efeitos 0,02 × ΔVitalidade, entre 0 e 0,5.
- **Limites:** multiplicadores nunca ficam abaixo de 0,1; máximos e regenerações nunca ficam negativos.
- **Centralização:** todo cálculo fica em `CharacterStats`; os números ficam em `data/config/character.tres`.
- **Validação:** `tests/unit/character/test_character_stats.gd`.

### PRG-009 · Vida, Vigor e Energia
**Estado:** Definido (CMB-002 e especificação do projeto, autorizada pela direção, 02/12/2026)
- **Regra:** os três recursos começam cheios, regeneram pelo relógio do mundo (TMP-005) até o máximo e nunca passam dele; se o máximo cair (equipamento tirado, efeito encerrado), o valor atual é cortado para o novo máximo na hora e não volta sozinho se o máximo subir de novo. Gastos fixos são tudo ou nada (CMB-002); o gasto contínuo de correr consome o que houver e para quando acaba. Restaurar (consumíveis, descanso) nunca passa do máximo. Vida zero derrota o personagem (CMB-006, F3).

### PRG-010 · Modificadores e efeitos
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026)
- **Regra:** modificadores alteram qualquer atributo ou valor derivado, de duas formas: **fixo** (soma) e **percentual** (soma de frações). Valor final = (base + soma dos fixos) × (1 + soma dos percentuais), com os limites de PRG-007 e PRG-008. Modificadores de atributo entram antes das fórmulas dos derivados.
- **Fontes:** equipamento (enquanto equipado e não quebrado, INV-005) e efeitos com duração. Cada fonte é aplicada e removida inteira; um efeito com a mesma fonte é renovado, não somado.
- **Efeitos negativos** duram menos conforme a resistência da Vitalidade; positivos não. Efeitos terminam no instante certo, mesmo num salto de tempo, e são salvos com o instante em que terminam.
- **Desacoplamento:** o equipamento não conhece o personagem; a sessão entrega os modificadores dele ao personagem (GER-004).

### PRG-011 · Ganho de atributos
**Estado:** Definido (especificação do projeto, autorizada pela direção, 02/12/2026); números provisórios
- **Regra:** o personagem ganha 3 pontos por nível e investe cada ponto em qualquer atributo, até o máximo de 50. Nenhuma escolha bloqueia outra (PRG-001).
- **Fases:** na F2 existem os pontos guardados e o investimento (domínio e save). Os níveis, a experiência e a interface de investimento entram com a progressão (F8). Uma forma de redistribuir pontos é decisão de balanceamento futura.
- **O que depende de balanceamento:** todos os números de PRG-007 a PRG-011 e CMB-008 (PD-05).

---

## MUN · Mundo, regiões e missões

### MUN-001 · Regiões conectadas
**Estado:** Definido · **Origem:** §2.8
- **Regra:** o mundo é formado por regiões exploráveis ligadas por pontos de transição. Cada região tem recursos, criaturas, inimigos, eventos, segredos e locais para base próprios.

### MUN-002 · Mapa revelado
**Estado:** Definido · **Origem:** §2.8
- **Regra:** o mapa revela as áreas exploradas, e a revelação é persistida.

### MUN-003 · Eventos aleatórios controlados
**Estado:** Definido · **Origem:** §2.8
- **Regra:** eventos aleatórios usam probabilidades e limites definidos em dados.

### MUN-004 · Missões por eventos
**Estado:** Definido (P-16)
- **Regra:** objetivos de missão (coletar, derrotar, capturar, construir, visitar, entregar) avançam escutando eventos do jogo. Nenhum módulo chama o sistema de missões diretamente.

### MUN-005 · Ameaças à base configuráveis
**Estado:** Definido (P-25 e PD-07)
- **Regra:** ameaças vêm de fauna hostil, influências sobrenaturais, eventos regionais e agentes da história. A frequência e a força seguem a configuração de dificuldade, que permite desligá-las. Com o jogador longe, elas são resolvidas pelas defesas de forma determinística e registradas no relatório de retorno (TMP-003, R11).
- **Configuração padrão:** ataques de fauna e de agentes só acontecem com o jogador na região da base; eventos regionais acontecem sempre, com as garantias de MUN-007.
- **Defesas:** muros, torres, armadilhas, criaturas com função de guarda, estruturas de purificação e os próprios estágios da base (PRG-006).

### MUN-006 · Aviso prévio
**Estado:** Definido (P-25)
- **Regra:** toda ameaça à base é anunciada com antecedência suficiente para o jogador reagir.

### MUN-007 · Sem destruição irreversível nem perda arbitrária
**Estado:** Definido (orientação da direção sobre PD-07 e PD-08)
- **Regra:** nenhum sistema destrói construções de forma irreversível nem tira progresso de forma arbitrária. Estruturas atingidas ficam Danificadas ou Afetadas e voltam com reparo. Criaturas, pesquisa, conhecimento e progresso de história nunca se perdem. Perdas de estoque, quando houver, são limitadas e controladas pela configuração.

### MUN-008 · Influência sobrenatural nas regiões
**Estado:** Definido (P-23)
- **Regra:** cada região tem um estado de influência: quais tradições estão presentes e com que intensidade. A influência muda as criaturas que aparecem (mais espécies Alteradas, CRI-004), os recursos raros, os eventos e o clima. Ela cresce por acontecimentos da história e diminui por ações do jogador (estabilizar a fonte da influência, construir perto uma base, PRG-006).
- **Interações:** CRI, COL, MUN-005; o estado é persistido (PER-001) e evolui pelo mesmo relógio (TMP-003).

### MUN-009 · Regiões independentes e escalas
**Estado:** Definido (P-31)
- **Regra:** cada região é carregável de forma independente, com dados próprios, para a primeira versão não limitar a expansão. Escalas: o protótipo tem uma região pequena (dois níveis de elevação, um bioma, 3 a 5 espécies); a primeira versão jogável, duas regiões conectadas e de biomas contrastantes (6 a 10 espécies cada, recursos próprios, um ponto de interesse principal e locais para base); o jogo completo cresce por arco, e cada tradição nova traz pelo menos uma região. Os números são provisórios.
- **Implementação:** regiões são definições (`data/regions/`, `RegionDefinition`): tamanho, chão, níveis, rampas, objetos fixos, recursos posicionados, estruturas iniciais e pontos de partida. O que muda em jogo fica em `RegionState`, salvo por região. A região do protótipo produz o mesmo terreno da F1 (teste de regressão). Na F2 há uma região por partida; transições entram com a segunda região.
- **Montagem:** a `GameSession` monta o terreno lógico, a grade de construção e as estruturas iniciais da região, sem depender de cena (GER-001). As estruturas iniciais e os itens iniciais (`data/config/new_game.tres`) fazem parte da partida nova; itens iniciais que não caberiam no inventário são recusados nos dados (GER-007, INV-003).


### MUN-010 · Missões mínimas
**Estado:** Proposto (P-44, F3)
- **Regra:** missões são dados: objetivos com tipo (coletar, construir, fabricar, derrotar, vincular, entregar), alvo (vazio aceita qualquer espécie) e quantidade; recompensas; e a missão seguinte da cadeia. Os objetivos avançam só por acontecimentos do jogo emitidos pelo `EventBus` (MUN-004): coletado, obra pronta, fabricado, criatura derrotada, criatura vinculada. Só acontecimentos depois de a missão começar contam. Ao concluir, a recompensa entra no inventário (o excedente cai no chão) e a seguinte começa.
- **Itens de missão (INV-006):** ficam com as missões, fora dos espaços; um objetivo pode dar um item de missão a cada avanço; "entregar" consome os itens de missão ao concluir.
- **Protótipo:** três missões de tutorial em cadeia (Primeiros passos, Mãos à obra, Rastro estranho).
- **Validação:** `tests/unit/quests/test_quests.gd`, `test_gathering_and_construction_advance_the_quest`.

---

## SOB · Sobrevivência

### SOB-001 · Sobrevivência ativa e configurável
**Estado:** Revogada (02/12/2026, decisão da direção)
- **Motivo:** a sobrevivência do jogador (fome e cansaço) não combinava com o jogo e deixou de ser pilar. O jogador não tem barras de necessidade.
- **Regra anterior:** a sobrevivência ficava ativa por padrão, com cada necessidade configurável pela dificuldade; o protótipo de gameplay teria Fome e Cansaço, e clima e temperatura viriam depois.

### SOB-002 · Penalidades graduais
**Estado:** Revogada (02/12/2026, junto com SOB-001)
- **Regra anterior:** necessidades não atendidas davam penalidades graduais (regeneração, Vigor, velocidade de coleta), e a fome nunca matava diretamente.

---

## TMP · Tempo e simulação

### TMP-001 · Relógio único
**Estado:** Definido (P-17); duração do dia provisória (PD-05)
- **Regra:** um único relógio do mundo alimenta ciclo de dia e noite, produção, regeneração, necessidades e eventos. Pausar o jogo pausa o relógio.

### TMP-002 · Ticks de simulação
**Estado:** Definido (P-17); frequência provisória
- **Regra:** a lógica de base, necessidades e produção avança em ticks fixos (4 por segundo como ponto de partida), não a cada quadro.

### TMP-003 · Regiões fora de foco
**Estado:** Definido (P-18, P-27 e ADR 0006)
- **Regra:** a base e as demais regiões continuam evoluindo com o jogador longe, pelo mesmo relógio e sem comportamentos incoerentes nem perdas arbitrárias (MUN-007). A técnica é simular em detalhe só a região ativa e avançar as demais por segmentos de tempo (PRD-002), cumprindo os requisitos abaixo.

| # | Requisito |
|---|---|
| R1 | **Continuidade:** a base produz, consome e descansa com o jogador longe, pelo mesmo relógio do mundo |
| R2 | **Equivalência:** o resultado ao voltar é o mesmo (contagens exatas) que a simulação detalhada daria nas mesmas condições; só posições de criaturas e detalhes visuais podem variar |
| R3 | **Ordem dos eventos:** o intervalo é dividido nos instantes em que algo muda (estoque enche, comida acaba, turno termina, ameaça chega); nada acontece fora de ordem |
| R4 | **Necessidades das criaturas:** energia e alimentação seguem ciclos de trabalho e descanso; com comida acabando, a produtividade cai como na simulação detalhada; nenhuma criatura morre, foge ou é perdida |
| R5 | **Rotinas e horários:** turnos e restrições de horário dos trabalhadores são respeitados |
| R6 | **Filas de produção:** a ordem e as reservas de ingredientes se mantêm; uma receita nunca consome ingrediente reservado a outra |
| R7 | **Estoques:** a capacidade é respeitada; produção sem espaço pausa (PRD-003), não descarta |
| R8 | **Ameaças:** tratadas conforme MUN-005, com as mesmas garantias |
| R9 | **Atualização do tempo:** o cálculo acontece ao voltar à região da base e também ao salvar, para o save refletir o estado real |
| R10 | **Custo controlado:** calcular horas de jogo leva no máximo uma fração de segundo; se não der, o sistema simplifica a granularidade, nunca o resultado |
| R11 | **Transparência:** ao voltar, um relatório mostra o que foi produzido, consumido e o que aconteceu |
| R12 | **Trabalho fora da base:** tarefas em outras regiões, se existirem, seguem os mesmos requisitos |

- **Implementação:** o salto de tempo de desenvolvimento (`WorldClock.skip_hours`) avança o relógio e entrega o período inteiro aos consumidores com `catch_up`, por segmentos que respeitam os instantes de mudança (TMP-005, ADR 0016).

### TMP-004 · Sem progresso com o jogo fechado
**Estado:** Definido (PA-06)
- **Regra:** o tempo do jogo não avança com o jogo fechado.


### TMP-005 · Nenhum intervalo perdido
**Estado:** Definido (ADR 0016, 02/12/2026)
- **Regra:** todo o tempo que passa no mundo é entregue aos sistemas que dependem dele, uma única vez e em ordem, inclusive em travadas, quedas de FPS e saltos de tempo. O custo por quadro é limitado: o que não cabe num quadro fica guardado e é entregue nos seguintes, nunca descartado. Os passos param nos instantes em que algo muda (um recurso que volta, um efeito que termina). O save guarda o tempo do mundo e o já entregue, e é feito com tudo entregue (R9).
- **Validação:** `tests/unit/core/test_world_clock.gd` e os testes de regeneração de recursos e de Vida, Vigor e Energia.

---

## PER · Persistência

### PER-001 · Salvar identificadores, não nós
**Estado:** Definido · **Origem:** §3.6
- **Regra:** o save guarda identificadores e propriedades. Objetos e cenas são reconstruídos ao carregar. A apresentação visual é reconstruída a partir do estado.

### PER-002 · Formato versionado e migrações
**Estado:** Definido (§3.6 e P-12)
- **Regra:** todo save tem a versão do formato. Ao carregar uma versão antiga, as migrações são aplicadas em sequência até a atual. Saves de versão mais nova que o jogo são recusados com aviso.
- **Validação:** cada versão de formato tem um save de exemplo em `tests/fixtures/saves/` que precisa continuar carregando.
- **Formatos:** 1 (F1) e 2 (F2: personagem, inventário, equipamento, itens no chão, estado da região; relógio com o tempo já entregue; jogador com a região). A migração 1 → 2 preserva tudo o que existia e dá aos módulos novos o começo de uma partida nova, com IDs derivados do conteúdo (determinística).

### PER-003 · Escrita atômica e backups
**Estado:** Definido (P-12)
- **Regra:** o save é escrito num arquivo temporário e só substitui o anterior depois de completo. Três backups rotativos são mantidos.

### PER-004 · Carregamento seguro
**Estado:** Definido (P-12)
- **Regra:** saves não usam `Resource` nem desserializam objetos. Todo dado é validado antes de virar estado. Um save inválido é recusado inteiro, com mensagem clara, e o jogo oferece o backup mais recente.
- **Implementação F1:** sem menu de saves, o carregamento rápido usa sozinho o backup mais recente que passar na validação e avisa o jogador (`save.loaded_backup`). Um save de versão mais nova que o jogo nunca é trocado por um backup. Quando existir o menu de saves, a escolha passa ao jogador.

### PER-005 · Persistência desde a primeira fase
**Estado:** Definido (P-03)
- **Regra:** um sistema com estado só é considerado concluído quando salva e carrega esse estado, com teste de ida e volta.

### PER-006 · Mudanças de dados não invalidam saves
**Estado:** Proposto (revisão da F2, 16/12/2026)
- **Regra:** os números de balanceamento são provisórios e mudam nos dados (PD-05). Ao carregar, o que deixou de bater com as definições atuais por esse motivo é ajustado, nunca recusado: inventário e baú carregam no tamanho atual; pilhas acima do limite são divididas; durabilidade acima do máximo é cortada; um baú sem conteúdo salvo começa vazio; recursos posicionados que saíram da região são ignorados. O que não couber vai para um monte no chão (COL-004): o do inventário na célula do jogador, o de uma estrutura na célula dela. Nada se perde.
- **Recusado continua sendo:** dado malformado, item ou definição inexistente, item com estado sem identificador, identificador repetido (GER-003). Renomear um ID ainda exige migração (PER-002).
- **Validação:** `test_save_adapts_to_changed_limits_without_losing_items`, `test_storage_adapts_to_changed_data_without_losing_items`, `test_load_overflow_falls_on_the_ground_at_the_player`.

---

## DIF · Dificuldade e punições

### DIF-001 · Configurações independentes
**Estado:** Definido (P-26 e PD-08)
- **Regra:** combate, ameaças à base, penalidade por derrota, perda de recursos e recuperação são configurações independentes. Predefinições (**História**, **Equilibrado**, **Desafiador**, **Personalizado**) só preenchem essas configurações. O jogador pode mudá-las durante a partida.

| Configuração | Opções | O que muda |
|---|---|---|
| Combate | Leve, Padrão, Difícil | Dano recebido, agressividade e tempo de reação dos inimigos |
| Ameaças à base | Desligadas, Raras, Padrão, Intensas | Frequência e força (MUN-005) |
| Penalidade por derrota | Leve, Padrão, Severa | Leve: só reaparecer. Padrão: CMB-006. Severa: os itens não equipados ficam no local da derrota |
| Perda de recursos | Nunca, Recuperável | Recuperável: o que fica no local da derrota pode ser recuperado por tempo limitado |
| Recuperação | Normal, Assistida | Assistida: marcador do local da derrota sem prazo e retorno mais rápido |
- **Interações:** CMB-006, MUN-005. As configurações ficam no save da partida.

### DIF-002 · Nenhum conteúdo bloqueado por dificuldade
**Estado:** Definido (orientação da direção sobre PD-08)
- **Regra:** nenhuma configuração mais branda bloqueia conteúdo, final, criatura, estrutura ou conquista. O jogador nunca é obrigado a aceitar uma experiência punitiva para acessar o resto do jogo.

### DIF-003 · Perda permanente só em modo opcional
**Estado:** Definido (P-26)
- **Regra:** perdas permanentes só existem num modo opcional, escolhido ao criar a partida e indicado claramente. Fora dele, o que fica no local da derrota pode ser recuperado.

---

## ACE · Entrada e acessibilidade

### ACE-001 · Teclado, mouse e gamepad
**Estado:** Definido (orientação da direção sobre PD-11)
- **Regra:** toda ação do jogo existe no `InputMap` com pelo menos um atalho de teclado ou mouse e um de gamepad. Nenhum código lê teclas ou botões diretamente; só ações.
- **Exceções:** ações que por natureza existem num só dispositivo (a mira pelo analógico direito; no teclado a mira é o mouse) e ações de desenvolvimento (`debug_*`), que não existem em builds de distribuição. Ficam listadas em `InputActions.DEVICE_SPECIFIC` e `InputActions.DEBUG_ACTIONS`.
- **Validação:** `tests/unit/core/test_input_actions.gd`.

### ACE-002 · Remapeamento persistido
**Estado:** Definido (P-02)
- **Regra:** o jogador pode remapear as ações. O mapeamento fica nas preferências do jogador (fora do save) e é aplicado ao iniciar.

### ACE-003 · Interface navegável por foco
**Estado:** Definido (P-32)
- **Regra:** toda tela pode ser usada sem mouse, com foco visível e ordem de navegação definida.

### ACE-004 · Escala de interface e texto
**Estado:** Definido (P-32)
- **Regra:** a escala da interface e o tamanho do texto são ajustáveis nas preferências, sem quebrar o layout.

### ACE-005 · Informação nunca só por cor
**Estado:** Definido (P-32)
- **Regra:** afinidades, raridades, estados e alertas usam ícone, forma ou texto além da cor.
- **Implementação (F2):** no inventário, a aba e a página ativas têm um marcador no texto e o item pego tem um marcador no canto, além da cor.

### ACE-006 · Conforto visual
**Estado:** Definido (P-32)
- **Regra:** há opções para reduzir ou desligar o tremor de tela e os clarões, e para alternar em vez de segurar ações de pressão contínua.

### ACE-007 · Legendas e contraste
**Estado:** Definido (P-32)
- **Regra:** toda fala tem legenda, e há opção de contraste alto para a interface e os indicadores.

### ACE-008 · Contextos de entrada
**Estado:** Definido (ADR 0017, 02/12/2026)
- **Regra:** a entrada é dividida em contextos (mundo, construção, interface modal). Só as ações do contexto ativo chegam ao jogo; o mesmo botão pode ter papéis diferentes em contextos diferentes, nunca dois papéis no mesmo contexto. Com uma interface modal aberta, nenhum comando chega ao mundo. Fechar um contexto devolve o anterior. Interfaces navegam por foco, com A para confirmar e B para cancelar no gamepad.
- **Inventário (F2):** no contexto modal do inventário, usar é U / X, largar no chão é G / Select e trocar de página (itens e ficha do personagem) é Q e E / LB e RB. A ficha mostra os pontos a investir e um botão por atributo, desativado sem pontos ou com o atributo no máximo (PRG-011).
- **Validação:** `tests/integration/input/`.
