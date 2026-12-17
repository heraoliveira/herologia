# Roteiro da sessão manual da F3

Sessão de teste da direção para encerrar a F3, o protótipo do loop. Ela complementa a sessão longa de 30 a 60 minutos de TESTES.md, seção 13. Para jogar, abra o projeto no Godot e pressione F5.

Leva uns 30 minutos. Siga as missões da direita da tela: elas conduzem o loop.

Marque cada item com ✅ (aprovado), ⚠️ (aceitável por enquanto, com observação) ou ❌ (precisa mudar).

## Obras

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 1 | Modo de construção (B / R3), escolha a fogueira (Q / LB) e posicione | A HUD mostra o custo; a fogueira aparece translúcida e não bloqueia a passagem | | |
| 2 | Sem materiais, aperte E (A) ao lado dela | Mensagem com o que falta; nada é gasto | | |
| 3 | Colete pedra e madeira e entregue | Entra o que houver; com tudo entregue, a obra começa e fica pronta em poucos segundos | | |
| 4 | Fique em cima da obra quando os últimos materiais chegarem | A obra espera ("área ocupada") e começa quando você sai | | |
| 5 | Remova (X / Y) uma obra não pronta e uma pronta | A não pronta devolve tudo; a pronta devolve metade | | |
| 6 | À noite, olhe a fogueira pronta | Ela ilumina ao redor | | |

## Bancada e missões

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 7 | Construa a bancada e interaja com ela | A lista de receitas mostra ✓ ou ✗ e quanto você tem de cada ingrediente | | |
| 8 | Fabrique uma corda de vínculo | Duas cordas entram no inventário; os ingredientes saem do inventário e dos baús | | |
| 9 | Acompanhe as missões | Cada objetivo avança ao fazer a coisa certa; ao concluir, a recompensa chega e a próxima missão aparece | | |

## Combate e criaturas

| # | O que fazer | O que deve acontecer | Resultado | Observação |
|---|---|---|---|---|
| 10 | Aproxime-se de um eriçado (cinza, com espinhos) | Ele persegue e ataca; se você se afastar muito, ele volta para casa | | |
| 11 | Ataque (clique / RT), use o giro (botão direito / LT) e esquive (Espaço / B) | O golpe acerta à frente; o giro acerta em volta e gasta Energia, com recarga; a esquiva desvia de um golpe | | |
| 12 | Veja a companheira | Ela luta contra o eriçado perto de você; derrotada, fica translúcida e descansa até se recuperar | | |
| 13 | Enfraqueça uma lebre ou raposa e lance a corda (1 / direcional ↑) | A chance é maior com a criatura ferida; vinculada, ela entra na equipe e passa a seguir você | | |
| 14 | Deixe-se derrotar | Você acorda na cama ou fogueira em que descansou por último, com tudo no inventário, "Exausto" e o equipamento um pouco gasto | | |
| 15 | Salve (F5) no meio de uma obra, com a companheira esperando num ponto (C), e carregue (F4) | A obra, a equipe, o ponto de espera e as missões voltam como estavam | | |

## Arte

| # | O que olhar | Resultado | Observação |
|---|---|---|---|
| 16 | Fogueira, cama, bancada e cerca nas quatro rotações | | |
| 17 | Lebre-musgo e eriçado andando nas oito direções | | |
| 18 | Barrinhas de Vida e o piscar ao levar dano | | |

## Decisões que a direção precisa tomar

As propostas P-37 a P-44 estão em `docs/REGRAS.md`: inimigos, acerto e esquiva, derrota, vínculo, companheira, obra, fabricação e missões. Para cada uma: aprovar, ajustar ou recusar.

## Registro

| Data | Quem | Resultado geral |
|---|---|---|
| 16/12/2026 | Claude (testes automatizados e capturas) | 216 testes passando. Capturas 20 a 23 conferidas: obra translúcida e estruturas novas à noite, bancada e combate. A cena roda sem erros no teste de integração. Itens que dependem de jogar ficam para a direção |
