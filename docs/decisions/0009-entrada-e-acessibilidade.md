# 0009 · Entrada e acessibilidade desde a arquitetura

- **Estado:** Aceito (orientação da direção sobre PD-11; opções de P-32 aprovadas em 01/12/2026)
- **Data:** 01/12/2026
- **Relacionado:** ACE-001 a ACE-008, P-02, P-32, ADR 0017 (contextos de entrada)

## Contexto
A direção pediu que o suporte a controle e a acessibilidade entrem na arquitetura de entrada desde o início, e não numa adaptação tardia. Adaptar depois costuma exigir reescrever mira, menus e telas pensados só para mouse.

## Alternativas
1. **Ler teclado e mouse diretamente e adaptar depois:** rápido no protótipo, caro depois.
2. **Ações do `InputMap` com teclado, mouse e gamepad desde a F1, interface por foco e preferências centralizadas:** um pouco mais de trabalho no começo, nenhum retrabalho.
3. **Addon de entrada de terceiros:** não traz nada que o `InputMap` e o sistema de foco nativos não resolvam neste escopo.

## Decisão
Opção 2:
- Toda ação é uma entrada do `InputMap` com atalho de teclado ou mouse e de gamepad. Scripts consultam só ações.
- A mira é uma direção, produzida pelo mouse ou pelo analógico direito, conforme o dispositivo usado por último.
- Toda tela é navegável por foco.
- Um serviço `Settings` no núcleo carrega e aplica as preferências (`user://settings.json`; era `settings.cfg` até a revisão da F1, ver abaixo): remapeamento, escala de interface, tamanho de texto, contraste, tremor e clarões.
- A interface usa um `Theme` com tamanhos derivados de uma escala base.

## Justificativa
São recursos nativos do Godot. Mantê-los desde a F1 é mais barato que adaptar mira e menus depois, e o teste da ACE-001 impede regressão.

## Consequências
- O protótipo técnico já valida o movimento e a mira com gamepad.
- Toda ação nova precisa dos dois atalhos, ou o teste falha.
- Ícones de botões precisam variar conforme o dispositivo (teclado ou gamepad), o que gera um pequeno conjunto de arte de interface.

## Revisão (01/12/2026, revisão da F1)

As preferências passaram de `ConfigFile` para JSON. O formato de texto do `ConfigFile` aceita `Object(...)`, e um teste confirmou que um arquivo forjado chega a executar um script ao ser lido. Em JSON o arquivo só tem dados, como o save (PER-004). Nenhuma preferência publicada se perdeu: o formato antigo só existiu durante o desenvolvimento da F1.

