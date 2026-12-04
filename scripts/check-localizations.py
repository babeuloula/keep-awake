#!/usr/bin/env python3
"""Vérifie que toutes les chaînes extraites par Xcode sont traduites.

Prend en entrée un ou plusieurs fichiers XLIFF produits par `xcodebuild -exportLocalizations`.
Comme l'export part du code source (extraction par le compilateur) et non des seuls catalogues,
une chaîne ajoutée dans le code mais absente de `Localizable.xcstrings` est aussi détectée.
"""

import sys
import xml.etree.ElementTree as ET

NS = {"x": "urn:oasis:names:tc:xliff:document:1.2"}
UNTRANSLATED_STATES = {"new", "needs-translation", "needs-review-translation", "needs-l10n"}


def untranslated_units(path: str) -> list[str]:
    problems = []
    root = ET.parse(path).getroot()
    for file in root.findall("x:file", NS):
        original = file.get("original", "?")
        language = file.get("target-language", "?")
        for unit in file.iterfind(".//x:trans-unit", NS):
            if unit.get("translate") == "no":
                continue
            target = unit.find("x:target", NS)
            state = target.get("state") if target is not None else None
            if target is None or not (target.text or "").strip() or state in UNTRANSLATED_STATES:
                problems.append(f"{original} [{language}] : « {unit.get('id')} »")
    return problems


def main(paths: list[str]) -> int:
    if not paths:
        print("Usage : check-localizations.py fichier.xliff [...]", file=sys.stderr)
        return 2
    problems = [problem for path in paths for problem in untranslated_units(path)]
    if problems:
        print(f"❌ {len(problems)} chaîne(s) non traduite(s) :")
        for problem in problems:
            print(f"  - {problem}")
        return 1
    print("✅ Toutes les chaînes sont traduites")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
