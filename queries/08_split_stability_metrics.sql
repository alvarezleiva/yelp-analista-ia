-- Subpregunta 5a: ¿salen las mismas métricas de las subpreguntas 1 y 2 en train y en test?
-- Mismas definiciones que 01 y 02, calculadas por separado en cada partición.
SELECT
    split,
    stars,
    count(*) AS n_reviews,
    median(n_words) AS median_words,
    round(100.0 * count(*) FILTER (WHERE n_negations > 0) / count(*), 2) AS pct_with_negation,
    round(100.0 * sum(n_negations) / sum(n_words), 3) AS negations_per_100w,
    round(100.0 * count(*) FILTER (WHERE n_exclamations > 0) / count(*), 2) AS pct_with_exclamation,
    round(100.0 * count(*) FILTER (WHERE n_contrast > 0) / count(*), 2) AS pct_with_contrast
FROM review_features
WHERE lang_guess = 'en'
GROUP BY split, stars
ORDER BY split DESC, stars;
