-- Subpregunta 4b: cuando el texto menciona una nota, ¿coincide con la nota real?
-- Solo reseñas "usables" (ver 05): una sola nota mencionada y sin medias estrellas.
-- Se separa por has_counterfactual (versión 2: would / wish / if / not / didnt / was going to /
-- ...from delante de la mención), porque "the only reason I won't give 5 stars" no es la nota que puso.
-- ci95_*: intervalo de confianza de Wilson al 95 % para pct_exact (cuánto podría variar con otra muestra).
CREATE OR REPLACE TEMP MACRO wilson_low(x, n) AS
    100 * ((x / n + 1.9208 / n) - 1.96 * sqrt((x / n) * (1 - x / n) / n + 0.9604 / (n * n))) / (1 + 3.8416 / n);
CREATE OR REPLACE TEMP MACRO wilson_high(x, n) AS
    100 * ((x / n + 1.9208 / n) + 1.96 * sqrt((x / n) * (1 - x / n) / n + 0.9604 / (n * n))) / (1 + 3.8416 / n);

WITH usable AS (
    SELECT
        stars,
        has_counterfactual,
        greatest(mentioned_values[1], 1) AS mentioned
    FROM star_mentions
    WHERE NOT has_half
      AND len(list_distinct(list_transform(mentioned_values, lambda v: greatest(v, 1)))) = 1
),
subsets AS (
    SELECT 'all_usable' AS subset, * FROM usable
    UNION ALL
    SELECT CASE WHEN has_counterfactual THEN 'counterfactual' ELSE 'no_counterfactual' END, * FROM usable
),
counted AS (
    SELECT
        subset,
        count(*) AS n_reviews,
        count(*) FILTER (WHERE mentioned = stars) AS n_exact,
        count(*) FILTER (WHERE abs(mentioned - stars) <= 1) AS n_within_1,
        count(*) FILTER (WHERE mentioned > stars) AS n_mentioned_higher,
        count(*) FILTER (WHERE mentioned < stars) AS n_mentioned_lower
    FROM subsets
    GROUP BY subset
)
SELECT
    subset,
    n_reviews,
    n_exact,
    round(100.0 * n_exact / n_reviews, 2) AS pct_exact,
    round(wilson_low(n_exact::DOUBLE, n_reviews::DOUBLE), 2) AS ci95_low,
    round(wilson_high(n_exact::DOUBLE, n_reviews::DOUBLE), 2) AS ci95_high,
    n_within_1,
    round(100.0 * n_within_1 / n_reviews, 2) AS pct_within_1,
    n_mentioned_higher,
    n_mentioned_lower
FROM counted
ORDER BY subset;
