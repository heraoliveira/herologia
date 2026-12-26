# 0015 · Repositório privado e conteúdo narrativo junto do código (substitui a 0013)

- **Estado:** Aceito
- **Data:** 02/12/2026
- **Relacionado:** ADR 0007, ADR 0013 (substituída), ARQUITETURA (seção 11), decisão definitiva da direção de 02/12/2026

## Contexto
A ADR 0013 partia de que o repositório do jogo seria público: para não revelar a história, o conteúdo narrativo iria para um repositório privado separado, montado em `content_private/`. Em 02/12/2026 a direção decidiu, de forma definitiva, que o repositório e todo o seu conteúdo continuam privados. A separação deixou de ter o motivo que a justificava.

## Alternativas
1. **Manter o repositório de conteúdo separado:** preserva a estrutura da 0013, mas obriga a sincronizar dois repositórios, a carregar dados de duas raízes e a testar o jogo sem a história, sem nenhum ganho de sigilo.
2. **Conteúdo narrativo no mesmo repositório, em `data/`:** um só lugar para código, dados e história; o `DataRegistry` carrega uma raiz só; testes podem usar o conteúdo real.

## Decisão
Opção 2. O repositório é privado, e o conteúdo narrativo (missões, diálogos, textos da história), quando existir, entra em `data/` como as demais definições. `content_private/` deixa de existir no plano e sai do `.gitignore`.

O documento de design `privado/preludio.md` continua fora do Git: é o documento de trabalho da direção, e nenhum agente o versiona por conta própria (a conferência de `tools/check_docs.py` continua garantindo isso). Se a direção quiser versioná-lo um dia, é uma decisão dela, registrada à parte.

## Justificativa
O sigilo agora é garantido pela visibilidade do repositório, e não pela separação de pastas. Um repositório só reduz custo de manutenção, evita duas fontes de dados e deixa os testes de integração usarem o conteúdo real.

## Consequências
- A ADR 0013 passa a "Substituída por 0015". Nada dela chegou a ser implementado: o `DataRegistry` nunca carregou `content_private/`.
- Documentos, nomes de arquivo e IDs podem citar a história quando o conteúdo precisar. A orientação de cuidado com as tradições mitológicas (AGENTS.md) continua valendo, porque é questão de respeito, não de sigilo.
- Ferramentas de desenvolvimento continuam fora das builds de distribuição (ARQUITETURA, seção 11): isso não depende da visibilidade do repositório.
