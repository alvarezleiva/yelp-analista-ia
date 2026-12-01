"""
Paso 5: comprueba los resultados por caminos INDEPENDIENTES del SQL del análisis.

    uv run scripts/05_verify.py

Escribe results/verification.csv con una fila por comprobación (expected, observed, status).
Tres tipos de comprobación:
  A. Totales que cuadran entre CSV distintos de results/ (los n de unas consultas y otras).
  B. Recalcular en Python puro, sobre una muestra fija de reseñas, lo que hizo DuckDB:
     desescapado del texto (json.loads), tokenización, negaciones, exclamaciones y menciones de estrellas.
  C. Contar unas palabras clave con otro método (regex sobre el texto) y compararlo con review_terms.
Termina con código 1 si alguna comprobación falla.
"""

import json
import os
import re
import sys
from pathlib import Path

import duckdb
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import DATABASE_PATH, RESULTS_DIR, ROOT, SAMPLE_SEED

VERIFY_SAMPLE = 5_000
rows = []


def check(name, expected, observed, ok=None):
    ok = (expected == observed) if ok is None else ok
    rows.append({"check": name, "expected": expected, "observed": observed, "status": "PASS" if ok else "FAIL"})
    print(f"[{'PASS' if ok else 'FAIL'}] {name}: esperado {expected}, obtenido {observed}")


def result(name):
    return pd.read_csv(RESULTS_DIR / f"{name}.csv")


# --- Réplica en Python de las definiciones de queries/prepare/02_review_features.sql ---------
TOKEN = re.compile(r"[^\W_]+(?:'[^\W\d_]+)*")  # equivalente a [\p{L}\p{N}]+(?:'\p{L}+)*
NEGATIONS = {"not", "no", "never", "nothing", "nobody", "none", "nowhere", "neither", "nor", "cannot",
             "dont", "didnt", "doesnt", "isnt", "wasnt", "werent", "arent", "cant", "couldnt",
             "wouldnt", "shouldnt", "wont", "havent", "hasnt", "hadnt", "aint"}
CONTRAST = {"but", "however", "although", "though"}
CAPS = re.compile(r"\b[A-Z]{3,}\b")
STAR = re.compile(
    r"(.{0,60})\b(?:give|gives|gave|giving|rate|rated|rating|deserves?|award|awarding|earns?|earned|get|gets)\b"
    r"(?:\s+(?:it|this|them|this place|the place|him|her|only|just|a|an|solid|full|my|[^\W\d_]+'s))*\s+"
    r"(zero|no|one|two|three|four|five|0|1|2|3|4|5)(\.5| and a half| 1/2)?[ -]stars?\b")


def python_features(raw):
    text = json.loads('"' + raw + '"')
    tokens = TOKEN.findall(text.replace("’", "'").lower())
    return {
        "text": text,
        "n_words": len(tokens),
        "n_negations": sum(t in NEGATIONS or t.endswith("n't") for t in tokens),
        "n_contrast": sum(t in CONTRAST for t in tokens),
        "n_exclamations": text.count("!"),
        "n_caps_words": len(CAPS.findall(text)),
        "has_star_mention": bool(STAR.search(text.replace("’", "'").lower())),
    }


