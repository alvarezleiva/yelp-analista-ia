-- Tabla review_terms: una fila por (reseña, palabra) DISTINTA.
-- Sirve para contar en cuántas reseñas aparece una palabra (no cuántas veces se repite).
-- Misma tokenización que review_features. Solo reseñas en inglés (lang_guess = 'en').
CREATE OR REPLACE TABLE review_terms AS
SELECT DISTINCT
    r.row_id,
    r.split,
    r.stars,
    unnest(regexp_extract_all(lower(replace(r.text, '’', '''')), '[\p{L}\p{N}]+(?:''[\p{L}]+)*')) AS term
FROM reviews AS r
JOIN review_features AS f USING (row_id)
WHERE f.lang_guess = 'en';
