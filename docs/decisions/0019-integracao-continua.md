# 0019 · Integração contínua no GitHub Actions

- **Estado:** Aceito
- **Data:** 16/12/2026
- **Relacionado:** AGENTS.md (seção 4, Git), TESTES.md, ADR 0015

## Contexto
Até a F2, a suíte e a conferência da documentação só rodavam na máquina de quem implementava. Os pull requests não tinham nenhuma verificação automática, e a direção autorizou mesclar na `main` quando a verificação estiver verde. Sem integração contínua, "verde" dependia de alguém dizer que rodou.

## Alternativas
1. **Continuar só com a execução local:** sem custo, mas nada impede mesclar um PR quebrado.
2. **GitHub Actions com o Godot oficial baixado no job:** usa o serviço do próprio GitHub, onde o repositório já está; o Godot vem do release oficial e fica em cache.
3. **Imagem Docker de terceiros com Godot e GUT:** mais rápido de montar, mas acrescenta uma dependência externa e não controlada.

## Decisão
Opção 2. O workflow `.github/workflows/testes.yml` roda em todo push e pull request:
- `python tools/check_docs.py`;
- o Godot 4.7.2 oficial para Linux (o mesmo da máquina de desenvolvimento), guardado em cache;
- `tools/run_tests.sh`, que importa o projeto e roda o GUT em modo headless; o job falha com teste falhando, erro de script ou erro de análise.

## Justificativa
É a mesma suíte e o mesmo Godot de antes, sem dependência nova de terceiros, e a verificação passa a ficar registrada no próprio PR.

## Consequências
- Um PR só é mesclado com a verificação verde.
- Repositório privado: o GitHub conta os minutos do plano da conta (no plano gratuito, 2.000 minutos por mês). Uma execução leva poucos minutos.
- A ferramenta de captura não roda na integração contínua (precisa de vídeo); a conferência visual continua manual.
- Atualizar o Godot exige mudar `GODOT_VERSION` no workflow junto com o README.
