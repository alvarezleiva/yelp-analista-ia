-- Error detectado (report.md, error 2): desescapar con replace() encadenados en vez de como JSON.
-- La primera versión hacía replace('\n' -> salto, '\"' -> ", '\\' -> \). Esta consulta compara
-- cuántas reseñas quedan con barras invertidas o escapes \uXXXX con cada método, y la longitud máxima.
-- Pista que delató el error: Yelp limita las reseñas a 5.000 caracteres.
WITH methods AS (
    SELECT
        'replace_chain' AS method,
        replace(replace(replace(text_raw, '\n', chr(10)), '\"', '"'), '\\', '\') AS cleaned
    FROM reviews
    UNION ALL
    SELECT 'json_extract_string' AS method, text AS cleaned
    FROM reviews
)
SELECT
    method,
    count(*) AS n_reviews,
    count(*) FILTER (WHERE contains(cleaned, '\')) AS n_with_backslash,
    count(*) FILTER (WHERE regexp_matches(cleaned, '\\u[0-9a-fA-F]{4}')) AS n_with_unicode_escape,
    max(length(cleaned)) AS max_chars,
    count(*) FILTER (WHERE length(cleaned) > 5000) AS n_over_5000_chars
FROM methods
GROUP BY method
ORDER BY method;
