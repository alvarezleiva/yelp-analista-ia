-- Subpregunta 4b: cuando el texto menciona una nota, ¿coincide con la nota real?
-- Solo reseñas "usables" (ver 05): una sola nota mencionada y sin medias estrellas.
-- Se separa por has_counterfactual (would / wish / if / not / reason... delante de la mención),
-- porque "the only reason I won't give 5 stars" no es la nota que puso el autor.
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
)
SELECT
    subset,
    count(*) AS n_reviews,
    count(*) FILTER (WHERE mentioned = stars) AS n_exact,
    round(100.0 * count(*) FILTER (WHERE mentioned = stars) / count(*), 2) AS pct_exact,
    count(*) FILTER (WHERE abs(mentioned - stars) <= 1) AS n_within_1,
    round(100.0 * count(*) FILTER (WHERE abs(mentioned - stars) <= 1) / count(*), 2) AS pct_within_1,
    count(*) FILTER (WHERE mentioned > stars) AS n_mentioned_higher,
    count(*) FILTER (WHERE mentioned < stars) AS n_mentioned_lower
FROM subsets
GROUP BY subset
ORDER BY subset;
