# Roadmap

O desenvolvimento é incremental: cada fase deixa o jogo funcionando e compatível com as anteriores. Nenhuma fase é concluída com incompatibilidades conhecidas (ver "Integração entre fases" em [TESTES.md](TESTES.md)).

**Revisão de 01/12/2026.** A ordem anterior era uma lista de sistemas, em que a sobrevivência só chegava na Fase 9. Ela foi reorganizada em **cinco estágios**, cada um com uma pergunta que precisa ser respondida antes do próximo:

| Estágio | Pergunta que responde | Fases |
|---|---|---|
| **A · Protótipo técnico** | A base técnica 2.5D (profundidade, luz, grade, navegação, save, entrada) funciona? | F1 (concluída em 01/12/2026) |
| **B · Protótipo de gameplay** | O loop central é divertido numa região pequena, com todos os pilares presentes em forma simples? | F2, F3 |
| **C · Primeira versão jogável** | Os sistemas aguentam profundidade e se integram em duas regiões, com o Ato I completo? | F4 a F9 |
| **D · Expansão de conteúdo** | O universo cresce por arcos (regiões, tradições, atos) sem reestruturar o jogo? | F10 em diante, por arco |
| **E · Polimento e lançamento** | O jogo está pronto para o público? | F-final |

Orientações da direção que a ordem respeita (Definido):
- O protótipo 2.5D acontece cedo (F1).
- A construção é prototipada já na primeira fase (grade e rotação na F1; construção simples real na F3).
- ~~A sobrevivência está no plano desde o protótipo de gameplay (F2)~~: retirada do jogo em 02/12/2026 (SOB-001 e SOB-002 revogadas).
- O salvamento faz parte da arquitetura desde a F1, e cada fase salva o próprio estado.
- A navegação das criaturas é validada (F1, F3, F5) antes do sistema de trabalhadores (F7).
- A arquitetura de dados (definições genéricas de afinidade, família, origem e capacidades) existe antes dos sistemas que dependem dela.

Mudanças de ordem em relação à versão anterior, e por quê:
- **Sobrevivência:** chegou a subir da Fase 9 para a F2 na revisão de 01/12/2026; em 02/12/2026 a direção a retirou do jogo.
- **Combate e criaturas ganham uma versão mínima no protótipo de gameplay (F3):** o loop não pode ser avaliado sem eles.
- **Afinidades começam genéricas (F3) e a taxonomia é decidida antes do balanceamento (F5):** corrige a dependência entre o combate e a definição de elementos (PD-04).
- **Dificuldade e ameaças ficam juntas (F9), dentro da primeira versão:** as configurações de dificuldade afetam vários sistemas e precisam existir antes da primeira versão ser testada por outras pessoas.

As decisões ainda pendentes que bloqueiam fases aparecem em "Bloqueios" em cada fase. Todas as fases seguem o critério geral de "Quando uma funcionalidade está validada" em [TESTES.md](TESTES.md); abaixo estão os critérios específicos.

---

## Fase 0 · Fundação documental e técnica (concluída)

- **Entregue:** documentação em `docs/`, `AGENTS.md`, `project.godot`, `.gitignore`, `IsoMath` com testes e scripts de apoio.
- **Pendente desta fase:** nenhuma (a primeira execução dos testes foi feita na F1).

---

## Estágio A · Protótipo técnico

