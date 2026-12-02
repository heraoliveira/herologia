# 0001 · Stack e versões

- **Estado:** Aceito. Renderizador a validar no protótipo (PD-09).
- **Data:** 30/11/2026
- **Relacionado:** PA-01, §1, §4 e §8 do documento de design

## Contexto
A especificação define Godot 4, GDScript e GUT, sem fixar versões. Versões soltas fazem o projeto abrir diferente em cada máquina e quebram addons.

## Alternativas
1. **Godot 4.7.x (estável em 30/11/2026, 4.7.2):** versão estável atual, com dicionários tipados, `TileMapLayer` e as melhorias de 2D das versões 4.3 a 4.7.
2. **Uma versão anterior (4.5 ou 4.6):** sem vantagem para um projeto novo.
3. **Versão de desenvolvimento (4.8 dev):** instável demais para a base do projeto.

Renderizador:
1. **Forward+:** padrão, mais folga para luzes 2D e shaders; exige Vulkan, Direct3D 12 ou Metal.
2. **Compatibility:** roda em hardware mais antigo (OpenGL 3.3), com menos recursos.

## Decisão
Godot **4.7.x estável**, GDScript com tipagem estática, **GUT 9.6.x**, renderizador **Forward+**. Atualizações de versão menor (4.7.x → 4.7.y) entram sem ADR; mudança para 4.8 ou acima exige um novo ADR.

## Justificativa
O jogo é para PC e depende de iluminação dinâmica 2D, o ponto em que o Forward+ tem mais margem. A troca para Compatibility é uma configuração do projeto e pode ser feita depois do teste de desempenho, sem mudar código.

## Consequências
- `project.godot` declara a versão 4.7 e o Forward+.
- O README informa as versões exatas.
- A Fase 1 mede o custo das luzes e confirma ou troca o renderizador.
