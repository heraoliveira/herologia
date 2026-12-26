# Direção de arte

Guia de estilo visual do Herologia. Toda a arte do jogo é **gerada por código, de forma procedural**, com direção artística da direção do projeto (decisão de 01/12/2026). O processo técnico está na [ADR 0014](decisions/0014-arte-procedural.md).

## 1. Objetivo

Pixel art detalhada e estilizada, em **perspectiva isométrica** (definida no design), com o acabamento de jogos de pixel art de alto nível vistos de cima: vegetação densa e volumosa, construções com personalidade, chão orgânico sem grade aparente e cores saturadas e quentes. As referências visuais da direção não são versionadas (são de terceiros); este documento descreve, com palavras, o que tirar delas.

O algoritmo não basta: cada elemento passa por estas etapas de acabamento, nesta ordem de prioridade.

1. **Silhuetas cuidadosamente desenhadas.** Cada objeto se reconhece só pela forma. Nada de formas geométricas cruas (caixas, elipses perfeitas).
2. **Texturas com intenção artística.** Ruído só como ponto de partida; a textura descreve o material (fibras de palha, tábuas, casca, tufos de grama).
3. **Vegetação com volumes bem definidos.** Copas e arbustos feitos de aglomerados (tufos) com topo iluminado e base escura, não de pixels aleatórios.
4. **Iluminação e sombras integradas ao desenho.** Luz pintada no próprio sprite e sombras projetadas no chão. A iluminação dinâmica é refinada depois (não é prioridade inicial).
5. **Objetos com personalidade.** Detalhes que contam algo: desgaste, amarrações, objetos de uso ao redor das construções.

## 2. Regras fixas

| Regra | Valor |
|---|---|
| Resolução-base | 640 × 360, escala inteira, filtro *nearest* (ADR 0012) |
| Projeção | Isométrica 2:1, célula de 32 × 16 px (ADR 0012) |
| Direção da luz pintada | Do alto, à esquerda (noroeste da tela). Faces e tufos voltados para lá ficam mais claros |
| Sombras projetadas | Para baixo e à direita, no chão, escuras e de borda suave em degraus (sem gradiente liso) |
| Contorno | 1 px, na cor mais escura do próprio material (nunca preto puro); interrompido do lado da luz em objetos grandes |
| Cores | Paleta controlada por material, com deslocamento de matiz: sombras puxam para o azul e o verde-azulado, luzes para o amarelo e o laranja |
| Dither | Só em transições grandes (céu, água, chão entre materiais), nunca em objetos pequenos |
| Escala | Personagem com cerca de 28 px de altura; árvores adultas de 2 a 4 vezes a altura do personagem; casas com porta na altura do personagem |
| Densidade | Mundo cheio: tufos, flores, pedrinhas e folhas espalhados com critério; nenhuma área de cor chapada grande |

## 3. Por elemento

| Elemento | Direção |
|---|---|
| Chão | Grama em manchas de dois ou três tons, tufos com topo claro e pé escuro, detalhes miúdos (flores, pedrinhas, folhas). Sem grade de losangos aparente. Caminhos de terra com borda orgânica e franja de grama |
| Árvores | Copa de vários aglomerados sobrepostos, com volume; tronco com raízes; sombra grande no chão. Variações de tamanho, forma e tom |
| Arbustos e flores | Volumes pequenos com o mesmo princípio das copas; flores em pontos de cor saturada |
| Personagem e criaturas | Montados em volumes (esferas em cadeia) e projetados na câmera do jogo, em 8 direções e 4 quadros de caminhada. O personagem tem cerca de 30 px de altura e é feito em camadas de aparência (pele, cabelo, roupa, calça, botas, couro), para a criação de personagem variar sem mudar o gerador. Bordas internas escuras separam braços e pernas do tronco; um acento de cor (gola) dá identidade |
| Construções | Telhado de palha ou madeira com textura de fibras, paredes de tábuas com luz por tábua, estacas, portas e janelas, amarrações, objetos de uso ao redor |
| Penhascos e rochas | Faces de pedra em blocos com fissuras, topo com franja de grama caindo pela borda |
| Iluminação e efeitos | Fase posterior: brilho de luzes e magias, partículas, água, atmosfera |

## 4. Processo de revisão

Cada iteração gera capturas com a ferramenta de captura (`tests/results/`) e uma folha de assets. A direção aprova, pede ajustes ou recusa; a decisão fica registrada no histórico da seção 5.

## 5. Histórico de iterações

| Data | Iteração | Resultado |
|---|---|---|
| 01/12/2026 | Arte provisória da F1 | Recusada como visual do jogo: muito simples, distante das referências. Mantida só como base técnica |
| 01/12/2026 | Iteração 1 da arte procedural (ADR 0014) | Chão por shader (grama em manchas e tufos, terra, pedra, platô clareado com aresta de luz, sombra do terreno alto), rocha em pedras irregulares, árvores largas, pinheiros e arbustos com sombra, cabana, caixa e mureta montadas em 3D isométrico. Em uso como base visual: a revisão visual de 02/12/2026 aprovou o protótipo para o estado atual (checklist `tests/manual/visual_2_5d.md`), sem aprovação artística específica desta iteração. Personagem e criatura ainda são os provisórios |
| 02/12/2026 | Recursos, monte no chão e ícones (preparação da F2) | `tools/art/gen_props.py`: rochas e galhos (disponível e coletado), saco de itens no chão e ícones de 16 × 16. Seguem as regras da seção 2; aguardam a direção |
| 15/12/2026 | Personagem, criatura, consumíveis e baú (F2) | `tools/art/gen_characters.py`: personagem em camadas e raposinha companheira, 8 direções × 4 quadros; `gen_props.py`: arbustos de frutinhas e de hortelã (disponível e coletado) e seus ícones; `gen_buildings.py`: baú com ferragens e fechadura. Corrigido um defeito anterior: a caixa e a mureta tinham só as faces visíveis na rotação 0 e apareciam abertas nas outras três. A arte provisória do personagem e da criatura saiu do projeto. Aguardam a direção |
| 16/12/2026 | Estruturas, espécies e ícones da F3 | `gen_buildings.py`: fogueira (com chama e luz no jogo), cama, bancada e cerca, nas quatro rotações; `gen_characters.py`: lebre-musgo e eriçado, além da raposa-brasa (antiga "criatura"); `gen_props.py`: ícones de bandagem, corda de vínculo, clava, couro cru e tufo estranho. Obras não prontas aparecem translúcidas. Aguardam a direção |
