# 0010 · Classificação de criaturas e afinidades como dados genéricos

- **Estado:** Aceito
- **Data:** 01/12/2026
- **Relacionado:** CMB-007, CRI-004, CRI-008, P-30, PD-04

## Contexto
A taxonomia das criaturas (afinidades de combate, famílias, origens e capacidades) ainda está em análise (PD-04). O combate entra antes das criaturas completas e precisa de afinidades. Fixar a lista agora arriscaria retrabalho; esperar a decisão travaria o combate.

## Alternativas
1. **Enum fixo no código:** simples, mas cada mudança de taxonomia mexe em código, testes e saves.
2. **Esperar a taxonomia final para começar o combate:** atrasa o protótipo de gameplay.
3. **Classificação em dados:** afinidades, famílias, origens e capacidades como definições com ID; a tabela de multiplicadores como `Resource`; o código só conhece identificadores.

## Decisão
Opção 3:
- `AffinityDefinition`, `FamilyDefinition`, `OriginDefinition` e `CapabilityDefinition` em `data/`.
- Uma tabela esparsa de multiplicadores (`AffinityChart`) em `data/config/`: o par que não está na tabela vale 1.
- "Neutro" é a ausência de afinidade e sempre vale 1.
- Sistemas consultam capacidades (ex.: "tem voo?"), nunca espécies ou famílias específicas.

## Justificativa
O combate e o protótipo de gameplay podem começar com uma lista provisória, e a taxonomia final entra antes do balanceamento só trocando dados.

## Consequências
- O `DataRegistry` valida que a tabela e as espécies só usem identificadores existentes.
- Os IDs dessas definições entram no save: trocar um ID depois de haver saves exige migração.
- A lista provisória do protótipo segue a proposta da direção (dez afinidades) e fica marcada como provisória nos dados.
