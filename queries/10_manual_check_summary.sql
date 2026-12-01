-- Resumen de las revisiones A MANO (results/manual_checks/*.csv, anotados por una persona).
-- No lee la base: lee los CSV anotados que están en el repositorio. Generados con
-- scripts/04_export_manual_checks.py y anotados después; ver la skill comparar-texto-entre-grupos.
--   star_mentions_sample    ¿la mención es la nota del propio autor? (precisión de la extracción)
--   star_mentions_mismatch  ¿por qué no coincide la nota mencionada con la real?
--   language_sample         ¿acierta la detección de idioma?
WITH sample AS (
    SELECT 'star_mentions_sample: is_own_rating' AS check_name, is_own_rating AS category
    FROM read_csv('results/manual_checks/star_mentions_sample.csv', header = true, all_varchar = true)
),
mismatch AS (
    SELECT 'star_mentions_mismatch: cause' AS check_name, cause AS category
    FROM read_csv('results/manual_checks/star_mentions_mismatch.csv', header = true, all_varchar = true)
),
language AS (
    SELECT
        'language_sample: guess=' || lang_guess || CASE WHEN lang_guess = 'en' THEN ' (pocas palabras inglesas)' ELSE '' END AS check_name,
        CASE WHEN real_lang = lang_guess THEN 'correct' ELSE 'wrong: real=' || real_lang END AS category
    FROM read_csv('results/manual_checks/language_sample.csv', header = true, all_varchar = true)
),
all_checks AS (
    SELECT * FROM sample
    UNION ALL SELECT * FROM mismatch
    UNION ALL SELECT * FROM language
)
SELECT
    check_name,
    category,
    count(*) AS n,
    (sum(count(*)) OVER (PARTITION BY check_name))::BIGINT AS n_total,
    round(100.0 * count(*) / sum(count(*)) OVER (PARTITION BY check_name), 1) AS pct
FROM all_checks
GROUP BY check_name, category
ORDER BY check_name, n DESC, category;
