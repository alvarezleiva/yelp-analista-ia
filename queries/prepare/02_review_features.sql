-- Tabla review_features: rasgos del texto calculados UNA vez por reseña.
-- Todas las consultas de análisis parten de aquí, así todas cuentan igual.
--
-- Tokenización: minúsculas, apóstrofo tipográfico ’ convertido a ', y palabras = secuencias de
-- letras o números con apóstrofos internos (don't, i'm). \p{L} acepta letras con tilde (café).
CREATE OR REPLACE TABLE review_features AS
WITH tokenized AS (
    SELECT
        row_id,
        split,
        stars,
        text,
        regexp_extract_all(lower(replace(text, '’', '''')), '[\p{L}\p{N}]+(?:''[\p{L}]+)*') AS tokens
    FROM reviews
),
counted AS (
    SELECT
        row_id,
        split,
        stars,
        length(text) AS n_chars,
        len(tokens) AS n_words,
        length(text) - length(replace(text, '!', '')) AS n_exclamations,
        length(text) - length(replace(text, '?', '')) AS n_questions,
        -- "Gritos": palabras de 3 o más letras todas en mayúsculas (incluye siglas como BBQ: ver limitaciones).
        len(regexp_extract_all(text, '\b[A-Z]{3,}\b')) AS n_caps_words,
        -- Negaciones: formas con n't (didn't), sin apóstrofo (didnt) y palabras negativas.
        len(list_filter(tokens, lambda t:
            t IN ('not', 'no', 'never', 'nothing', 'nobody', 'none', 'nowhere', 'neither', 'nor', 'cannot',
                  'dont', 'didnt', 'doesnt', 'isnt', 'wasnt', 'werent', 'arent', 'cant', 'couldnt',
                  'wouldnt', 'shouldnt', 'wont', 'havent', 'hasnt', 'hadnt', 'aint')
            OR t LIKE '%n''t')) AS n_negations,
        len(list_filter(tokens, lambda t: t IN ('but', 'however', 'although', 'though'))) AS n_contrast,
        -- Marcadores de idioma para separar reseñas en alemán o francés (Karlsruhe, Montreal...).
        len(list_filter(tokens, lambda t: t IN ('the', 'and', 'is', 'was', 'it', 'to', 'of', 'for', 'with',
            'this', 'that', 'my', 'we', 'they', 'you', 'but', 'not', 'very', 'i', 'a', 'in', 'on', 'are'))) AS n_en_markers,
        len(list_filter(tokens, lambda t: t IN ('der', 'die', 'das', 'und', 'ist', 'nicht', 'mit', 'ich', 'wir',
            'sehr', 'ein', 'eine', 'auch', 'war', 'zu', 'den', 'für', 'sind', 'auf'))) AS n_de_markers,
        len(list_filter(tokens, lambda t: t IN ('le', 'la', 'les', 'et', 'est', 'très', 'pas', 'nous', 'je',
            'une', 'des', 'pour', 'avec', 'du', 'au', 'mais', 'c''est', 'sont', 'il', 'qui'))) AS n_fr_markers
    FROM tokenized
)
SELECT
    *,
    CASE
        WHEN n_de_markers >= 2 AND n_de_markers > n_en_markers THEN 'de'
        WHEN n_fr_markers >= 2 AND n_fr_markers > n_en_markers THEN 'fr'
        ELSE 'en'
    END AS lang_guess
FROM counted;
