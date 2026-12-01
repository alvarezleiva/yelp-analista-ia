-- Perfil: reseñas por partición y nota, y cuántas quedan en cada idioma estimado.
-- Base de todos los n del informe. Comprueba que el dataset está balanceado (no es Yelp real).
SELECT
    f.split,
    f.stars,
    count(*) AS n_reviews,
    count(*) FILTER (WHERE f.lang_guess = 'en') AS n_en,
    count(*) FILTER (WHERE f.lang_guess = 'de') AS n_de,
    count(*) FILTER (WHERE f.lang_guess = 'fr') AS n_fr
FROM review_features AS f
GROUP BY f.split, f.stars
ORDER BY f.split DESC, f.stars;
