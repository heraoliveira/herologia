# 0016 · Entrega integral do tempo aos sistemas (complementa a 0006)

- **Estado:** Aceito
- **Data:** 02/12/2026
- **Relacionado:** TMP-001, TMP-002, TMP-003, TMP-005, PRD-002, ADR 0006

## Contexto
O `WorldClock` da F1 limitava os ticks por quadro e, ao atingir o limite, descartava o resto do acumulador. O relógio do mundo avançava, mas os sistemas recebiam menos tempo do que passou. Com regeneração (F2) e produção (F6), isso viraria perda silenciosa de recursos e progresso. O salto de tempo (`skip_hours`) também não entregava o intervalo aos sistemas.

## Alternativas
1. **Tirar o limite de ticks:** nunca perde tempo, mas uma travada longa ou um salto de 48 horas viram dezenas de milhares de ticks num quadro.
2. **Atraso guardado e passos variáveis:** o relógio separa o tempo do mundo do tempo já entregue; o que sobra do orçamento fica guardado e é entregue nos quadros seguintes, em passos maiores quando atrasado; consumidores fazem conta por intervalo.
3. **Dois caminhos (tick e intervalo) com sinais diferentes:** o que a F1 tinha (`ticked` e `skipped`); fácil de errar e de processar duas vezes.

## Decisão
Opção 2.
- `elapsed_seconds` é o tempo do mundo; `processed_seconds` é até onde os consumidores foram avançados. O atraso é a diferença e é salvo.
- Consumidores implementam `advance_time(from, to)` e, se tiverem instantes de mudança, `next_time_boundary(after)`. Cada instante é entregue uma única vez, por um caminho só.
- Por quadro, no máximo `max_ticks_per_frame` passos: ticks fixos em execução normal; atrasado, passos maiores (múltiplos do tick, até `max_segment_seconds`). Saltos e saves entregam tudo de uma vez (`catch_up`).
- Os passos param nos instantes de mudança declarados (um recurso que volta, um efeito que termina), para a ordem dos eventos ser respeitada (R3).
- Pausar o jogo não avança o mundo nem entrega tempo.

## Justificativa
Mantém o custo por quadro limitado e nunca descarta tempo. Como os consumidores fazem conta por intervalo (regeneração em forma fechada, retorno de recursos por instante), passos maiores não mudam o resultado: é a equivalência que PRD-002 e R2 pedem, agora coberta por testes (passos pequenos × um intervalo grande).

## Consequências
- Sinais `ticked` e `skipped` saíram; quem precisa de tempo se registra com `add_consumer`.
- O save do relógio passou ao formato 2 (com `processed_seconds`); a migração do formato 1 iguala os dois.
- `GameSession.save_game` chama `catch_up` antes de salvar (R9).
- Sistemas futuros com passos fixos (se algum precisar) recebem passos que são múltiplos do tick; os que precisam de instantes exatos os declaram em `next_time_boundary`.
