"""
Paso 2: construye la base DuckDB del análisis a partir de los Parquet descargados.

    uv run scripts/02_prepare.py                 # base completa: data/yelp.duckdb (700.000 reseñas)
    uv run scripts/02_prepare.py --sample 10000  # muestra fija para desarrollar: data/yelp_sample.duckdb

Ejecuta en orden los SQL de queries/prepare/. Es el ÚNICO paso que escribe en la base:
el análisis (03_run_queries.py) y el servidor MCP la abren en solo lectura.
"""

import argparse
import os
import sys
import time
from pathlib import Path

import duckdb

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import DATA_DIR, DATABASE_PATH, PREPARE_SQL, RAW_DIR, ROOT, SAMPLE_SEED, format_int


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--sample", type=int, help="quedarse con N reseñas al azar (semilla fija)")
    args = parser.parse_args()

    if not any(RAW_DIR.rglob("*.parquet")):
        sys.exit("No hay datos en data/raw/. Ejecuta antes: uv run scripts/01_download.py")

    # Los SQL usan rutas relativas a la raíz del repositorio.
    os.chdir(ROOT)
    database = DATA_DIR / "yelp_sample.duckdb" if args.sample else DATABASE_PATH
    if database.exists():
        database.unlink()

    steps = sorted(PREPARE_SQL.glob("*.sql"))
    # La muestra se construye en memoria y se copia al final: borrar filas de una base en disco
    # no libera espacio y el fichero de 10.000 reseñas ocuparía casi lo mismo que el completo.
    with duckdb.connect(":memory:" if args.sample else str(database)) as connection:
        for step in steps:
            start = time.time()
            connection.execute(step.read_text(encoding="utf-8"))
            if step.name.startswith("01_") and args.sample:
                # Muestra repetible: misma semilla = mismas reseñas en cualquier equipo.
                connection.execute(f"""
                    DELETE FROM reviews WHERE row_id NOT IN (
                        SELECT row_id FROM reviews USING SAMPLE reservoir({args.sample} ROWS) REPEATABLE ({SAMPLE_SEED}))
                """)
            table = step.stem[3:]
            rows = connection.sql(f"SELECT count(*) FROM {table}").fetchall()[0][0]
            print(f"  [ OK  ] {step.name}: tabla {table} con {format_int(rows)} filas ({time.time() - start:.0f} s)")
        if args.sample:
            connection.execute(f"ATTACH '{database.relative_to(ROOT).as_posix()}' AS target")
            connection.execute("COPY FROM DATABASE memory TO target")
            connection.execute("DETACH target")
        else:
            connection.execute("CHECKPOINT")
    print(f"Base creada: {database.relative_to(ROOT).as_posix()} ({database.stat().st_size / 1e6:.0f} MB)")
    print("Siguiente paso: uv run scripts/03_run_queries.py" + (f" --db {database.relative_to(ROOT).as_posix()} --out results_sample" if args.sample else ""))


if __name__ == "__main__":
    main()
