-- Error detectado (report.md, error 1): tokenizar text_raw en vez de text.
-- Compara las 15 palabras en más reseñas con cada versión del texto, sobre una muestra
-- determinista (row_id múltiplo de 20 = 35.000 reseñas). Con text_raw aparecen "n" (del \n literal)
-- y trozos de \u00e9 entre las palabras más frecuentes.
WITH sample AS (
    SELECT row_id, text_raw, text
    FROM reviews
    WHERE row_id % 20 = 0
),
tokens AS (
    SELECT DISTINCT 'text_raw' AS source, row_id,
        unnest(regexp_extract_all(lower(text_raw), '[\p{L}\p{N}]+(?:''[\p{L}]+)*')) AS term
    FROM sample
    UNION ALL
    SELECT DISTINCT 'text' AS source, row_id,
        unnest(regexp_extract_all(lower(replace(text, '’', '''')), '[\p{L}\p{N}]+(?:''[\p{L}]+)*')) AS term
    FROM sample
),
ranked AS (
    SELECT
        source,
        term,
        count(*) AS n_reviews_with_term,
        (SELECT count(*) FROM sample) AS n_sample,
        row_number() OVER (PARTITION BY source ORDER BY count(*) DESC, term) AS rank
    FROM tokens
    GROUP BY source, term
)
SELECT source, rank, term, n_reviews_with_term, n_sample
FROM ranked
WHERE rank <= 15 OR term IN ('n', 'u00e9', 'caf')
ORDER BY source, rank;
