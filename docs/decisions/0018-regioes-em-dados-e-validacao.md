# 0018 · Regiões em dados e validação de definições em duas etapas

- **Estado:** Aceito
- **Data:** 02/12/2026
- **Relacionado:** MUN-009, GER-003, GER-007, ADR 0004

## Contexto
A região do protótipo era montada em código (`PrototypeRegion`), com listas de coordenadas. A F2 traz recursos posicionados, regeneração e estado persistido, e MUN-009 pede regiões em dados próprios, carregáveis de forma independente. Ao mesmo tempo, definições passam a referenciar umas às outras (recurso → item, região → recurso e estrutura, partida nova → região e itens), e a validação da F1 só conferia cada definição sozinha.

## Alternativas
1. **Região como cena do Godot (`.tscn` com nós):** visual, mas mistura dado e apresentação e é difícil de validar e versionar.
2. **Região como `Resource` com sub-recursos (áreas, rampas, objetos, recursos, estruturas):** segue a ADR 0004, entra no `DataRegistry`, é validada e lida sem cena.
3. **Validação de referências no `DataRegistry`, tipo por tipo:** centraliza, mas cresce a cada tipo novo.
4. **Cada definição declara as próprias referências:** `validate_references(registry)` em cada classe, chamado depois de carregar tudo.

## Decisão
Opções 2 e 4.
- `RegionDefinition` (dados estáticos) + `RegionBuilder` (monta o terreno de forma determinística) + `RegionState` (o que muda em jogo, salvo).
- Etapa 1: `validate()` de cada definição, ao registrar (formato, campos, limites, coerência interna). Etapa 2: `resolve_references()` chama `validate_references(registry)` de todas, depois do carregamento. Definições com referência quebrada saem do registro, em cascata, com mensagem que diz arquivo, ID, campo e referência.

## Justificativa
Dados de região ficam editáveis sem tocar em script, e a validação cresce junto com cada tipo novo, sem um `DataRegistry` cheio de casos especiais.

## Consequências
- `PrototypeRegion` saiu; a região do protótipo está em `data/regions/prototype.tres`. Um teste de regressão compara o terreno, os penhascos e os arbustos com somas tiradas da versão em código.
- Uma região por partida na F2; várias regiões (e transições) entram quando o jogo tiver a segunda região, sem mudar o formato da definição.
