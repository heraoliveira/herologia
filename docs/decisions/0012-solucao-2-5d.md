# 0012 · Solução 2.5D validada no protótipo técnico

- **Estado:** Aceito tecnicamente. A revisão visual da direção é feita pelo checklist `tests/manual/visual_2_5d.md`, sem bloquear o desenvolvimento.
- **Data:** 01/12/2026
- **Relacionado:** PD-10, ADR 0002, VIS-001 a VIS-005, MOV-001

## Contexto
A ADR 0002 definiu os três espaços de coordenadas e valores de partida. A F1 precisava confirmar se eles funcionam juntos: projeção, escala, elevação, rampas, penhascos, ordenação, oclusão, luz e navegação.

## O que foi implementado e verificado
| Tema | Solução | Verificação |
|---|---|---|
| Projeção | 2:1, célula de 32 × 16 px, `TileMapLayer` em `TILE_LAYOUT_DIAMOND_DOWN` deslocado por `-map_to_local(0, 0)` para coincidir com `IsoMath` | Teste de integração compara `IsoMath` e `TileMapLayer` em 81 células |
| Resolução e escala | 640 × 360 com escala inteira (3× em 1080p), filtro *nearest*, `snap_2d_transforms_to_pixel` ligado | Capturas em 1080p sem borrão |
| Elevação | Nível lógico inteiro por célula (`TerrainMap`); o nó do ator fica no ponto de chão e o nó `Visual` sobe 16 px por nível | Testes de altura; personagem e criatura sobem a rampa |
| Rampas | Altura contínua interpolada ao longo do eixo da rampa; rampa de 2 células por nível (com 1 célula a inclinação fica de perfil na projeção 2:1 e some) | Testes de rampa; capturas |
| Penhascos | Bordas entre níveis diferentes viram segmentos de colisão (os mesmos dos dois lados) e obstáculos da navegação; a rampa abre a passagem | Testes de bordas e de rota que passa pela rampa |
| Ordenação | Y-sort pelo ponto de chão; terreno elevado ordenado célula a célula pelo próprio `TileMapLayer`; estruturas pelo centro da área ocupada | Capturas: atrás e na frente da cabana, da árvore e do penhasco |
| Oclusão | `OcclusionFader`: o objeto fica translúcido quando um ator está atrás dele e dentro do desenho | Capturas com cabana e árvore translúcidas |
| Movimento | Mesma velocidade no chão em qualquer direção: o vertical na tela é a metade do horizontal (MOV-001) | Teste de conversão |
| Navegação | Malha montada a partir do terreno, dos penhascos e das estruturas (`NavigationBuilder`), refeita quando a ocupação muda | Testes e captura da criatura chegando ao platô |

## Decisão
Os valores de partida da ADR 0002 ficam confirmados: projeção, tile, resolução, 16 px por nível, rampas de 2 células por nível, ordenação pelo ponto de chão com oclusão por transparência.

## Limitações conhecidas
- O terreno elevado só é desenhado nas faces visíveis (frente); pelas costas, o platô se distingue pela cor do topo. Arte definitiva pode reforçar a borda.
- Estruturas muito altas ou com partes que atravessam vários níveis ainda não foram testadas; quando aparecerem (F6), podem precisar ser divididas em partes ordenadas separadamente.
- A escolha da célula pelo mouse testa do nível mais alto para o mais baixo; com mais de dois níveis empilhados, a mesma regra vale, mas ainda não foi testada.

## Consequências
- Arte nova segue a escala do protótipo: personagem com cerca de 28 px de altura, tile de 32 × 16, blocos de nível com 16 px de face.
- A ferramenta de captura (`-- --capture=PASTA`) gera as imagens de revisão de cada mudança visual.
