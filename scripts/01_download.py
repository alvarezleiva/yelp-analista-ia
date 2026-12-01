"""
Paso 1: descarga los Parquet de Yelp/yelp_review_full desde Hugging Face.

    uv run scripts/01_download.py

Descarga una revisión fija del dataset en data/raw/ y comprueba que cada fichero
tiene el número de filas esperado. Si ya están descargados, no los vuelve a bajar.
"""

import sys
from pathlib import Path

import duckdb
from huggingface_hub import hf_hub_download

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import DATASET, DATASET_REVISION, EXPECTED_ROWS, FILES, RAW_DIR, ROOT, format_int


def main():
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    failures = 0
    for split, remote_name in FILES.items():
        print(f"Descargando {split} ({remote_name})...")
        path = Path(hf_hub_download(DATASET, remote_name, repo_type="dataset",
                                    revision=DATASET_REVISION, local_dir=RAW_DIR))
        rows = duckdb.sql(f"SELECT count(*) FROM read_parquet('{path.as_posix()}')").fetchall()[0][0]
        ok = rows == EXPECTED_ROWS[split]
        failures += not ok
        print(f"  [{' OK  ' if ok else 'FALLO'}] {path.relative_to(ROOT).as_posix()}: "
              f"{format_int(rows)} filas (esperadas {format_int(EXPECTED_ROWS[split])})")
    if failures:
        sys.exit("La descarga no tiene las filas esperadas. Borra data/raw/ y vuelve a ejecutar.")
    print("Descarga correcta. Siguiente paso: uv run scripts/02_prepare.py")


if __name__ == "__main__":
    main()
