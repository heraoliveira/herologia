# Saves de exemplo (PER-002)

Um save por versão de formato (`format_vN/save.json`), escrito como o jogo escreve. Eles nunca são alterados depois de criados: quando o formato mudar, entra uma pasta nova e a migração correspondente, e o teste `tests/integration/persistence/test_save_fixtures.gd` garante que todos continuam carregando.
