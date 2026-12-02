# 0014 · Arte procedural gerada por código

- **Estado:** Aceito
- **Data:** 01/12/2026
- **Relacionado:** [ARTE.md](../ARTE.md), ADR 0012, decisão da direção de 01/12/2026

## Contexto
A direção recusou a arte provisória da F1 como visual do jogo e decidiu que toda a arte será gerada por código, de forma procedural, com acabamento alto e direção artística dela: terrenos, vegetação, construções, iluminação e efeitos. A perspectiva isométrica continua.

## Alternativas
1. **Tudo gerado em tempo de execução:** máxima variação, mas cada sprite seria desenhado pixel a pixel em GDScript ao carregar, lento e difícil de revisar.
2. **Tudo gerado antes, por ferramentas, em arquivos de imagem:** fácil de revisar e sem custo no jogo, mas o chão de cada região teria de ser pintado inteiro com antecedência.
3. **Misto:** objetos (vegetação, construções, objetos, personagens) gerados por ferramentas em Python em folhas de sprites versionadas; o chão desenhado em tempo de execução por um shader procedural a partir do mapa de materiais da região.

## Decisão
Opção 3.
- **Ferramentas:** `tools/art/` em Python 3 com Pillow e NumPy (só no desenvolvimento; o jogo não depende delas). Cada gerador é determinístico (semente fixa) e as regras de estilo ficam num módulo comum (`tools/art/style.py`: paleta, direção da luz, contorno).
- **Saída:** `assets/generated/`, versionada, com variações por objeto. Os arquivos gerados não são editados à mão: muda-se o gerador e gera-se de novo.
- **Chão:** shader de terreno que lê, por célula, o material do `TerrainMap` (uma textura pequena) e desenha a grama, a terra e a pedra com ruído no espaço do mundo, sem grade aparente, quantizado na paleta.

## Justificativa
Objetos ganham acabamento cuidadoso, revisável numa folha de imagens antes de entrar no jogo. O chão, que depende do desenho de cada região, sai contínuo e sem emendas de tile, e se adapta a qualquer região sem pintar nada à mão.

## Consequências
- NumPy passa a ser dependência das ferramentas de arte (não do jogo).
- A arte provisória de `assets/prototype/` é substituída aos poucos; o que não tiver versão nova continua lá até ser trocado.
- Cada iteração de arte termina com capturas e com o registro da revisão em ARTE.md.
