# 0006 · Relógio, ticks e simulação resumida

- **Estado:** Aceito em 01/12/2026: a direção aprovou o relógio único, os ticks (P-17) e os requisitos R1 a R12 da base à distância (P-27). A implementação da simulação por segmentos entra na F7; até lá, todo sistema que evolui com o tempo é escrito como "avançar um intervalo".
- **Data:** 30/11/2026
- **Relacionado:** TMP-001 a TMP-005, PRD-002, TRB-004, §3.4 e §7, ADR 0016 (entrega integral do tempo)

## Contexto
Produção, regeneração, necessidades e ciclo de dia e noite dependem do tempo. A especificação aponta como riscos altos as muitas criaturas simultâneas e as bases grandes, e pede processamento escalonado. Como o mundo é dividido em regiões, a base pode estar longe do jogador.

## Alternativas
1. **Cada sistema usa `_process(delta)`:** simples, mas cada sistema mede o tempo de um jeito, tudo roda a cada quadro e nada funciona com a região descarregada.
2. **Relógio único com ticks fixos e simulação detalhada de todas as regiões:** consistente, mas caro.
3. **Relógio único com ticks fixos; região ativa detalhada e as demais por simulação resumida:** consistente e barato.

## Decisão
Opção 3. O `WorldClock` é a única fonte de tempo do mundo, pausa com o jogo e emite ticks fixos (4 por segundo como ponto de partida). A lógica de produção e de necessidades é escrita como "avançar um intervalo", de modo que o tick e a simulação resumida usem o mesmo código.

## Justificativa
Uma única função de avanço garante que a base produza o mesmo com o jogador presente ou ausente, e o teste de PRD-002 confere isso.

## Requisitos que a técnica precisa cumprir (resumo de P-27)
Continuidade pelo mesmo relógio; resultado igual ao da simulação detalhada (contagens exatas); eventos na ordem certa dentro do intervalo; necessidades das criaturas sem morte, fuga ou perda; rotinas e horários respeitados; filas e reservas mantidas; estoque cheio pausa a produção; ameaças com as mesmas garantias da presença; cálculo ao voltar e ao salvar; custo de processamento limitado; relatório de retorno; trabalho fora da base com as mesmas regras.

## Consequências
- Nada de lógica de jogo em `_process`.
- A simulação resumida trata limites (estoque cheio, comida acabando no meio do intervalo) dividindo o intervalo nos pontos em que algo muda.
