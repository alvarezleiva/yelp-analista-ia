-- Perfil de calidad del texto: nulos, duplicados y escapes del formato de origen.
-- Una fila con una métrica por columna. Respalda las trampas de CLAUDE.md y de la skill del dataset.
SELECT
    count(*) AS n_reviews,
    count(*) FILTER (WHERE r.text_raw IS NULL) AS n_null_text,
    count(*) FILTER (WHERE trim(r.text) = '') AS n_empty_text,
    count(DISTINCT r.text_raw) AS n_distinct_raw_text,
    count(DISTINCT lower(regexp_replace(trim(r.text), '\s+', ' ', 'g'))) AS n_distinct_normalized_text,
    count(*) FILTER (WHERE contains(r.text_raw, '\n')) AS n_raw_with_literal_backslash_n,
    count(*) FILTER (WHERE contains(r.text_raw, '\"')) AS n_raw_with_escaped_quote,
    count(*) FILTER (WHERE contains(r.text_raw, '\u')) AS n_raw_with_unicode_escape,
    count(*) FILTER (WHERE contains(r.text, chr(10))) AS n_clean_with_real_newline,
    max(length(r.text_raw)) AS max_chars_raw,
    max(length(r.text)) AS max_chars_clean,
    count(*) FILTER (WHERE f.n_words <= 3) AS n_three_words_or_less,
    min(r.label) AS min_label,
    max(r.label) AS max_label
FROM reviews AS r
JOIN review_features AS f USING (row_id);
