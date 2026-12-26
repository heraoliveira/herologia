# Instruções para agentes de IA

Este é o documento central para qualquer agente de IA que trabalhe neste repositório. Arquivos de ferramentas específicas (como `CLAUDE.md`) só apontam para cá: não duplique instruções neles.

## 1. O projeto em uma frase

**Herologia** é um RPG para PC, single-player, feito em **Godot 4.7.x com GDScript tipado**, com lógica 2D e apresentação 2.5D isométrica em pixel art. Pilares: liberdade de construção de personagem, combate em tempo real, exploração de regiões, coleta, construção e administração de bases (com peso igual aos demais), captura, criação e uso de criaturas, progressão por atributos, habilidades, equipamentos e especializações, e uma narrativa com divindades de diferentes tradições mitológicas.

## 2. O que ler antes de mexer

| Documento | Quando ler |
|---|---|
| [docs/REGRAS.md](docs/REGRAS.md) | **Sempre**, antes de implementar ou mudar comportamento. É a fonte oficial das regras de negócio |
| [docs/ARQUITETURA.md](docs/ARQUITETURA.md) | Antes de criar arquivos, módulos, contratos ou dependências |
| [docs/PADROES.md](docs/PADROES.md) | Antes de escrever código |
| [docs/TESTES.md](docs/TESTES.md) | Antes de escrever ou rodar testes |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Para saber em que fase o projeto está e o que pertence a ela |
| [docs/decisions/](docs/decisions/README.md) | Antes de rever uma decisão técnica |
| [docs/ARTE.md](docs/ARTE.md) | Antes de criar ou mudar qualquer arte, efeito ou elemento visual |
| `privado/preludio.md` | Documento de design completo. Existe só na máquina da direção do projeto, fora do Git. Se você tiver acesso, use como referência; se não, REGRAS.md basta para implementar |

## 3. Regras obrigatórias

1. **A lógica não depende da apresentação** (GER-001). Regras e estado em classes de domínio testáveis sem cena; nós só adaptam.
2. **Regras de negócio moram em `docs/REGRAS.md`.** Nenhuma regra nova existe só no código, num comentário ou na conversa. Comportamento novo ou alterado entra lá, com identificador, estado e origem.
3. **Não mude decisões Definidas em silêncio.** Se achar que uma decisão está errada, proponha a mudança com justificativa e impactos e espere a aprovação da direção. Propostas e premissas podem ser implementadas quando a fase precisar, mas a entrega avisa. Nunca apresente uma proposta sua como decisão da direção.
   - **Números provisórios:** valores citados nas regras (espaços, limites, percentuais, durações) são parâmetros de protótipo. Ficam em dados e não são tratados como definitivos.
4. **Escopo da fase.** Faça o que a fase pede. Ideias fora do escopo vão para a seção "Sugestões" da entrega.
5. **Nada de código de fachada.** Não crie classes vazias, funções que só têm `pass` ou interfaces que fingem que algo existe. Se algo não está pronto, ele não aparece no código; ele aparece no roadmap.
6. **Testes junto do código.** Toda regra implementada ganha um teste que cita o identificador dela (`# REGRA: INV-001`).
7. **Estado persistível desde o início.** Um sistema com estado não está pronto sem salvar e carregar (PER-005).
8. **Dados fora do código.** Números de balanceamento ficam em definições de `data/`, nunca soltos em scripts.
9. **Dependências só com ADR.** Nenhum addon, ferramenta ou serviço novo sem um registro em `docs/decisions/`.

## 4. Restrições

- **Documento de design:** `privado/` é o documento de trabalho da direção e fica fora do Git (ADR 0015). Não o versione nem o copie inteiro para arquivos versionados: reproduza em `docs/` só o que a implementação precisa, com suas palavras. Nunca tire `privado/` do `.gitignore`.
- **Git:** commits, push e pull requests estão autorizados quando coerentes (decisão da direção, 01/12/2026): trabalhe num branch e abra PR para a `main`. Nunca faça rebase, reset, checkout de arquivos, force push ou qualquer operação que descarte mudanças sem autorização explícita.
- **Arquivos existentes:** entenda a finalidade antes de mover, renomear ou apagar. Renomear um ID de definição exige migração de save.
- **Credenciais:** nada de chaves, tokens ou senhas no repositório.
- **Repositório privado (ADR 0015):** o repositório e todo o conteúdo são privados por decisão definitiva da direção. O conteúdo narrativo, quando existir, entra em `data/` como as demais definições. Mesmo assim, não versione arquivos locais ignorados, credenciais ou arquivos de outras ferramentas sem verificar a finalidade.
- **Tradições mitológicas:** a mitologia de Herologia é ficcional. Nunca apresente a ficção como fato histórico ou acadêmico; nunca trate tradições diferentes (em especial as africanas e as religiões vivas) como um bloco único; não faça de divindades de religiões vivas criaturas capturáveis ou inimigos genéricos. As diretrizes completas estão no documento de design.
- **Resultados:** nunca declare um teste como aprovado sem tê-lo executado. Se não pôde executar, diga isso.

