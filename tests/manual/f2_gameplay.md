# Roteiro da sessão manual da F2

Sessão de teste da direção para encerrar a F2 (personagem, inventário e coleta). Para jogar, abra o projeto no Godot e pressione F5. As capturas de referência ficam na pasta indicada na ferramenta de captura (`-- --capture=PASTA`, cenários 14 a 19). Leva uns 20 minutos. O gamepad é opcional: onde houver duas colunas de controle, basta testar uma.

Marque cada item com ✅ (aprovado), ⚠️ (aceitável por enquanto, com observação) ou ❌ (precisa mudar).

## Coleta e chão

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 1 | Ande até um galho ou rocha e aperte E (A) várias vezes | O recurso muda para "coletado" e os itens entram no inventário; a mensagem mostra o que veio | | |
| 2 | Encha o inventário e colete de novo | O que não cabe cai num saco no chão, ao lado; nada some | | |
| 3 | Abra o inventário (I / Y), foque uma pilha e aperte G (Select) | A pilha cai num saco no chão, na sua célula | | |
| 4 | Fique ao lado do saco e aperte E (A) | O saco é recolhido (inteiro ou em parte, se não couber tudo) | | |

## Consumíveis

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 5 | Colete um arbusto de frutinhas e um de hortelã | Frutinhas e folhas de hortelã entram no inventário; os arbustos ficam sem frutos e voltam com o tempo (T, 24 h) | | |
| 6 | Com a Vida cheia, use uma frutinha (U / X) | O uso é recusado com mensagem e a frutinha **não** é gasta | | |
| 7 | Corra até gastar Vigor e use uma folha de hortelã | O Vigor sobe e regenera mais rápido por um tempo; a folha é gasta | | |
| 8 | Tente usar um material (madeira, pedra) | Recusado com mensagem; nada é gasto | | |

## Baú

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 9 | Modo de construção (B / R3), troque até o baú (Q / LB) e posicione | O baú aparece com a prévia verde; nas quatro rotações (R / RB) ele fica fechado e com a fechadura de um lado | | |
| 10 | Fique ao lado do baú e aperte E (A) | O inventário abre com a grade do baú embaixo | | |
| 11 | Pegue uma pilha da mochila (Enter / A) e solte no baú, e o contrário | A pilha muda de lugar; pilhas iguais se somam; nada some nem duplica | | |
| 12 | Salve (F5), coloque mais coisas no baú e carregue (F4) | O baú volta com o conteúdo do momento do save | | |
| 13 | Com itens dentro, remova o baú no modo remover (X / Y) | O baú some e todo o conteúdo aparece num saco no chão, onde ele estava | | |
| 14 | Ponha um saco no chão ao lado do baú e aperte E (A) | Primeiro recolhe o saco; só depois abre o baú | | |

## Ficha do personagem

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 15 | No inventário, troque de página (Q e E / LB e RB) | Alterna entre itens e a ficha do personagem | | |
| 16 | Sem pontos, veja os botões "+" | Ficam desativados | | |
| 17 | Feche, aperte P (dá pontos em desenvolvimento) e volte à ficha | Os pontos aparecem; cada "+" investe um ponto; Vida, Vigor e os outros valores mudam na hora | | |
| 18 | Invista em Vitalidade, salve e carregue | Atributos e pontos restantes voltam iguais | | |
| 19 | A ficha é fácil de ler e de navegar com o controle | Avaliação da direção | | |

## Arte

| # | O que olhar | Como ver | Resultado | Observação |
|---|---|---|---|---|
| 20 | Personagem: proporção, leitura nas 8 direções e caminhada | Jogar; captura 03 | | |
| 21 | Criatura companheira: leitura e caminhada | Jogar; capturas 12 e 13 | | |
| 22 | Arbustos de frutinhas e hortelã, cheios e coletados | Captura 16; jogar | | |
| 23 | Baú e ícones novos | Capturas 17 e 18 | | |
| 24 | Caixa e mureta nas quatro rotações (estavam abertas em três delas) | Modo de construção, R | | |

## Decisões que a direção precisa tomar

- **P-35 · Consumíveis** (INV-008): aprovar, ajustar ou recusar.
- **P-36 · Baús** (INV-009): aprovar, ajustar ou recusar. Inclui a ordem da interação (saco, baú, recurso) e o conteúdo ir para o chão ao remover.
- **Aparência do personagem e da criatura:** aprovar como base ou pedir ajustes.

## Registro

| Data | Quem | Resultado geral |
|---|---|---|
| 15/12/2026 | Claude (testes automatizados e capturas) | 170 testes passando; capturas 14 a 19 conferidas (coleta e monte, inventário, arbustos, baú, inventário com baú, ficha). Itens que dependem de jogar ficam para a direção |
