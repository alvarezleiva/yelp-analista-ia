-- Resumen de las revisiones A MANO (results/manual_checks/*.csv). No lee la base: lee los CSV anotados.
-- Generados con scripts/04_export_manual_checks.py y anotados después (ver report.md: quién y cómo).
--   star_mentions_sample_v1       ¿la mención es la nota del propio autor? Marca contrafactual v1 (desarrollo)
--   star_mentions_mismatch_v1     ¿por qué no coincide la nota mencionada con la real? (desarrollo)
--   star_mentions_validation_v2   igual que sample_v1 pero con la marca v2 congelada y reseñas nuevas
--   language_sample               ¿acierta la detección de idioma?
-- ci95_*: intervalo de Wilson al 95 %. Con n = 60 es ancho: una precisión del 80 % puede ser 68-88 %.
CREATE OR REPLACE TEMP MACRO wilson_low(x, n) AS
    100 * ((x / n + 1.9208 / n) - 1.96 * sqrt((x / n) * (1 - x / n) / n + 0.9604 / (n * n))) / (1 + 3.8416 / n);
CREATE OR REPLACE TEMP MACRO wilson_high(x, n) AS
    100 * ((x / n + 1.9208 / n) + 1.96 * sqrt((x / n) * (1 - x / n) / n + 0.9604 / (n * n))) / (1 + 3.8416 / n);

WITH all_checks AS (
    SELECT 'star_mentions_sample_v1: is_own_rating' AS check_name, is_own_rating AS category
    FROM read_csv('results/manual_checks/star_mentions_sample_v1.csv', header = true, all_varchar = true)
    UNION ALL
    SELECT 'star_mentions_validation_v2: is_own_rating', is_own_rating
    FROM read_csv('results/manual_checks/star_mentions_validation_v2.csv', header = true, all_varchar = true)
    UNION ALL
    SELECT 'star_mentions_validation_v2: cause when not own', cause
    FROM read_csv('results/manual_checks/star_mentions_validation_v2.csv', header = true, all_varchar = true)
    WHERE is_own_rating = 'no'
    UNION ALL
    -- Cuando SÍ es la nota del autor: ¿coincide con la etiqueta del dataset?
    SELECT 'star_mentions_validation_v2: own rating vs label', cause
    FROM read_csv('results/manual_checks/star_mentions_validation_v2.csv', header = true, all_varchar = true)
    WHERE is_own_rating = 'yes'
    UNION ALL
    SELECT 'star_mentions_mismatch_v1: cause', cause
    FROM read_csv('results/manual_checks/star_mentions_mismatch_v1.csv', header = true, all_varchar = true)
    UNION ALL
    SELECT
        'language_sample: guess=' || lang_guess || CASE WHEN lang_guess = 'en' THEN ' (pocas palabras inglesas)' ELSE '' END,
        CASE WHEN real_lang = lang_guess THEN 'correct' ELSE 'wrong: real=' || real_lang END
    FROM read_csv('results/manual_checks/language_sample.csv', header = true, all_varchar = true)
),
counted AS (
    SELECT
        check_name,
        category,
        count(*) AS n,
        (sum(count(*)) OVER (PARTITION BY check_name))::BIGINT AS n_total
    FROM all_checks
    GROUP BY check_name, category
)
SELECT
    check_name,
    category,
    n,
    n_total,
    round(100.0 * n / n_total, 1) AS pct,
    round(wilson_low(n::DOUBLE, n_total::DOUBLE), 1) AS ci95_low,
    round(wilson_high(n::DOUBLE, n_total::DOUBLE), 1) AS ci95_high
FROM counted
ORDER BY check_name, n DESC, category;
