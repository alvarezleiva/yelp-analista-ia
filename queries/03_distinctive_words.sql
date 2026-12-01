-- Subpregunta 3a: palabras que más distinguen las reseñas de 1 estrella de las de 5.
-- Método (skill comparar-texto-entre-grupos):
--   * Frecuencia de DOCUMENTO: en cuántas reseñas aparece la palabra (review_terms ya es DISTINCT).
--   * log2_ratio = log2( (df_1 + 1) / (n_1 + 1) ) - log2( (df_5 + 1) / (n_5 + 1) )
--     > 0 típica de 1 estrella, < 0 típica de 5. El +1 evita dividir por cero.
--   * Soporte mínimo: la palabra aparece en al menos 1.000 reseñas de 1★ y 5★ juntas.
--     Sin este filtro ganan palabras rarísimas (nombres propios, erratas) con ratios enormes.
--   * Top 25 por cada lado. Empates resueltos por orden alfabético para que sea repetible.
WITH group_sizes AS (
    SELECT
        count(*) FILTER (WHERE stars = 1) AS n_1,
        count(*) FILTER (WHERE stars = 5) AS n_5
    FROM review_features
    WHERE lang_guess = 'en'
),
doc_freq AS (
    SELECT
        term,
        count(*) FILTER (WHERE stars = 1) AS df_1,
        count(*) FILTER (WHERE stars = 5) AS df_5
    FROM review_terms
    WHERE stars IN (1, 5)
    GROUP BY term
    HAVING count(*) >= 1000
),
scored AS (
    SELECT
        d.term,
        d.df_1,
        g.n_1,
        round(100.0 * d.df_1 / g.n_1, 2) AS pct_1,
        d.df_5,
        g.n_5,
        round(100.0 * d.df_5 / g.n_5, 2) AS pct_5,
        round(log2((d.df_1 + 1) / (g.n_1 + 1)) - log2((d.df_5 + 1) / (g.n_5 + 1)), 3) AS log2_ratio
    FROM doc_freq AS d
    CROSS JOIN group_sizes AS g
),
ranked AS (
    SELECT
        *,
        row_number() OVER (ORDER BY log2_ratio DESC, term) AS rank_1_star,
        row_number() OVER (ORDER BY log2_ratio ASC, term) AS rank_5_star
    FROM scored
)
SELECT
    CASE WHEN rank_1_star <= 25 THEN '1_star' ELSE '5_star' END AS typical_of,
    CASE WHEN rank_1_star <= 25 THEN rank_1_star ELSE rank_5_star END AS rank,
    term, df_1, n_1, pct_1, df_5, n_5, pct_5, log2_ratio
FROM ranked
WHERE rank_1_star <= 25 OR rank_5_star <= 25
ORDER BY typical_of, rank;
