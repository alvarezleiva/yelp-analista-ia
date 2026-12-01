"""
Paso 3: ejecuta todas las consultas de queries/*.sql y guarda cada resultado en results/.

    uv run scripts/03_run_queries.py            # ejecuta, guarda results/*.csv y sus huellas
    uv run scripts/03_run_queries.py --check    # ejecuta y compara con results/fingerprints.json
    uv run scripts/03_run_queries.py --db data/yelp_sample.duckdb --out results_sample   # sobre la muestra

La base se abre en SOLO LECTURA. Cada CSV lleva una huella (SHA-256 de su contenido): si otra
persona repite el análisis y obtiene las mismas huellas, ha obtenido exactamente los mismos resultados.

Reglas de una consulta repetible: ORDER BY completo, sin rutas absolutas, sin azar sin semilla
y números redondeados en el propio SQL.
"""

import argparse
import hashlib
import json
import os
import sys
import time
from pathlib import Path

import duckdb

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import DATABASE_PATH, QUERIES_DIR, ROOT


def fingerprint(csv_text):
    return hashlib.sha256(csv_text.encode("utf-8")).hexdigest()[:16]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--db", default=DATABASE_PATH.relative_to(ROOT).as_posix())
    parser.add_argument("--out", default="results", help="carpeta de salida (relativa al repositorio)")
    parser.add_argument("--check", action="store_true", help="comparar con <out>/fingerprints.json")
    args = parser.parse_args()

    os.chdir(ROOT)  # las consultas usan rutas relativas al repositorio
    if not Path(args.db).exists():
        print(f"[FALLO] No existe {args.db}. Ejecuta antes scripts/01_download.py y scripts/02_prepare.py")
        return 2
    query_files = sorted(QUERIES_DIR.glob("*.sql"))
    out = Path(args.out)
    fingerprints_path = out / "fingerprints.json"

    expected = {}
    if args.check:
        if not fingerprints_path.exists():
            print(f"[FALLO] No existe {fingerprints_path.as_posix()}: ejecuta antes sin --check")
            return 2
        expected = json.loads(fingerprints_path.read_text(encoding="utf-8"))

    out.mkdir(exist_ok=True)
    current, failures = {}, 0
    with duckdb.connect(args.db, read_only=True) as connection:
        for query_file in query_files:
            name = query_file.stem
            start = time.time()
            try:
                frame = connection.sql(query_file.read_text(encoding="utf-8")).df()
            except Exception as error:
                print(f"[FALLO] {name}: error al ejecutar -> {str(error).splitlines()[0][:160]}")
                failures += 1
                continue
            csv_text = frame.to_csv(index=False, lineterminator="\n")
            current[name] = fingerprint(csv_text)
            seconds = f"{time.time() - start:.0f} s"
            if not args.check:
                (out / f"{name}.csv").write_text(csv_text, encoding="utf-8", newline="\n")
                print(f"[ OK  ] {name}: {len(frame)} filas -> {out.as_posix()}/{name}.csv ({seconds})")
            elif expected.get(name) == current[name]:
                print(f"[ OK  ] {name}: coincide ({len(frame)} filas, {seconds})")
            else:
                print(f"[FALLO] {name}: NO coincide con la huella guardada")
                failures += 1

    if args.check:
        missing = sorted(set(expected) - set(current))
        for name in missing:
            print(f"[FALLO] {name}: está en las huellas pero no en queries/")
        failures += len(missing)
        print("\nREPRODUCIBLE" if failures == 0 else f"\nNO REPRODUCIBLE ({failures} problema/s)")
    elif failures == 0:
        fingerprints_path.write_text(json.dumps(current, indent=2) + "\n", encoding="utf-8", newline="\n")
        print(f"Huellas guardadas en {fingerprints_path.as_posix()}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
