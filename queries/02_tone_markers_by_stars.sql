-- Subpregunta 2: ¿cambian los marcadores de tono según las estrellas?
-- Dos medidas por marcador, porque las reseñas largas tienen más de todo:
--   pct_*      = % de reseñas que lo contienen al menos una vez (cuenta reseñas, no apariciones)
--   *_per_100w = apariciones por cada 100 palabras, sumando en el grupo (corrige por longitud)
-- Solo reseñas en inglés (las listas de negaciones y contraste son inglesas).
SELECT
    stars,
    count(*) AS n_reviews,
    sum(n_words)::BIGINT AS n_words_total,
    round(100.0 * count(*) FILTER (WHERE n_negations > 0) / count(*), 2) AS pct_with_negation,
    round(100.0 * sum(n_negations) / sum(n_words), 3) AS negations_per_100w,
    round(100.0 * count(*) FILTER (WHERE n_exclamations > 0) / count(*), 2) AS pct_with_exclamation,
    round(100.0 * sum(n_exclamations) / sum(n_words), 3) AS exclamations_per_100w,
    round(100.0 * count(*) FILTER (WHERE n_questions > 0) / count(*), 2) AS pct_with_question,
    round(100.0 * sum(n_questions) / sum(n_words), 3) AS questions_per_100w,
    round(100.0 * count(*) FILTER (WHERE n_caps_words > 0) / count(*), 2) AS pct_with_caps_word,
    round(100.0 * sum(n_caps_words) / sum(n_words), 3) AS caps_words_per_100w,
    round(100.0 * count(*) FILTER (WHERE n_contrast > 0) / count(*), 2) AS pct_with_contrast,
    round(100.0 * sum(n_contrast) / sum(n_words), 3) AS contrast_per_100w
FROM review_features
WHERE lang_guess = 'en'
GROUP BY stars
ORDER BY stars;
