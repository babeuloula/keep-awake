#!/usr/bin/env python3
"""Échoue si la couverture de lignes de KeepAwakeCore est sous le seuil (spec §11 : ≥ 90 %).

Usage : check-core-coverage.py chemin/vers/codecov.json [seuil]
Le JSON est produit par `swift test --enable-code-coverage` (`swift test --show-codecov-path`).
"""

import json
import sys

CORE_PATH = "/Sources/KeepAwakeCore/"


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__, file=sys.stderr)
        return 2
    threshold = float(argv[1]) if len(argv) > 1 else 90.0
    with open(argv[0]) as handle:
        files = json.load(handle)["data"][0]["files"]

    covered = total = 0
    for file in files:
        if CORE_PATH not in file["filename"]:
            continue
        lines = file["summary"]["lines"]
        covered += lines["covered"]
        total += lines["count"]
        print(f"  {file['filename'].split(CORE_PATH)[-1]:<32} {lines['percent']:6.1f} %")

    if total == 0:
        print("❌ Aucun fichier de KeepAwakeCore dans le rapport de couverture")
        return 1
    percent = 100 * covered / total
    if percent < threshold:
        print(f"❌ Couverture de KeepAwakeCore : {percent:.1f} % (< {threshold:.0f} %)")
        return 1
    print(f"✅ Couverture de KeepAwakeCore : {percent:.1f} % (≥ {threshold:.0f} %)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