### F1 · Protótipo técnico 2.5D e núcleo (concluída em 01/12/2026)
- **Resultado:** núcleo, entrada com gamepad, grade de construção com rotação e recusa, terreno com dois níveis e rampa, penhascos, ordenação e oclusão, luz e sombra, dia e noite, criatura navegando pela rampa, save e load, ferramenta de captura e medição. 84 testes automatizados passando. Renderizador decidido (ADR 0011) e solução 2.5D validada (ADR 0012).
- **Teste manual da direção (01/12/2026):** movimento, mira, criatura, construção e save aprovados. Correções feitas em seguida: carregar no F4 (no editor, o F9 também pausava o jogo); arte das quatro rotações; modo remover no modo de construção (X ou Y); painel de passar o tempo de 1 a 48 horas (T); a criatura mandada para longe espera lá em vez de voltar na hora.
- **Arte (Definido pela direção em 02/12/2026):** a direção de arte está definida (`docs/ARTE.md`) e a primeira rodada procedural virou a base visual. A partir daqui, cada fase gera pelos geradores de `tools/art/` a arte do que entrega (personagem e criatura na F2 e F3, recursos na F2, e assim por diante). Rodadas só de refinamento ficam para o fim do estágio B, antes de avaliar o loop, e para o polimento do estágio E.
- **Revisão visual (02/12/2026):** aprovada pela direção para o estado atual do projeto (`tests/manual/visual_2_5d.md`). O teste físico com gamepad não foi realizado, por decisão da direção: não conta como aprovado nem como falha e não bloqueia a F2.
- **Ficou para depois, sem bloquear a F2:** medição numa máquina modesta (adiada para o estágio E por decisão da direção); tela de remapeamento (a lógica existe e está testada; a interface entra com as opções de acessibilidade na F9).
- **Objetivo:** validar a integração entre movimentação, profundidade, iluminação, construção, navegação, entrada e salvamento, e criar o núcleo que todas as fases usam.
- **Funcionalidades:**
  - Instalar o GUT e rodar a suíte existente.
  - Núcleo: `EventBus`, `WorldClock` com ticks e pausa, `DataRegistry` com validação, `SaveStore` com escrita atômica, backups e versão de formato, `GameSession`.
  - Entrada: todas as ações no `InputMap` com teclado e mouse e gamepad (ACE-001), mira por mouse e analógico, remapeamento salvo.
  - Cena de teste: terreno com dois níveis de elevação, personagem em 8 direções e câmera, árvore e construção com oclusão, uma luz dinâmica com sombras, ciclo de dia e noite simples.
  - Grade de construção mínima: um objeto posicionado, girado e recusado em célula ocupada.
  - Uma criatura que navega até um ponto e contorna o objeto posicionado (navegação atualizada pela ocupação).
  - Salvar e carregar a posição do personagem e o objeto posicionado.
  - Comparação de renderizadores (protocolo em TESTES.md, seção 12).
- **Dependências:** F0.
- **Critérios de conclusão:**
  - Checklists de ordenação, oclusão, iluminação e escala aprovados pela direção.
  - PD-09 (renderizador) e PD-10 (escala, elevação e ordenação) decididos e registrados em ADR.
  - Premissas de projeção e coordenadas confirmadas ou corrigidas no design e em REGRAS.md.
- **Testes:** `IsoMath` contra `TileMapLayer.map_to_local`; save de ida e volta; registro recusa ID duplicado; grade recusa célula ocupada e gira a área; relógio pausa; toda ação tem binding de teclado e de gamepad.
- **Integrações:** save com grade e personagem; navegação com ocupação da grade; entrada com movimento e construção.
- **Riscos:** ordenação de sprites com elevação (alto); iluminação borrando a pixel art (médio).

---

## Estágio B · Protótipo de gameplay

### F2 · Personagem, inventário e coleta
- **Objetivo:** o personagem vive no mundo: tem atributos, carrega coisas e coleta.
- **Preparação feita em 02/12/2026 (branch `f2-preparacao`):** relógio que nunca perde tempo (TMP-005, ADR 0016); validação de dados em duas etapas (GER-007); região do protótipo em dados (MUN-009, ADR 0018); atributos, derivados, recursos e modificadores especificados e implementados no domínio (PRG-007 a PRG-011, CMB-008); inventário, equipamento e durabilidade (INV-001 a INV-005, INV-007); coleta com excedente no chão (COL-001 a COL-007); contextos de entrada e interface do inventário por foco (ACE-008, ADR 0017); save no formato 2 com migração do formato 1. 154 testes automatizados passando (22 arquivos).
- **Implementado na F2 (15/12/2026, branch `f2`):** consumíveis com efeito (INV-008, proposta P-35) e arbustos de frutinhas e hortelã; baú com armazenamento, interface de troca com a mochila e retirada que joga o conteúdo no chão (INV-009, proposta P-36); ficha do personagem no inventário, com investimento de pontos por gamepad (PRG-011; os pontos vêm dos níveis da F8, e a tecla P dá pontos em builds de desenvolvimento); arte procedural do personagem em camadas e da criatura, em 8 direções com caminhada; correção das rotações da caixa e do muro baixo. 170 testes automatizados passando (24 arquivos).
- **Falta para concluir a F2:** a sessão de teste manual da direção (`tests/manual/f2_gameplay.md`) e a decisão sobre P-35 e P-36.
- **Funcionalidades:** atributos e derivados; Vida, Vigor e Energia; inventário com espaços e pilhas; equipamento; baú; durabilidade; coleta com ferramenta e regeneração pelo relógio; interface de inventário navegável por gamepad. (Fome e cansaço saíram do escopo em 02/12/2026.)
- **Dependências:** F1.
- **Critérios de conclusão:** INV-001 a INV-005, INV-007 a INV-009, CMB-002, CMB-008, COL-001 a COL-007, PRG-007 a PRG-011 e ACE-008 testados; tudo salva e carrega, e saves da F1 continuam carregando. INV-006 (itens de missão) passou para a F3, junto do sistema de missões.
- **Testes:** empilhamento, transbordo e transferência sem perda nem duplicação; atributos derivados; regeneração por tempo.
- **Riscos:** baixo. Atenção para a interface não calcular regras.

