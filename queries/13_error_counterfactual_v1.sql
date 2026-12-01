-- Error detectado (report.md, error 7): la marca contrafactual v1 dejaba pasar hipótesis.
-- La revisión manual de la v1 encontró "was going to give 3", "didnt give 4" (sin apóstrofo),
-- "prevented me from giving 5"... como si fueran la nota del autor. Esta consulta compara la
-- concordancia del subconjunto "limpio" (sin marca) con la v1 y con la v2 sobre las mismas reseñas.
WITH usable AS (
    SELECT
        stars,
        has_counterfactual_v1,
        has_counterfactual,
        greatest(mentioned_values[1], 1) AS mentioned
    FROM star_mentions
    WHERE NOT has_half
      AND len(list_distinct(list_transform(mentioned_values, lambda v: greatest(v, 1)))) = 1
),
versions AS (
    SELECT 'v1' AS version, stars, mentioned FROM usable WHERE NOT has_counterfactual_v1
    UNION ALL
    SELECT 'v2' AS version, stars, mentioned FROM usable WHERE NOT has_counterfactual
)
SELECT
    version,
    count(*) AS n_clean_reviews,
    count(*) FILTER (WHERE mentioned = stars) AS n_exact,
    round(100.0 * count(*) FILTER (WHERE mentioned = stars) / count(*), 2) AS pct_exact,
    count(*) FILTER (WHERE mentioned > stars) AS n_mentioned_higher
FROM versions
GROUP BY version
ORDER BY version;
