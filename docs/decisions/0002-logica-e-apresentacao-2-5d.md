# 0002 · Lógica 2D, apresentação 2.5D e espaços de coordenadas

- **Estado:** Aceito. Valores numéricos a validar no protótipo (PD-10).
- **Data:** 30/11/2026
- **Relacionado:** GER-001, VIS-001 a VIS-005, PA-02, PA-03, §1.1, §2.1, §3.3 e §3.5

## Contexto
A especificação pede lógica 2D com apresentação 2.5D independente: posição lógica, altura, ocupação e ordenação visual separadas. Também pede uma grade de construção independente da grade visual. Falta definir como isso se encaixa na física e na navegação do Godot, que trabalham no espaço 2D dos nós.

## Alternativas
1. **Simular tudo num plano cartesiano próprio e projetar na tela:** separação total, mas exige reescrever física e navegação, ou manter dois mundos sincronizados.
2. **Usar o plano projetado dos nós para física e navegação, com célula lógica e elevação como dados à parte:** aproveita `CharacterBody2D`, `NavigationRegion2D` e `TileMapLayer` como a engine espera.
3. **Usar só o `TileMapLayer` como fonte da verdade da ocupação:** simples, mas impede estruturas de várias células, rotação e decoração sem colisão, como a própria especificação alerta.

## Decisão
Opção 2. Três espaços: **célula lógica** (`Vector2i`), **ponto de chão** (posição do nó, usada por física e navegação) e **deslocamento visual** (filhos visuais do nó, incluindo a elevação). A elevação é um inteiro de nível lógico. A ocupação da construção vive numa grade própria (opção 3 descartada).

Valores de partida: projeção 2:1, losango de 32 × 16 px, 16 px de deslocamento por nível de elevação, resolução-base 640 × 360 com escala inteira e filtro *nearest*.

## Justificativa
Mantém a separação exigida pela especificação (a física nunca olha o sprite e as regras olham a célula) sem lutar contra a engine. A conversão entre célula e ponto fica num lugar só (`IsoMath`), testável sem cena.

## Consequências
- Toda entidade do mundo tem um nó raiz no ponto de chão e filhos visuais deslocados.
- `IsoMath` precisa concordar com `TileMapLayer.map_to_local` no layout escolhido; um teste de integração na Fase 1 confirma.
- Regras de ordenação para estruturas altas ficam para o protótipo e geram um ADR próprio.
