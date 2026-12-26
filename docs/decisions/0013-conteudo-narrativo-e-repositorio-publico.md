# 0013 · Conteúdo narrativo fora do repositório público

- **Estado:** Substituído por 0015 (02/12/2026: o repositório continua privado)
- **Data:** 01/12/2026
- **Relacionado:** ADR 0007, ARQUITETURA (seção 11), decisão da direção: o repositório será público

## Contexto
A direção decidiu que o repositório do jogo será público. A narrativa (personagens divinos, reviravoltas, a identidade da antagonista final) é sigilosa e hoje fica só no documento de design privado. Quando missões e diálogos virarem dados do jogo, eles revelariam a história a quem abrir o repositório.

## Alternativas
1. **Tudo no repositório público:** simples, mas revela a história antes do lançamento.
2. **Repositório privado separado para o conteúdo narrativo, carregado como pacote de dados:** o código e os sistemas ficam públicos; o texto da história, não.
3. **Criptografar o conteúdo no repositório público:** a chave teria de estar em algum lugar acessível ao build; complexidade sem segurança real.

## Decisão
Opção 2:
- O repositório público contém código, sistemas, arte de sistema, documentação técnica e conteúdo de exemplo e de teste, sem spoilers.
- Missões, diálogos e textos da história ficam num **repositório privado de conteúdo**, clonado localmente em `content_private/` (ignorado pelo Git do repositório público e criado só quando o conteúdo do Ato I começar, F9).
- O `DataRegistry` passa a carregar `res://content_private/` quando a pasta existir (implementação na F9, junto do primeiro conteúdo narrativo). Sem ela, o jogo roda com o conteúdo de exemplo, e os testes do repositório público não dependem dela.
- Builds de distribuição são feitos numa máquina que tem os dois repositórios.

## Consequências
- `.gitignore` passa a ignorar `/content_private/`.
- Nenhum documento público, nome de arquivo ou ID de definição pública pode revelar a história. IDs de conteúdo narrativo ficam só no repositório privado.
- Testes de conteúdo narrativo ficam no repositório privado.
