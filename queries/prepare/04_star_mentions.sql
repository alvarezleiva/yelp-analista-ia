-- Tabla star_mentions: reseñas en inglés donde el autor escribe una nota en el texto
-- con un verbo de puntuar delante ("I give it 3 stars", "deserves two stars", "gets 4 stars").
-- Una fila por reseña con al menos una mención. Sirve para la subpregunta 4.
--
-- Por qué así (validado a mano, ver results/manual_checks/):
--   * Buscar solo "N stars" sin verbo encuentra "a 5 star hotel" o "Yelp gives it 4 stars".
--   * Medias estrellas ("3.5 stars") no se pueden comparar con una nota entera: se marcan (has_half).
--   * zero/no stars se guarda como 0: el autor quería poner menos de 1 y Yelp no lo permite.
--   * has_counterfactual marca menciones con "would", "wish", "if", "not"... delante:
--     "the only reason I won't give 5 stars" NO es la nota que puso.
--   * Los grupos opcionales que no casan devuelven NULL, no '': de ahí los coalesce.
-- La regex va en una macro y no en una tabla: así DuckDB la compila una sola vez
-- (desde una tabla la recompilaba en cada fila y tardaba minutos en vez de segundos).
CREATE OR REPLACE TEMP MACRO star_regex() AS (
        '(.{0,60})\b(?:give|gives|gave|giving|rate|rated|rating|deserves?|award|awarding|earns?|earned|get|gets)\b'
        || '(?:\s+(?:it|this|them|this place|the place|him|her|only|just|a|an|solid|full|my|[\p{L}]+''s))*\s+'
        || '(zero|no|one|two|three|four|five|0|1|2|3|4|5)(\.5| and a half| 1/2)?[ -]stars?\b'
);

CREATE OR REPLACE TABLE star_mentions AS
WITH matched AS (
    SELECT
        r.row_id,
        r.split,
        r.stars,
        -- Una lista por grupo de captura: prefijo (contexto), número y media estrella.
        regexp_extract_all(lower(replace(r.text, '’', '''')), star_regex(), 0) AS full_matches,
        regexp_extract_all(lower(replace(r.text, '’', '''')), star_regex(), 1) AS prefixes,
        regexp_extract_all(lower(replace(r.text, '’', '''')), star_regex(), 2) AS numbers,
        regexp_extract_all(lower(replace(r.text, '’', '''')), star_regex(), 3) AS halves
    FROM reviews AS r
    JOIN review_features AS f USING (row_id)
    WHERE f.lang_guess = 'en'
)
SELECT
    row_id,
    split,
    stars,
    len(numbers) AS n_mentions,
    list_sort(list_distinct(list_transform(numbers, lambda n:
        CASE n WHEN 'zero' THEN 0 WHEN 'no' THEN 0 WHEN 'one' THEN 1 WHEN 'two' THEN 2
               WHEN 'three' THEN 3 WHEN 'four' THEN 4 WHEN 'five' THEN 5 ELSE n::INTEGER END))) AS mentioned_values,
    list_bool_or(list_transform(halves, lambda h: coalesce(h, '') <> '')) AS has_half,
    -- Versión 1 (la del primer análisis). Se conserva para medir cuánto cambia la versión 2.
    list_bool_or(list_transform(prefixes, lambda p: regexp_matches(coalesce(p, ''),
        '\b(would|wish|if|not|never|used to|reason|almost|want|wanted|could|should|can''t|cannot|won''t|wouldn''t|couldn''t|didn''t|don''t)\b'))) AS has_counterfactual_v1,
    -- Versión 2: añade lo que la revisión manual de la versión 1 encontró sin marcar
    -- (results/manual_checks/star_mentions_*_v1.csv):
    --   * negaciones sin apóstrofo ("i didnt give 4 stars") y doesn't/isn't/wasn't;
    --   * notas anteriores o descartadas: originally, previously, considered, debating;
    --   * frases que terminan justo antes del verbo: "was going to [give]", "had started to [rate]",
    --     "prevented me from [giving]", "holding me back from [giving]".
    list_bool_or(list_transform(prefixes, lambda p: regexp_matches(coalesce(p, ''),
        '\b(would|wish|if|not|never|used to|reason|almost|want|wanted|could|should|can''t|cannot|won''t|wouldn''t|couldn''t|didn''t|don''t'
        || '|doesn''t|isn''t|wasn''t|aren''t|didnt|dont|doesnt|wouldnt|couldnt|cant|wont|isnt|wasnt'
        || '|originally|previously|considered|debating)\b'
        -- "was going to" sí; "i am going to give it 2 stars" es su nota (futuro), no se marca.
        || '|\b(was going to|were going to|started to|about to|from)\s*$'))) AS has_counterfactual,
    -- Contexto de la primera mención, para revisarla a mano.
    full_matches[1] AS first_context
FROM matched
WHERE len(numbers) > 0;
