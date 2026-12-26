# Herologia

RPG para PC, single-player, com perspectiva isométrica e apresentação 2.5D em pixel art detalhada. Combina combate em tempo real, exploração de regiões, coleta, construção e administração de bases, captura e criação de criaturas, e progressão livre de personagem, numa narrativa que envolve divindades de diferentes tradições mitológicas.

**Estado:** F3 implementada (obras com materiais, combate básico, criaturas vinculadas e selvagens, fabricação na bancada, missões de tutorial, save no formato 3), sobre a F2 (personagem, inventário, equipamento, consumíveis, baú, coleta). As sessões manuais da F2 e da F3 aguardam a direção. Ao rodar o projeto abre uma cena de protótipo (não é conteúdo final) com terreno em dois níveis, recursos para coletar, inventário, construção, criatura, luz, dia e noite e save. Veja o [roadmap](docs/ROADMAP.md).

## Tecnologias

| Ferramenta | Versão |
|---|---|
| Godot Engine (versão padrão, sem .NET) | 4.7.x estável (testado para 4.7.2) |
| GDScript | Com tipagem estática |
| GUT (testes) | 9.7.1 (já incluído em `addons/gut/`) |
| Python (só para scripts de apoio) | 3.10 ou mais novo; Pillow e numpy para regerar a arte (`pip install pillow numpy`) |

Ferramentas de arte e apoio previstas: Aseprite, Krita, Blender, Audacity, Git e GitHub.

## Como abrir o projeto

1. Instale o [Godot 4.7.x](https://godotengine.org/download/) (versão padrão).
2. Clone o repositório e abra a pasta pelo gerenciador de projetos do Godot (`project.godot`).
3. Pressione F5 para rodar o protótipo técnico.

### Controles do protótipo

| Ação | Teclado e mouse | Gamepad |
|---|---|---|
| Mover / correr | WASD ou setas / Shift | Analógico esquerdo / L3 |
| Mirar | Mouse | Analógico direito |
| Atacar / giro (Energia) / esquivar | Clique / botão direito / Espaço | RT / LT / B |
| Lançar a corda de vínculo na criatura mais próxima | 1 | Direcional para cima |
| Coletar, recolher o monte, entregar materiais a uma obra, abrir o baú ou a bancada, descansar | E | A |
| Abrir e fechar o inventário | I | Y |
| No inventário: mover / pegar e soltar / usar / largar no chão / cancelar | Setas / Enter / U / G / Esc | Direcional / A / X / Select / B |
| No inventário: trocar entre itens e ficha do personagem | Q / E | LB / RB |
| Na ficha: investir um ponto no atributo focado | Enter | A |
| Ganhar pontos de atributo (desenvolvimento) | P | — |
| Mandar a criatura até o ponto mirado | C ou botão do meio | X |
| Entrar e sair do modo de construção | B | R3 |
| Posicionar / girar / trocar estrutura / sair | Clique / R / Q / botão direito | A / RB / LB / B |
| Alternar o modo remover (no modo de construção) | X | Y |
| Salvar / carregar (desenvolvimento) | F5 / F4 durante o jogo (F9 pausa o jogo rodando dentro do editor) | — |
| Passar o tempo, de 1 a 48 horas (desenvolvimento) | T abre o painel; setas escolhem, Enter confirma, Esc cancela | — |

As ações valem por contexto (mundo, construção, interface): o mesmo botão pode ter papéis diferentes em cada um, e com uma interface aberta nada chega ao mundo (ACE-008).

## Testes

```powershell
# Windows (PowerShell)
$env:GODOT = "C:\caminho\para\Godot_v4.7.2-stable_win64_console.exe"
./tools/run_tests.ps1
```

```bash
# Linux ou macOS
GODOT=/caminho/para/godot ./tools/run_tests.sh
```

Conferência da documentação (links, identificadores de regra e ADRs):

```bash
python tools/check_docs.py
```

Detalhes, captura de cenários e medição dos renderizadores em [docs/TESTES.md](docs/TESTES.md).

## Organização

```
AGENTS.md        Instruções para agentes de IA
docs/            Arquitetura, regras, testes, roadmap, padrões e decisões
src/             Código e cenas, um diretório por módulo
tests/           Testes GUT (unit/, integration/), fixtures/ (saves de exemplo, dados inválidos) e manual/ (roteiros)
tools/           Scripts de desenvolvimento
```

Os módulos de `src/` e as pastas de `data/` são criados quando a fase correspondente começa. A árvore completa, com a finalidade de cada pasta, está em [docs/ARQUITETURA.md](docs/ARQUITETURA.md#13-estrutura-de-diretórios).

## Documentação

| Documento | Conteúdo |
|---|---|
| [docs/REGRAS.md](docs/REGRAS.md) | Regras de negócio oficiais, com identificadores |
| [docs/ARQUITETURA.md](docs/ARQUITETURA.md) | Módulos, dependências, dados, persistência e pastas |
| [docs/PADROES.md](docs/PADROES.md) | Convenções de código |
| [docs/TESTES.md](docs/TESTES.md) | Estratégia e execução de testes |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Fases de desenvolvimento |
| [docs/decisions/](docs/decisions/README.md) | Registros de decisões técnicas |
| [AGENTS.md](AGENTS.md) | Como trabalhar no repositório (pessoas e agentes de IA) |

O repositório é privado ([ADR 0015](docs/decisions/0015-repositorio-privado.md)). O documento de design (`privado/preludio.md`) é o documento de trabalho da direção e fica fora do Git; o que a implementação precisa está em `docs/`.
