# 0017 · Contextos de entrada e roteador único

- **Estado:** Aceito
- **Data:** 02/12/2026
- **Relacionado:** ACE-001, ACE-003, ACE-008, ADR 0009

## Contexto
Na F1 cada cena lia a entrada por conta própria (`_unhandled_input` no protótipo, no modo de construção e no painel de tempo). O mesmo botão do gamepad já tinha papéis diferentes (A: coletar no mundo, posicionar na construção; Y: inventário e modo remover), e uma interface modal como o inventário não impedia comandos do mundo. Corrigir isso caso a caso espalharia verificações pelo código.

## Alternativas
1. **Verificações em cada script** ("se o inventário estiver aberto, não faça isso"): rápido no começo e frágil a cada tela nova.
2. **Pausar o mundo sempre que houver interface:** resolve só as interfaces que pausam e não os conflitos entre mundo e construção.
3. **Pilha de contextos e um roteador único:** cada contexto declara as ações que valem nele; o roteador só entrega as do topo; quem abre um contexto o empilha e o desempilha ao fechar.

## Decisão
Opção 3.
- `InputActions` declara os contextos (`WORLD`, `BUILD`, `MODAL`) e as ações de cada um. O mesmo botão pode estar em contextos diferentes, nunca duas vezes no mesmo contexto (teste).
- O autoload `InputRouter` recebe o que as interfaces não usaram e emite `action_pressed` só para as ações do contexto ativo. Com um contexto `MODAL` no topo, consome toda entrada que sobrar.
- Movimento e ações seguradas passam por `InputRouter.get_vector` e `InputRouter.is_held`, também filtrados.
- Interfaces navegam pelo foco (ações `ui_*` do Godot). A entrada acrescenta A e B do gamepad a `ui_accept` e `ui_cancel`, que o Godot não traz por padrão.
- `InputContexts` empilha por dono: fechar devolve o contexto anterior, mesmo que outro tenha sido aberto e fechado no meio.

## Justificativa
Uma regra só, testável sem cena, e telas novas só declaram seu contexto. A navegação por foco continua sendo a do Godot, que já é acessível.

## Consequências
- Nenhum script lê `Input` diretamente para ações de jogo (PADROES).
- O inventário passou da tecla Tab para I no teclado, porque Tab é a navegação de foco do Godot (`ui_focus_next`) e seria consumida pela interface.
- Remapeamento (ACE-002) continua valendo: o roteador consulta o `InputMap`.
