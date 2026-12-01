-- Subpregunta 4c: matriz de confusión nota real × nota mencionada.
-- Solo reseñas usables y SIN marca contrafactual (el subconjunto más limpio de 06).
-- pct_of_real_stars = % dentro de cada nota real (las filas de la matriz suman 100).
WITH usable AS (
    SELECT
        stars,
        greatest(mentioned_values[1], 1) AS mentioned
    FROM star_mentions
    WHERE NOT has_half
      AND NOT has_counterfactual
      AND len(list_distinct(list_transform(mentioned_values, lambda v: greatest(v, 1)))) = 1
),
grid AS (
    SELECT s.stars, m.mentioned
    FROM range(1, 6) AS s(stars)
    CROSS JOIN range(1, 6) AS m(mentioned)
)
SELECT
    g.stars AS real_stars,
    g.mentioned AS mentioned_stars,
    count(u.stars) AS n_reviews,
    (sum(count(u.stars)) OVER (PARTITION BY g.stars))::BIGINT AS n_real_stars,
    round(100.0 * count(u.stars) / sum(count(u.stars)) OVER (PARTITION BY g.stars), 2) AS pct_of_real_stars
FROM grid AS g
LEFT JOIN usable AS u ON u.stars = g.stars AND u.mentioned = g.mentioned
GROUP BY g.stars, g.mentioned
ORDER BY g.stars, g.mentioned;