### F3 · Protótipo do loop
- **Objetivo:** jogar o loop completo numa região pequena e decidir se ele é divertido.
- **Funcionalidades:**
  - Construção simples real: 3 a 5 estruturas (fogueira, cama, baú, bancada, cerca) com obra por etapas e demolição.
  - Combate básico: ataque, esquiva e uma habilidade, com **estrutura genérica de afinidades** em dados (CMB-007).
  - Uma ou duas espécies vinculáveis e uma criatura companheira que segue e luta.
  - Vida, Vigor, Energia e modificadores saem de `CharacterStats` para componentes compartilhados (CMB-003), quando a criatura e os inimigos precisarem deles; as distâncias da criatura companheira (CRI-011) passam para dados.
  - Sistema mínimo de missões, com 2 ou 3 objetivos de tutorial.
  - Região de protótipo (P-31).
- **Implementado (16/12/2026, branch `f3`):** obras com entrega de materiais, tempo pelo relógio, revalidação, cancelar e demolir com devolução (CON-005 a CON-010); fogueira, cama, baú, bancada e cerca com arte procedural; componentes compartilhados (CMB-003); combate com ataque da arma, giro com Energia e recarga, esquiva com invulnerabilidade, afinidades em dados e acerto pela forma lógica (CMB-001, CMB-004, CMB-007, CMB-010); derrota do jogador com ponto de descanso (CMB-006); três espécies (raposa-brasa, lebre-musgo, eriçado), selvagens por ponto de surgimento com temperamento (CMB-009), vínculo com corda (CRI-012), companheiras que lutam e descansam (CRI-013), distâncias e comando da companheira em dados e no save (CRI-011); fabricação na bancada (PRD-004); três missões de tutorial por eventos com itens de missão (MUN-010, INV-006); save no formato 3 com migração. Decisões novas são propostas (P-37 a P-44).
- **Falta para concluir a F3:** a sessão de teste manual de 30 a 60 minutos (TESTES.md, seção 13), feita pela direção com os testes manuais das outras fases, e a decisão sobre as propostas P-35 a P-44.
- **Dependências:** F2.
- **Critérios de conclusão:** INV-006 (itens de missão em aba própria) implementado e testado com o sistema mínimo de missões; sessão de teste de 30 a 60 minutos feita por pelo menos uma pessoa que não implementou, com o roteiro de TESTES.md, seção 13; resultado registrado e decisão de seguir, ajustar ou reprojetar.
- **Testes:** recusa de posicionamento por motivo; obra e devolução de materiais; captura com teto; missão avança por evento; save de uma partida completa do protótipo.
- **Integrações:** coleta → inventário → construção; combate → captura; tudo → save.
- **Riscos:** o loop não engajar. É exatamente o que este estágio existe para descobrir cedo.

---

## Estágio C · Primeira versão jogável

Meta do estágio: **duas regiões conectadas** e o **Ato I** completo, com todos os pilares em profundidade.

### F4 · Combate completo
- **Funcionalidades:** ataques carregados, bloqueio, habilidades com recarga, efeitos de status, derrota e reaparecimento, inimigos com comportamentos distintos.
- **Dependências:** F3.
- **Critérios de conclusão:** CMB-001 a CMB-007 testados; primeira rodada de parâmetros provisórios anotada (PD-05).
- **Riscos:** sensação de controle; resolver com testes manuais frequentes, inclusive com gamepad.

### F5 · Criaturas completas
- **Funcionalidades:** espécies em dados com família, origem e capacidades; vínculo com condições, falha e fuga; equipe ativa (experimento de 2 a 4); afinidade; criatura exausta.
- **Dependências:** F4.
- **Bloqueios:** PD-06 decidido com base nos testes desta fase (a taxonomia foi aprovada; as listas em dados podem ser ajustadas).
- **Critérios de conclusão:** CRI-001 a CRI-009 testados; teste de desempenho com 30 criaturas na cena dentro do orçamento da F1.
- **Riscos:** muitas criaturas simultâneas (alto).

### F6 · Construção completa
- **Funcionalidades:** todos os componentes da grade e das obras, prévia com motivo de recusa, rotação, estruturas grandes e de várias partes, reparo, estágio de base Refúgio (P-24).
- **Dependências:** F3 (construção simples), F5 (criaturas como trabalhadores de obra, opcionalmente).
- **Critérios de conclusão:** CON-001 a CON-008 testados; base salva e carrega com orientação e estados; navegação atualizada quando a ocupação muda.
- **Riscos:** estruturas grandes na ordenação visual.

