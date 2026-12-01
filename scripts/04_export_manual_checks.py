"""
Paso 4: exporta muestras fijas para REVISAR A MANO lo que hacen las reglas automáticas.

    uv run scripts/04_export_manual_checks.py           # crea los CSV si no existen
    uv run scripts/04_export_manual_checks.py --force   # los regenera (BORRA las anotaciones)

Crea en results/manual_checks/ cuatro CSV con columnas vacías para anotar:
  star_mentions_sample_v1.csv       60 menciones "usables" sin marca contrafactual (VERSIÓN 1 de la
                                    marca), al azar: ¿es la nota del propio autor? -> is_own_rating
  star_mentions_mismatch_v1.csv     40 de esas menciones (v1) donde la nota NO coincide: ¿por qué? -> cause
                                    Estas dos muestras sirvieron para DESARROLLAR la versión 2 de la marca.
  star_mentions_validation_v2.csv   60 menciones NUEVAS (otra semilla, sin repetir reseñas de las de v1)
                                    con la versión 2 ya congelada: mide su precisión sin hacer trampa.
  language_sample.csv               30 reseñas marcadas como alemán/francés y 30 marcadas como inglés
                                    con muy pocas palabras inglesas: ¿idioma real? -> real_lang

Las muestras son siempre las mismas (orden por hash del row_id con semilla fija).
queries/10_manual_check_summary.sql resume las anotaciones.
"""

import argparse
import os
import sys
from pathlib import Path

import duckdb

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import DATABASE_PATH, RESULTS_DIR, ROOT, SAMPLE_SEED

OUT = RESULTS_DIR / "manual_checks"

# Mismo filtro de "usable" que queries/06 y 07, con la marca contrafactual de cada versión.
SINGLE_VALUE = "NOT m.has_half AND len(list_distinct(list_transform(m.mentioned_values, lambda v: greatest(v, 1)))) = 1"
USABLE_V1 = f"{SINGLE_VALUE} AND NOT m.has_counterfactual_v1"
USABLE_V2 = f"{SINGLE_VALUE} AND NOT m.has_counterfactual"
VALIDATION_SEED = 2026  # distinta de SAMPLE_SEED: la muestra de validación no se parece a la de desarrollo

# Contexto: hasta 250 caracteres antes y 150 después de la mención, en una sola línea.
CONTEXT = """regexp_replace(
    regexp_extract(lower(replace(r.text, '’', '''')), '.{0,250}' || regexp_escape(m.first_context) || '.{0,150}'),
    '\\s+', ' ', 'g')"""

CHECKS = {
    "star_mentions_sample_v1.csv": f"""
        SELECT m.row_id, m.stars AS real_stars, greatest(m.mentioned_values[1], 1) AS mentioned_stars,
               m.first_context AS mention, {CONTEXT} AS context,
               '' AS is_own_rating, '' AS cause, '' AS note
        FROM star_mentions AS m JOIN reviews AS r USING (row_id)
        WHERE {USABLE_V1}
        ORDER BY hash(m.row_id + {SAMPLE_SEED}), m.row_id
        LIMIT 60""",
    "star_mentions_mismatch_v1.csv": f"""
        SELECT m.row_id, m.stars AS real_stars, greatest(m.mentioned_values[1], 1) AS mentioned_stars,
               m.first_context AS mention, {CONTEXT} AS context,
               '' AS is_own_rating, '' AS cause, '' AS note
        FROM star_mentions AS m JOIN reviews AS r USING (row_id)
        WHERE {USABLE_V1} AND greatest(m.mentioned_values[1], 1) <> m.stars
        ORDER BY hash(m.row_id + {SAMPLE_SEED}), m.row_id
        LIMIT 40""",
    "star_mentions_validation_v2.csv": f"""
        SELECT m.row_id, m.stars AS real_stars, greatest(m.mentioned_values[1], 1) AS mentioned_stars,
               m.first_context AS mention, {CONTEXT} AS context,
               '' AS is_own_rating, '' AS cause, '' AS note
        FROM star_mentions AS m JOIN reviews AS r USING (row_id)
        WHERE {USABLE_V2}
          AND m.row_id NOT IN (
              SELECT row_id FROM read_csv('results/manual_checks/star_mentions_sample_v1.csv', header = true)
              UNION ALL
              SELECT row_id FROM read_csv('results/manual_checks/star_mentions_mismatch_v1.csv', header = true))
        ORDER BY hash(m.row_id + {VALIDATION_SEED}), m.row_id
        LIMIT 60""",
    "language_sample.csv": f"""
        (SELECT f.row_id, f.lang_guess, f.n_en_markers, f.n_de_markers, f.n_fr_markers,
                regexp_replace(left(r.text, 200), '\\s+', ' ', 'g') AS text_start, '' AS real_lang
         FROM review_features AS f JOIN reviews AS r USING (row_id)
         WHERE f.lang_guess <> 'en'
         ORDER BY hash(f.row_id + {SAMPLE_SEED}), f.row_id LIMIT 30)
        UNION ALL
        (SELECT f.row_id, f.lang_guess, f.n_en_markers, f.n_de_markers, f.n_fr_markers,
                regexp_replace(left(r.text, 200), '\\s+', ' ', 'g') AS text_start, '' AS real_lang
         FROM review_features AS f JOIN reviews AS r USING (row_id)
         WHERE f.lang_guess = 'en' AND f.n_en_markers <= 1 AND f.n_words >= 10
         ORDER BY hash(f.row_id + {SAMPLE_SEED}), f.row_id LIMIT 30)""",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--force", action="store_true", help="sobrescribir aunque ya estén anotados")
    args = parser.parse_args()

    os.chdir(ROOT)
    OUT.mkdir(parents=True, exist_ok=True)
    with duckdb.connect(str(DATABASE_PATH), read_only=True) as connection:
        for name, query in CHECKS.items():
            path = OUT / name
            if path.exists() and not args.force:
                print(f"[SALTO] {path.relative_to(ROOT).as_posix()} ya existe (puede tener anotaciones). Usa --force para regenerarlo.")
                continue
            frame = connection.sql(query).df()
            frame.to_csv(path, index=False, lineterminator="\n")
            print(f"[ OK  ] {path.relative_to(ROOT).as_posix()}: {len(frame)} filas para revisar a mano")


if __name__ == "__main__":
    main()
