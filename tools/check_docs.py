#!/usr/bin/env python3
"""Confere a documentação do repositório.

Verifica:
  1. Links relativos entre arquivos Markdown apontam para arquivos que existem.
  2. Identificadores de regra em docs/REGRAS.md são únicos.
  3. Toda regra citada em documentos, scripts e testes existe em docs/REGRAS.md.
  4. Todo ADR em docs/decisions/ está no índice, e todo item do índice existe.
  5. Nada de privado/ está rastreado pelo Git, e a pasta está ignorada.

Uso: python tools/check_docs.py   (código de saída 1 se houver erro)
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", ".godot", "privado", "addons"}
PREFIXES = "GER|VIS|MOV|CMB|COL|INV|CRI|TRB|CON|PRD|PRG|MUN|SOB|TMP|PER|DIF|ACE"
RULE_REF = re.compile(rf"\b(?:{PREFIXES})-\d{{3}}\b")
RULE_HEADING = re.compile(rf"^###\s+((?:{PREFIXES})-\d{{3}})\b", re.MULTILINE)
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
FENCE = re.compile(r"```.*?```", re.DOTALL)
INLINE_CODE = re.compile(r"`[^`]*`")


def project_files(*suffixes: str) -> list[Path]:
    files = []
    for path in ROOT.rglob("*"):
        if path.is_file() and path.suffix in suffixes:
            if not SKIP_DIRS.intersection(path.relative_to(ROOT).parts):
                files.append(path)
    return sorted(files)


def check_links(errors: list[str]) -> None:
    for md in project_files(".md"):
        text = INLINE_CODE.sub("", FENCE.sub("", md.read_text(encoding="utf-8")))
        for target in LINK.findall(text):
            if target.startswith(("http://", "https://", "mailto:", "#")):
                continue
            path = target.split("#", 1)[0]
            if not (md.parent / path).exists():
                errors.append(f"{md.relative_to(ROOT)}: link quebrado para '{target}'")


def check_rules(errors: list[str]) -> None:
    rules_file = ROOT / "docs" / "REGRAS.md"
    defined = RULE_HEADING.findall(rules_file.read_text(encoding="utf-8"))
    seen: set[str] = set()
    for rule in defined:
        if rule in seen:
            errors.append(f"docs/REGRAS.md: regra duplicada {rule}")
        seen.add(rule)
    for path in project_files(".md", ".gd"):
        for ref in sorted(set(RULE_REF.findall(path.read_text(encoding="utf-8")))):
            if ref not in seen:
                errors.append(f"{path.relative_to(ROOT)}: cita {ref}, que não existe em docs/REGRAS.md")
    print(f"  {len(seen)} regras definidas")


def check_adrs(errors: list[str]) -> None:
    folder = ROOT / "docs" / "decisions"
    index = (folder / "README.md").read_text(encoding="utf-8")
    files = {p.name for p in folder.glob("[0-9][0-9][0-9][0-9]-*.md")}
    listed = set(re.findall(r"\((\d{4}-[^)]+\.md)\)", index))
    for name in sorted(files - listed):
        errors.append(f"docs/decisions/{name}: ausente do índice")
    for name in sorted(listed - files):
        errors.append(f"docs/decisions/README.md: lista {name}, que não existe")
    numbers = sorted(int(n[:4]) for n in files)
    if numbers != list(range(1, len(numbers) + 1)):
        errors.append(f"docs/decisions: numeração com buracos ou repetida: {numbers}")
    print(f"  {len(files)} ADRs")


def check_private(errors: list[str]) -> None:
    try:
        tracked = subprocess.run(["git", "ls-files", "privado"], cwd=ROOT,
                                 capture_output=True, text=True, check=True).stdout.strip()
        ignored = subprocess.run(["git", "check-ignore", "-q", "privado/"], cwd=ROOT).returncode == 0
    except (OSError, subprocess.CalledProcessError):
        print("  Git indisponível: conferência de privado/ pulada")
        return
    if tracked:
        errors.append("privado/ tem arquivos rastreados pelo Git:\n    " + tracked.replace("\n", "\n    "))
    if not ignored:
        errors.append("privado/ não está ignorada pelo .gitignore")


def main() -> int:
    errors: list[str] = []
    for check in (check_links, check_rules, check_adrs, check_private):
        print(f"- {check.__name__}")
        check(errors)
    if errors:
        print(f"\n{len(errors)} problema(s):")
        for error in errors:
            print(f"  * {error}")
        return 1
    print("\nDocumentação OK.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
