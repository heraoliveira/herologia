# 0004 · Definições, instâncias e identificadores

- **Estado:** Aceito
- **Data:** 30/11/2026
- **Relacionado:** GER-002, GER-003, GER-007, PER-001, PA-07, §3.2, ADR 0018 (regiões em dados e validação em duas etapas)

## Contexto
A especificação manda separar dados de definição (o que é um lobo) de dados de instância (aquele lobo capturado) e usar `Resource` para os dados estáticos. Falta definir como as instâncias são guardadas e identificadas.

## Alternativas
1. **Instâncias como `Resource` duplicados da definição:** prático no editor, mas mistura definição e estado e leva `Resource` para dentro do save (ver ADR 0005).
2. **Instâncias como classes `RefCounted` com dados simples e o ID da definição:** separação clara e serialização direta para JSON.

## Decisão
- **Definições:** `Resource` com `class_name` e sufixo `Definition`, um arquivo `.tres` por definição em `data/<tipo>/`, com `id: StringName` no formato `categoria.nome`. Imutáveis em tempo de execução.
- **Instâncias:** classes `RefCounted` que guardam o ID da definição, um ID próprio de 32 caracteres hexadecimais (16 bytes aleatórios do `Crypto`) e o estado variável, com `to_save_data()` e `from_save_data()`.
- **Registro:** o `DataRegistry` carrega e valida todas as definições e resolve IDs.

## Justificativa
É a separação pedida pela especificação, deixa o save independente dos `Resource` e permite validar todo o conteúdo de uma vez.

## Consequências
- IDs de definição viram parte do formato do save: renomear um ID exige migração.
- O `DataRegistry` precisa de um teste que carregue todo o conteúdo de `data/`.
