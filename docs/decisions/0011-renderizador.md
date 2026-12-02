# 0011 · Renderizador: Forward+ como padrão, Compatibility como alternativa testada

- **Estado:** Aceito
- **Data:** 01/12/2026
- **Relacionado:** PD-09, ADR 0001, protocolo em `docs/TESTES.md` (seção 12)

## Contexto
A ADR 0001 adotou Forward+ como premissa, a confirmar no protótipo técnico. A F1 mediu os dois renderizadores com a cena do protótipo: terreno com dois níveis, 31 criaturas animadas com navegação, partículas, ciclo de dia e noite, estruturas com oclusores e 1, 8 e 24 luzes com sombra.

## Medição (01/12/2026)
Máquina de desenvolvimento: NVIDIA GeForce RTX 3060 Ti, janela de 1920 × 1080 (resolução interna 640 × 360), V-Sync desligado só para a medição, 12 s por etapa depois de 3 s de aquecimento. Arquivos: `tests/results/benchmark_*.json` (fora do Git).

| Renderizador | Luzes | Média (ms) | P95 (ms) | Memória de vídeo (MB) |
|---|---|---|---|---|
| Forward+ (Vulkan) | 1 | 0,38 | 0,53 | 46 |
| Forward+ (Vulkan) | 8 | 0,41 | 0,56 | 46 |
| Forward+ (Vulkan) | 24 | 0,49 | 0,68 | 46 |
| Compatibility (OpenGL 3) | 1 | 0,71 | 1,03 | 22 |
| Compatibility (OpenGL 3) | 8 | 0,97 | 1,43 | 22 |
| Compatibility (OpenGL 3) | 24 | 1,52 | 2,00 | 22 |

**Visual:** as capturas dos 13 cenários do protótipo nos dois renderizadores são equivalentes: pixel art nítida, sombras 2D, luz do poste, partículas, oclusão e cor ambiente sem diferença perceptível. A integração (criatura subindo pela rampa, save e load) deu o mesmo resultado nos dois.

## Decisão
**Forward+** continua sendo o renderizador padrão. **Compatibility** fica como alternativa testada: o jogo não pode depender de nenhum recurso exclusivo do Forward+, e a cena do protótipo deve continuar funcionando nos dois.

## Justificativa
- Forward+ é de 2 a 3 vezes mais rápido nesta máquina e perde menos desempenho com o aumento de luzes (de 1 para 24 luzes: +29% contra +114%). É o caso de uso que mais cresce no jogo (bases à noite, habilidades com luz).
- Compatibility usa metade da memória de vídeo e roda em hardware sem Vulkan. Mantê-lo funcionando é barato agora e abre a porta para uma opção "gráficos leves" ou para máquinas antigas.

## Pendência
O protocolo pede também uma máquina modesta (placa integrada). Só a máquina de desenvolvimento foi medida. **Decisão da direção (01/12/2026):** o desenvolvimento mira a máquina de desenvolvimento até a direção indicar o contrário; a medição em hardware mais fraco fica para o estágio E (polimento e lançamento). Até lá, o Compatibility continua funcionando para não fechar essa porta.

## Consequências
- `project.godot` continua com `Forward Plus`.
- Shaders e efeitos novos precisam ser conferidos nos dois renderizadores (item do checklist visual).
- `tools/benchmark_renderers.ps1` e o modo de medição do protótipo ficam disponíveis para medir de novo a cada estágio.
