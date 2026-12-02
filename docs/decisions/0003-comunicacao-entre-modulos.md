# 0003 · Comunicação entre módulos

- **Estado:** Aceito
- **Data:** 30/11/2026
- **Relacionado:** GER-004, CON-008, MUN-004, §3.1

## Contexto
A especificação pede módulos pouco acoplados ("a construção não deve conhecer os detalhes internos do inventário") e comunicação por interfaces, sinais, eventos ou serviços. Sem uma regra clara, cada módulo escolhe um jeito, e um barramento de eventos global costuma virar dependência escondida de tudo.

## Alternativas
1. **Só um barramento de eventos global:** desacoplado, mas pedidos com resposta (há materiais?) ficam artificiais, e o fluxo fica difícil de seguir.
2. **Só chamadas diretas entre serviços:** fácil de ler, mas cria o acoplamento que a especificação quer evitar.
3. **Misto por finalidade:** contratos para pedidos, sinais para notificações, barramento global só para eventos de interesse amplo.

## Decisão
Opção 3:
- **Pedido com resposta** → contrato pequeno (classe base com métodos conhecidos), injetado pela `GameSession`. Ex.: `MaterialProvider`, `WorkerProvider`, `ItemSink`.
- **Notificação local** → sinal do próprio serviço ou componente.
- **Notificação de interesse amplo** (missões, conquistas, HUD) → sinal declarado no `EventBus`, que não guarda estado nem tem lógica.
- **Dentro de uma cena** → chamada direta para baixo, sinal para cima.

## Justificativa
Cada mecanismo é usado onde é mais claro. Contratos deixam explícito o que um módulo precisa, e um teste pode trocar o contrato por um falso. O `EventBus` só com sinais documentados evita a "sopa de eventos".

## Consequências
- Contratos ficam no módulo que os oferece e são listados em ARQUITETURA.md.
- Novo sinal no `EventBus` precisa de comentário dizendo quem emite e para quê.
- Módulos de domínio não são autoloads; a sessão monta as ligações.