## 5. Convenções rápidas

- Código e identificadores em inglês; comentários, documentação e mensagens de commit em português.
- `snake_case` para arquivos, funções e variáveis; `PascalCase` para `class_name`; sinais no passado.
- Tipagem estática obrigatória.
- Textos visíveis ao jogador por chave de tradução (`tr()`).
- Entrada só por ações e pelo `InputRouter` (ACE-008, ADR 0017); nenhum script lê teclas ou botões direto.
- Detalhes em [docs/PADROES.md](docs/PADROES.md).

## 6. Testes

- Framework: GUT 9.7.1 em `addons/gut/`. Configuração em `.gutconfig.json`.
- Rodar: `./tools/run_tests.ps1` (Windows) ou `./tools/run_tests.sh`, com a variável `GODOT` apontando para o executável.
- Conferir a documentação: `python tools/check_docs.py`.
- Testes determinísticos: semente fixa, relógio avançado à mão, sem estado global.
- Mudança visual: rode a ferramenta de captura (`-- --capture=PASTA`, ver TESTES.md) e olhe as imagens antes de entregar.
- Arte é gerada por código (ADR 0014): em `assets/generated/` e `assets/prototype/`, altere o gerador em `tools/art/`, nunca as imagens.

## 7. Compatibilidade e integração

Antes de entregar uma funcionalidade, responda:
1. Quais sistemas ela afeta, e quais dependem dela?
2. Que contratos ela usa ou muda? Os tipos e estruturas continuam compatíveis?
3. Alguma regra de REGRAS.md está envolvida?
4. O formato do save mudou? Se sim, há migração e um save de exemplo da versão anterior que continua carregando?
5. A ordem de inicialização mudou?
6. Os testes antigos continuam válidos? Faltam testes novos?
7. A documentação precisa mudar?

Uma funcionalidade que funciona sozinha mas quebra outra não está pronta.

## 8. Atualizar a documentação

| Mudou o quê | Atualize |
|---|---|
| Regra de jogo | `docs/REGRAS.md` e, se tiver acesso, a seção correspondente de `privado/preludio.md`, no mesmo conjunto de commits |
| Módulo, contrato, dependência ou pasta | `docs/ARQUITETURA.md` |
| Decisão técnica relevante | Novo ADR em `docs/decisions/` e o índice |
| Ordem ou escopo das fases | `docs/ROADMAP.md` |
| Forma de testar | `docs/TESTES.md` |
| Requisitos ou comandos | `README.md` |

## 9. Fluxo de trabalho

1. **Início:** leia as regras da fase e faça um plano curto: arquivos, decisões, riscos e no máximo três perguntas que bloqueiam o trabalho. Sem resposta, adote a opção mais sensata, registre como premissa e siga.
2. **Durante:** commits pequenos (quando autorizados), testes junto do código, documentação junto das regras.
3. **Revisão:** feita numa sessão separada, que recebe o diff, REGRAS.md e as especificações, não a conversa da implementação.
4. **Entrega, nesta ordem:** o que foi feito; como rodar e testar (comandos exatos); resultado dos testes executados; o que ficou de fora e por quê; riscos e dívidas; sugestões.

## 10. Antes de entregar

- [ ] As regras envolvidas estão em REGRAS.md, com estado e origem corretos.
- [ ] Cada regra implementada tem teste que cita o identificador.
- [ ] A suíte inteira passa, e eu a executei.
- [ ] O estado novo salva e carrega, e saves da versão anterior continuam carregando.
- [ ] Nenhum texto fixo para o jogador, nenhum número de balanceamento solto, nenhum `print()` esquecido.
- [ ] Nenhuma dependência nova sem ADR.
- [ ] `python tools/check_docs.py` passa.
- [ ] Nada de `privado/` foi copiado para arquivos versionados.
