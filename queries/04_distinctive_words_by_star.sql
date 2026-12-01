-- Subpregunta 3b: ¿cómo evolucionan en las notas intermedias (2, 3, 4) las 10 palabras más
-- distintivas de cada extremo? % de reseñas de cada nota que contienen la palabra.
-- Repite el cálculo de 03_distinctive_words.sql para no depender de su CSV.
WITH group_sizes AS (
    SELECT stars, count(*) AS n_reviews
    FROM review_features
    WHERE lang_guess = 'en'
    GROUP BY stars
),
extremes AS (
    SELECT
        term,
        log2((count(*) FILTER (WHERE stars = 1) + 1) / (max(g1.n_reviews) + 1))
          - log2((count(*) FILTER (WHERE stars = 5) + 1) / (max(g5.n_reviews) + 1)) AS log2_ratio
    FROM review_terms
    CROSS JOIN (SELECT n_reviews FROM group_sizes WHERE stars = 1) AS g1
    CROSS JOIN (SELECT n_reviews FROM group_sizes WHERE stars = 5) AS g5
    WHERE stars IN (1, 5)
    GROUP BY term
    HAVING count(*) >= 1000
),
selected AS (
    SELECT term, '1_star' AS typical_of, row_number() OVER (ORDER BY log2_ratio DESC, term) AS rank
    FROM extremes QUALIFY rank <= 10
    UNION ALL
    SELECT term, '5_star' AS typical_of, row_number() OVER (ORDER BY log2_ratio ASC, term) AS rank
    FROM extremes QUALIFY rank <= 10
)
SELECT
    s.typical_of,
    s.rank,
    s.term,
    g.stars,
    count(t.row_id) AS n_reviews_with_term,
    g.n_reviews,
    round(100.0 * count(t.row_id) / g.n_reviews, 2) AS pct_reviews_with_term,
    -- Nota en la que la palabra alcanza su máximo %: ¿es de verdad el extremo (1 o 5)?
    arg_max(g.stars, count(t.row_id) / g.n_reviews) OVER (PARTITION BY s.typical_of, s.term) AS peak_stars
FROM selected AS s
CROSS JOIN group_sizes AS g
LEFT JOIN review_terms AS t ON t.term = s.term AND t.stars = g.stars
GROUP BY s.typical_of, s.rank, s.term, g.stars, g.n_reviews
ORDER BY s.typical_of, s.rank, g.stars;
