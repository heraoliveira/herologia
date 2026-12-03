# 0007 · Documentação, conteúdo privado e agentes de IA

- **Estado:** Aceito
- **Data:** 30/11/2026
- **Relacionado:** P-19, §5 do documento de design

## Contexto
O projeto é desenvolvido com agentes de IA e pode ficar público no GitHub. O documento de design é privado. Sem uma organização clara, as regras ficam espalhadas em conversas, e cada ferramenta ganha um arquivo de instruções próprio que diverge dos outros.

## Decisão
- **Documento de design** em `privado/preludio.md`: visão e especificação completas, fora do Git e ignorado pelo Godot (`.gdignore`).
- **Documentação pública** em `docs/`: arquitetura, regras, testes, roadmap, padrões e ADRs, com só o necessário do design.
- **`AGENTS.md`** na raiz é a instrução central para qualquer agente. Arquivos de ferramentas específicas (`CLAUDE.md`) só apontam para ele.
- Implementação e revisão em sessões separadas; a revisão recebe o diff e as regras, não a conversa da implementação.

## Consequências
- Quem clona o repositório não tem o documento de design. Os documentos públicos citam suas seções (§) só como referência; tudo o que o código precisa obedecer está em REGRAS.md.
- Mudanças de regra atualizam o documento de design e REGRAS.md juntos.

## Atualização (02/12/2026)

O repositório continua privado (ADR 0015). O que esta ADR diz sobre `docs/` continua valendo pelo motivo de organização: `docs/` reproduz o que a implementação precisa, e o documento de design segue como documento de trabalho da direção, fora do Git.