### F7 · Administração da base
- **Funcionalidades:** trabalhadores com fila de prioridades e necessidades, produção por receitas, armazenamento, agricultura, alimentação, base funcionando com o jogador longe.
- **Dependências:** F5 e F6.
- **Bloqueios:** nenhum. Requisitos da base à distância (P-27) e técnica por segmentos (ADR 0006) aprovados.
- **Critérios de conclusão:** TRB-001 a TRB-004, PRD-001 a PRD-003 e TMP-003 testados; teste de desempenho com 30 criaturas e 15 estruturas; relatório de retorno funcionando.
- **Testes:** equivalência entre simulação detalhada e à distância, para cada requisito de P-27.
- **Riscos:** IA de trabalhadores e congestionamento de rotas (alto).

### F8 · Progressão e conhecimento
- **Funcionalidades:** talentos (incluindo os de base), especializações combináveis, pesquisa e o diário de conhecimento (P-29).
- **Dependências:** F4 a F7 (os talentos modificam esses sistemas).
- **Critérios de conclusão:** PRG-001 a PRG-004 testados; modificadores aplicados sem dependência direta entre módulos.

### F9 · Dificuldade, ameaças e conteúdo do Ato I
- **Funcionalidades:** configurações de dificuldade (P-26), ameaças à base (P-25), clima e eventos regionais, segunda região, conteúdo narrativo do Ato I, missões e diálogos, menus, opções de acessibilidade completas.
- **Dependências:** F4 a F8.
- **Bloqueios:** decisões narrativas ainda abertas que afetarem o Ato I (NP-03 a NP-05). O conteúdo narrativo entra em `data/`, no próprio repositório (ADR 0015).
- **Critérios de conclusão:** DIF-001 a DIF-003, MUN-005 a MUN-007 e ACE-001 a ACE-006 testados; jogar do início ao fim do Ato I em cada predefinição de dificuldade; saves das fases anteriores carregam.
- **Riscos:** volume de conteúdo; produzir a segunda região é a maior parte do trabalho.

**Marco do estágio:** a primeira versão jogável, testada por pessoas de fora, com relatório de problemas e de desempenho.

---

## Estágio D · Expansão de conteúdo

Organizada por **arcos**, não por sistemas. Cada arco é um ciclo completo e fechado: uma tradição ou parte de um ato, suas regiões, espécies, recursos, missões e música.

| Arco (proposto) | Conteúdo | Depende de |
|---|---|---|
| Ato II, primeira tradição além da grega (egípcia, N-13) | Regiões, espécies, missões; contato com a pluralidade divina | Primeira versão |
| Criação de criaturas (P-28) | Criadouro, filhotes, herança | F7 |
| Novas tradições do Ato II | Um arco por tradição | Arco anterior; consultoria para tradições vivas |
| Ato III | Ruínas da antiga ordem, conhecimento, revelação | Diário de conhecimento; arcos do Ato II |
| Ato IV e epílogo | Confronto final e o mundo depois | Ato III |

- **Critério de conclusão de cada arco:** conteúdo jogável do início ao fim do arco; saves de antes do arco continuam carregando e chegam ao novo conteúdo; regras novas em REGRAS.md; testes de desempenho com o mundo maior.
- **Risco:** reestruturar sistemas a cada arco. Por isso as regiões são unidades independentes de dados (P-31) e as afinidades, famílias e capacidades são dados.

---

## Estágio E · Polimento e lançamento

- **Funcionalidades:** balanceamento geral, otimização, endurecimento do save (todas as migrações), localização, revisão de acessibilidade, builds de distribuição.
- **Bloqueios:** PD-13 (plataforma de distribuição).
- **Hardware mais fraco:** até aqui o alvo é a máquina de desenvolvimento (decisão da direção, 01/12/2026). Neste estágio entram a medição em hardware modesto (ADR 0011) e as opções gráficas que ela pedir.
- **Critérios de conclusão:** saves de todas as versões anteriores carregam; metas de desempenho cumpridas; nenhuma regra Proposta ou Premissa sem decisão; exportação conferida sem `privado/` nem `docs/`.

---

## Riscos gerais

- **Acoplamento crescente da base:** revisar o grafo de dependências de [ARQUITETURA.md](ARQUITETURA.md) ao fim de cada fase.
- **Save desatualizado:** um módulo novo sem save não fecha a fase (PER-005).
- **Documentação divergente:** toda mudança de regra atualiza o documento de design e REGRAS.md juntos.
- **Decisões pendentes bloqueando fases:** cada fase lista seus bloqueios. Vale resolver a decisão antes de a fase começar, não no meio dela.
