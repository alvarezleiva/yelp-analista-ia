-- Tabla reviews: una fila por reseña (700.000 = 650.000 train + 50.000 test).
-- Se ejecuta con scripts/02_prepare.py desde la raíz del repositorio (ruta relativa).
--
-- Decisiones (ver CLAUDE.md y la skill yelp-reviews-data):
--   * stars = label + 1: en el origen la nota va de 0 a 4, no de 1 a 5.
--   * text = text_raw desescapado como cadena JSON. En el origen los saltos de línea son
--     la secuencia literal \n, las comillas son \" y los caracteres no ASCII son é.
--     Envolver el texto entre comillas y leerlo como JSON deshace todos los escapes a la vez.
--   * row_id es estable: primero train y después test, en el orden de los ficheros.
CREATE OR REPLACE TABLE reviews AS
WITH source AS (
    SELECT
        CASE WHEN filename LIKE '%train-%' THEN 'train' ELSE 'test' END AS split,
        file_row_number AS split_row,
        label,
        text AS text_raw
    FROM read_parquet('data/raw/yelp_review_full/*.parquet', filename = true, file_row_number = true)
)
SELECT
    row_number() OVER (ORDER BY split DESC, split_row) AS row_id,
    split,
    split_row,
    label,
    label + 1 AS stars,
    text_raw,
    json_extract_string(('"' || text_raw || '"')::JSON, '$') AS text
FROM source;
