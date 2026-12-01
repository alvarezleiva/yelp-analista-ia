-- Subpregunta 1: ¿cambia la longitud de la reseña (en palabras) según las estrellas?
-- Solo reseñas en inglés. Mediana y cuartiles porque la distribución es muy asimétrica
-- (de 1 palabra a ~1.000); la media se muestra solo para ver cuánto la estiran las largas.
SELECT
    stars,
    count(*) AS n_reviews,
    quantile_cont(n_words, 0.25) AS q1_words,
    median(n_words) AS median_words,
    quantile_cont(n_words, 0.75) AS q3_words,
    round(avg(n_words), 1) AS mean_words,
    median(n_chars) AS median_chars,
    round(100.0 * count(*) FILTER (WHERE n_words >= 300) / count(*), 2) AS pct_300_words_or_more
FROM review_features
WHERE lang_guess = 'en'
GROUP BY stars
ORDER BY stars;