def main():
    os.chdir(ROOT)

    # --- A. Totales que cuadran -----------------------------------------------------------------
    counts = result("00_profile_counts")
    length = result("01_length_by_stars")
    funnel = result("05_star_mentions_by_stars")
    agreement = result("06_star_mentions_agreement").set_index("subset")
    confusion = result("07_star_mentions_confusion")
    split_metrics = result("08_split_stability_metrics")
    quality = result("00_profile_quality").iloc[0]

    check("A1 total de reseñas = 650.000 + 50.000", 700_000, int(counts["n_reviews"].sum()))
    per_star = counts.groupby("stars")["n_reviews"].sum()
    check("A2 cada nota tiene 140.000 reseñas (dataset balanceado)", True, bool((per_star == 140_000).all()))
    check("A3 en + de + fr = total", 700_000, int(counts[["n_en", "n_de", "n_fr"]].sum().sum()))
    en_per_star = counts.groupby("stars")["n_en"].sum()
    check("A4 n de 01_length = reseñas en inglés de 00", en_per_star.tolist(), length["n_reviews"].tolist())
    check("A5 n_en de 05 = n de 01", length["n_reviews"].tolist(), funnel["n_en"].tolist())
    check("A6 train + test de 08 = n de 01", length["n_reviews"].tolist(),
          split_metrics.groupby("stars")["n_reviews"].sum().tolist())
    check("A7 usables de 05 = all_usable de 06", int(funnel["n_usable"].sum()), int(agreement.loc["all_usable", "n_reviews"]))
    check("A8 contrafactual + no contrafactual = all_usable de 06", int(agreement.loc["all_usable", "n_reviews"]),
          int(agreement.loc["counterfactual", "n_reviews"] + agreement.loc["no_counterfactual", "n_reviews"]))
    check("A9 total de la matriz 07 = no_counterfactual de 06", int(agreement.loc["no_counterfactual", "n_reviews"]),
          int(confusion["n_reviews"].sum()))
    check("A10 matriz 07: exactas (diagonal) = n_exact de 06", int(agreement.loc["no_counterfactual", "n_exact"]),
          int(confusion.query("real_stars == mentioned_stars")["n_reviews"].sum()))
    check("A11 texto desescapado: longitud máxima = 5.000 (límite de Yelp)", 5000, int(quality["max_chars_clean"]))

    # --- B. Recalcular en Python sobre una muestra fija -------------------------------------------
    with duckdb.connect(str(DATABASE_PATH), read_only=True) as connection:
        sample = connection.sql(f"""
            SELECT r.row_id, r.text_raw, r.text, f.n_words, f.n_negations, f.n_contrast, f.n_exclamations,
                   f.n_caps_words, f.lang_guess, (m.row_id IS NOT NULL) AS has_star_mention
            FROM reviews AS r
            JOIN review_features AS f USING (row_id)
            LEFT JOIN star_mentions AS m USING (row_id)
            ORDER BY hash(r.row_id + {SAMPLE_SEED}), r.row_id
            LIMIT {VERIFY_SAMPLE}
        """).df()

        python = pd.DataFrame([python_features(raw) for raw in sample["text_raw"]])
        check(f"B1 desescapado: texto DuckDB = json.loads de Python (n={VERIFY_SAMPLE})", VERIFY_SAMPLE,
              int((python["text"] == sample["text"]).sum()))
        for column in ["n_words", "n_negations", "n_contrast", "n_exclamations", "n_caps_words"]:
            same = int((python[column] == sample[column]).sum())
            # Tolerancia del 0,5 %: \p{L} (DuckDB/RE2) y \w (Python) difieren en algún signo diacrítico raro.
            check(f"B2 {column}: filas iguales DuckDB vs Python (n={VERIFY_SAMPLE}, tolerancia 0,5 %)",
                  f">= {int(VERIFY_SAMPLE * 0.995)}", same, ok=same >= VERIFY_SAMPLE * 0.995)
        en = sample["lang_guess"] == "en"
        same = int((python.loc[en, "has_star_mention"] == sample.loc[en, "has_star_mention"]).sum())
        check(f"B3 mención de estrellas: misma decisión DuckDB vs Python (reseñas en inglés, n={int(en.sum())})",
              int(en.sum()), same)

        # --- C. Otro método de conteo para palabras del informe ----------------------------------
        words = result("03_distinctive_words")
        for term in ["worst", "rude", "delicious", "amazing"]:
            row = words[words["term"] == term].iloc[0]
            observed = connection.sql(f"""
                SELECT count(*) FILTER (WHERE r.stars = 1), count(*) FILTER (WHERE r.stars = 5)
                FROM reviews AS r JOIN review_features AS f USING (row_id)
                WHERE f.lang_guess = 'en' AND regexp_matches(lower(r.text), '(^|[^\\p{{L}}\\p{{N}}''])' || '{term}' || '($|[^\\p{{L}}\\p{{N}}''])')
            """).fetchall()[0]
            # Pequeñas diferencias esperables: "worst's" o "rude'" son otro token para review_terms.
            for stars, df_col, value in [(1, "df_1", observed[0]), (5, "df_5", observed[1])]:
                expected = int(row[df_col])
                ok = abs(value - expected) <= max(5, 0.01 * expected)
                check(f"C1 '{term}' en reseñas de {stars}★: review_terms vs regex sobre el texto (tolerancia 1 %)",
                      expected, int(value), ok=ok)

    out = RESULTS_DIR / "verification.csv"
    pd.DataFrame(rows).to_csv(out, index=False, lineterminator="\n")
    failures = sum(r["status"] == "FAIL" for r in rows)
    print(f"\n{len(rows) - failures}/{len(rows)} comprobaciones correctas -> {out.relative_to(ROOT).as_posix()}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
