-- Subpregunta 4a: ¿cuántas reseñas escriben una nota en el texto, y cuántas se pueden comparar?
-- Embudo por nota real:
--   n_en              reseñas en inglés (donde se busca la mención)
--   n_with_mention    con al menos una mención "verbo + N stars" (tabla star_mentions)
--   n_half            descartadas: alguna mención es de media estrella (3.5 stars)
--   n_multi_value     descartadas: menciona notas distintas ("used to give 5 stars, now 2")
--   n_usable          las que entran en la comparación de 06 y 07
-- zero/no stars cuenta como 1: es lo mínimo que Yelp permite.
WITH mentions AS (
    SELECT
        stars,
        has_half,
        len(list_distinct(list_transform(mentioned_values, lambda v: greatest(v, 1)))) AS n_values
    FROM star_mentions
),
en AS (
    SELECT stars, count(*) AS n_en
    FROM review_features
    WHERE lang_guess = 'en'
    GROUP BY stars
)
SELECT
    en.stars,
    en.n_en,
    count(m.stars) AS n_with_mention,
    round(100.0 * count(m.stars) / en.n_en, 2) AS pct_with_mention,
    count(*) FILTER (WHERE m.has_half) AS n_half,
    count(*) FILTER (WHERE NOT m.has_half AND m.n_values > 1) AS n_multi_value,
    count(*) FILTER (WHERE NOT m.has_half AND m.n_values = 1) AS n_usable
FROM en
LEFT JOIN mentions AS m USING (stars)
GROUP BY en.stars, en.n_en
ORDER BY en.stars;
