# 0008 · Idioma do código e chaves de tradução

- **Estado:** Aceito em 01/12/2026, com a aprovação de P-21 pela direção
- **Data:** 30/11/2026
- **Relacionado:** GER-006, PA-09

## Contexto
A documentação é em português, e as APIs do Godot são em inglês. A especificação não fala de outros idiomas, mas trocar textos fixos por chaves depois custa caro.

## Alternativas
1. **Código em português:** combina com a documentação, mas mistura idiomas em cada linha que usa a API da engine.
2. **Código em inglês, documentação e comentários em português:** leitura consistente do código.

Textos do jogo:
1. **Escritos direto nas cenas e scripts:** rápido agora, caro depois.
2. **Chaves de tradução desde o início, com tabela CSV:** pouco custo agora, nenhum retrabalho depois.

## Decisão
Código e identificadores em inglês; comentários e documentação em português. Textos do jogo por chaves de tradução (`tr()`), com o português como idioma principal da tabela.

## Consequências
- A tabela de tradução nasce na Fase 1, junto da primeira tela.
- Revisões de código verificam se há texto fixo visível ao jogador.
