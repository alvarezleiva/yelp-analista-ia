"""Rutas y ajustes compartidos por todos los scripts. Todas las rutas son relativas al repositorio."""

import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
RAW_DIR = DATA_DIR / "raw"
DATABASE_PATH = DATA_DIR / "yelp.duckdb"
QUERIES_DIR = ROOT / "queries"
PREPARE_SQL = QUERIES_DIR / "prepare"
RESULTS_DIR = ROOT / "results"

DATASET = "Yelp/yelp_review_full"
# Commit fijo del dataset en Hugging Face: si el autor lo cambia, nuestra descarga no cambia.
DATASET_REVISION = "c1f9ee939b7d05667af864ee1cb066393154bf85"
FILES = {
    "train": "yelp_review_full/train-00000-of-00001.parquet",
    "test": "yelp_review_full/test-00000-of-00001.parquet",
}
# Filas esperadas según la ficha del dataset. Si no cuadran, la descarga está mal.
EXPECTED_ROWS = {"train": 650_000, "test": 50_000}

# Muestra fija para desarrollar sin cargar todo (misma semilla = mismas filas en cualquier equipo).
SAMPLE_ROWS = 10_000
SAMPLE_SEED = 42

os.environ.setdefault("HF_HUB_DISABLE_SYMLINKS_WARNING", "1")

# Las consolas antiguas de Windows rompen con tildes.
try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass


def format_int(number):
    """Separador de miles español: 650.000."""
    return f"{number:,}".replace(",", ".")
