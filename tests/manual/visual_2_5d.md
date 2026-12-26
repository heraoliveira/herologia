# Checklist visual 2.5D (F1)

Revisão visual do protótipo técnico pela direção do projeto (PD-10, ADR 0012). As capturas de referência ficam em `tests/results/capture_*` depois de rodar a ferramenta de captura; para jogar, abra o projeto no Godot e pressione F5.

Marque cada item com ✅ (aprovado), ⚠️ (aceitável por enquanto, com observação) ou ❌ (precisa mudar).

| # | Item | Como ver | Resultado | Observação |
|---|---|---|---|---|
| 1 | Pixel art nítida em 1080p (escala inteira, sem borrão) | Qualquer cena | ✅ | |
| 2 | Escala do personagem em relação ao tile, à árvore e à cabana | Captura 01 | ✅ | |
| 3 | Projeção 2:1 e leitura das diagonais | Andar em diagonal | ✅ | |
| 4 | Velocidade parece igual em todas as direções | Andar em círculos | ✅ | |
| 5 | Platô se lê como elevado | Captura 01 e 04 | ✅ | |
| 6 | Subir e descer a rampa | Captura 05; jogar | ✅ | |
| 7 | Personagem atrás do penhasco fica coberto | Captura 06 | ✅ | |
| 8 | Cabana translúcida com o personagem atrás | Captura 02 | ✅ | |
| 9 | Árvore translúcida com o personagem atrás | Captura 07 | ✅ | |
| 10 | Personagem na frente da cabana desenhado por cima | Captura 03 | ✅ | |
| 11 | Luz do poste e sombras à noite | Captura 08 | ✅ | |
| 12 | Cor ambiente no entardecer | Captura 09 | ✅ | |
| 13 | Prévia de construção (verde e vermelha) e mensagem de motivo | Capturas 10 e 11 | ✅ | |
| 14 | Criatura contorna obstáculos e sobe pela rampa | Capturas 12 e 13; tecla C | ✅ | |
| 15 | Movimento e construção com gamepad | Jogar com controle | — | Não realizado, por decisão da direção (02/12/2026). Não conta como aprovado nem como falha e não bloqueia a F2; os testes automatizados de entrada e da interface com gamepad simulado continuam obrigatórios |
| 16 | Os dois renderizadores dão o mesmo visual | `capture_forward_plus` × `capture_gl_compatibility` | ✅ | |

## Registro

| Data | Quem | Resultado geral |
|---|---|---|
| 01/12/2026 | Claude (análise das capturas) | Itens 1, 2, 5 a 14 e 16 conferidos nas capturas da RTX 3060 Ti e da renderização por software. Itens 3, 4 e 15 dependem de jogar com teclado e controle. Aguardando a revisão da direção |
| 02/12/2026 | Direção do projeto | **Aprovado para o estado atual do projeto** (itens 1 a 14 e 16). O item 15, teste físico com gamepad, não foi realizado por decisão da direção e fica registrado assim |
