# 0005 · Formato e segurança do save

- **Estado:** Aceito em 01/12/2026, com a aprovação de P-12 e P-03 pela direção
- **Data:** 30/11/2026
- **Relacionado:** PER-001 a PER-005, §3.6

## Contexto
O save do jogo é grande (base, criaturas, filas, regiões) e vai mudar de formato muitas vezes. A especificação exige identificadores estáveis, versão e migrações, e proíbe salvar referências a nós.

## Alternativas
1. **`ResourceSaver` com `.tres`/`.res`:** integrado à engine, mas um `Resource` carregado pode conter script embutido. Um save baixado da internet ou alterado executaria código no computador do jogador.
2. **Binário com `var_to_bytes` sem objetos:** seguro e compacto, mas difícil de ler, comparar e migrar.
3. **JSON com versão de formato:** seguro (só dados), legível, fácil de comparar e migrar; maior em disco.

## Decisão
Opção 3, com:
- documento `{format_version, game_version, saved_at, modules}`;
- escrita atômica (arquivo temporário, depois substituição) e três backups rotativos;
- migrações sequenciais por versão, cada uma com um save de exemplo em `tests/fixtures/saves/`;
- validação completa antes de aplicar; falha recusa o carregamento inteiro;
- saves em `user://saves/<slot>/`.

## Justificativa
Segurança e facilidade de migração pesam mais que o tamanho do arquivo. Se o tamanho virar problema, o mesmo documento pode ser comprimido (`FileAccess.open_compressed`) sem mudar o formato lógico.

## Consequências
- Cada módulo com estado implementa o contrato de save (ARQUITETURA, seção 10) desde a Fase 1.
- Tipos que o JSON não tem (`Vector2i`, `StringName`) são convertidos explicitamente; inteiros grandes precisam de cuidado, porque o JSON do Godot lê números como `float`.
