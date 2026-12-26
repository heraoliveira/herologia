# Registros de decisão (ADR)

Cada arquivo registra uma decisão técnica que não é trivial: o contexto, as alternativas, a escolha e as consequências. Decisões de game design ficam no documento de design (seção 9) e em [REGRAS.md](../REGRAS.md); aqui ficam as decisões de engenharia que derivam delas.

- Numeração sequencial de quatro dígitos, nunca reaproveitada.
- Um ADR aceito não é reescrito. Se a decisão mudar, crie um novo ADR e marque o antigo como "Substituído por NNNN".
- Use o modelo em [TEMPLATE.md](TEMPLATE.md).

| ADR | Título | Estado | Data |
|---|---|---|---|
| [0001](0001-stack-e-versoes.md) | Stack e versões | Aceito (renderizador a validar) | 30/11/2026 |
| [0002](0002-logica-e-apresentacao-2-5d.md) | Lógica 2D, apresentação 2.5D e espaços de coordenadas | Aceito (valores a validar) | 30/11/2026 |
| [0003](0003-comunicacao-entre-modulos.md) | Comunicação entre módulos | Aceito | 30/11/2026 |
| [0004](0004-modelagem-de-dados.md) | Definições, instâncias e identificadores | Aceito | 30/11/2026 |
| [0005](0005-persistencia.md) | Formato e segurança do save | Aceito (01/12/2026) | 30/11/2026 |
| [0006](0006-tempo-e-simulacao.md) | Relógio, ticks e simulação resumida | Aceito (01/12/2026) | 30/11/2026 |
| [0007](0007-documentacao-e-agentes.md) | Documentação, conteúdo privado e agentes de IA | Aceito | 30/11/2026 |
| [0008](0008-idioma-e-traducao.md) | Idioma do código e chaves de tradução | Aceito (01/12/2026) | 30/11/2026 |
| [0009](0009-entrada-e-acessibilidade.md) | Entrada e acessibilidade desde a arquitetura | Aceito | 01/12/2026 |
| [0010](0010-taxonomia-de-criaturas-em-dados.md) | Classificação de criaturas e afinidades como dados genéricos | Aceito | 01/12/2026 |
| [0011](0011-renderizador.md) | Renderizador: Forward+ padrão, Compatibility testado (confirma a ADR 0001) | Aceito | 01/12/2026 |
| [0012](0012-solucao-2-5d.md) | Solução 2.5D validada no protótipo técnico (confirma a ADR 0002) | Aceito tecnicamente | 01/12/2026 |
| [0013](0013-conteudo-narrativo-e-repositorio-publico.md) | Conteúdo narrativo fora do repositório público | Substituído por 0015 | 01/12/2026 |
| [0014](0014-arte-procedural.md) | Arte procedural gerada por código | Aceito | 01/12/2026 |
| [0015](0015-repositorio-privado.md) | Repositório privado e conteúdo narrativo junto do código (substitui a 0013) | Aceito | 02/12/2026 |
| [0016](0016-entrega-integral-do-tempo.md) | Entrega integral do tempo aos sistemas (complementa a 0006) | Aceito | 02/12/2026 |
| [0017](0017-contextos-de-entrada.md) | Contextos de entrada e roteador único | Aceito | 02/12/2026 |
| [0018](0018-regioes-em-dados-e-validacao.md) | Regiões em dados e validação de definições em duas etapas | Aceito | 02/12/2026 |
| [0019](0019-integracao-continua.md) | Integração contínua no GitHub Actions | Aceito | 16/12/2026 |

"Proposto" significa que a decisão depende de uma proposta de design ainda não aprovada pela direção. A implementação pode seguir, mas a decisão pode mudar.
