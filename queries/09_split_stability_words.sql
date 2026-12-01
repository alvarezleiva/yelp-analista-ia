-- Subpregunta 5b: ¿las 25 palabras más distintivas de cada extremo son las mismas en train y en test?
-- Mismo método que 03 en cada partición. El soporte mínimo se escala al tamaño de la partición
-- (1.000 sobre ~700.000 reseñas → 1.000 * n_split / n_total), para no exigir lo mismo a test (50.000).
WITH sizes AS (
    SELECT
        split,
        count(*) FILTER (WHERE stars = 1) AS n_1,
        count(*) FILTER (WHERE stars = 5) AS n_5,
        count(*) AS n_split,
        sum(count(*)) OVER () AS n_total
    FROM review_features
    WHERE lang_guess = 'en'
    GROUP BY split
),
doc_freq AS (
    SELECT
        t.split,
        t.term,
        count(*) FILTER (WHERE t.stars = 1) AS df_1,
        count(*) FILTER (WHERE t.stars = 5) AS df_5
    FROM review_terms AS t
    WHERE t.stars IN (1, 5)
    GROUP BY t.split, t.term
),
ranked AS (
    SELECT
        d.split,
        d.term,
        log2((d.df_1 + 1) / (s.n_1 + 1)) - log2((d.df_5 + 1) / (s.n_5 + 1)) AS log2_ratio
    FROM doc_freq AS d
    JOIN sizes AS s USING (split)
    WHERE d.df_1 + d.df_5 >= 1000.0 * s.n_split / s.n_total
),
top_terms AS (
    SELECT split, '1_star' AS typical_of, term
    FROM ranked QUALIFY row_number() OVER (PARTITION BY split ORDER BY log2_ratio DESC, term) <= 25
    UNION ALL
    SELECT split, '5_star' AS typical_of, term
    FROM ranked QUALIFY row_number() OVER (PARTITION BY split ORDER BY log2_ratio ASC, term) <= 25
)
SELECT
    typical_of,
    count(*) FILTER (WHERE split = 'train') AS n_top_train,
    count(*) FILTER (WHERE split = 'test') AS n_top_test,
    count(*) FILTER (WHERE split = 'train' AND term IN (SELECT term FROM top_terms t2 WHERE t2.split = 'test' AND t2.typical_of = tt.typical_of)) AS n_in_both,
    string_agg(term, ', ' ORDER BY term) FILTER (WHERE split = 'train' AND term NOT IN (SELECT term FROM top_terms t2 WHERE t2.split = 'test' AND t2.typical_of = tt.typical_of)) AS only_in_train,
    string_agg(term, ', ' ORDER BY term) FILTER (WHERE split = 'test' AND term NOT IN (SELECT term FROM top_terms t2 WHERE t2.split = 'train' AND t2.typical_of = tt.typical_of)) AS only_in_test
FROM top_terms AS tt
GROUP BY typical_of
ORDER BY typical_of;
