---
name: yelp-reviews-data
description: Conocimiento del dataset Yelp/yelp_review_full (700.000 reseñas con nota de 1 a 5): tablas y columnas de data/yelp.duckdb, calidad del texto, trampas (label 0-4, texto escapado como JSON, balanceo artificial, reseñas en otros idiomas) y limitaciones. Úsala siempre que una pregunta toque las reseñas, sus notas o su texto, antes de escribir SQL.
---

# Dataset Yelp/yelp_review_full

Una fila = una reseña de Yelp del Yelp Dataset Challenge de 2015 (Zhang, Zhao y LeCun, 2015).
Origen: Hugging Face `Yelp/yelp_review_full`, revisión `c1f9ee93`. Licencia: términos de Yelp, uso no comercial.

## Cifras de referencia (comprobadas, ver `results/00_*.csv`)
| Dato | Valor |
|---|---|
| Reseñas | 700.000 (train 650.000 + test 50.000) |
| Por nota | 140.000 exactas en cada una de 1 a 5 (130.000 train + 10.000 test) |
| Texto nulo o vacío | 0 |
| Textos idénticos | 0 en bruto; tras normalizar mayúsculas y espacios quedan 699.860 distintos (140 repetidos) |
| En inglés (`lang_guess = 'en'`) | 695.952 · alemán 1.303 · francés 2.745 |
| Longitud máxima del texto limpio | 5.000 caracteres (el límite de Yelp: si sale más, el texto no está bien desescapado) |
| Reseñas de 3 palabras o menos | 1.844 |

Si un cálculo tuyo contradice esta tabla, revisa el cálculo antes de seguir.

## Tablas en `data/yelp.duckdb`
- `reviews`: `row_id` (clave), `split` (train/test), `split_row`, `label` (0-4), `stars` (= label + 1), `text_raw`, `text`.
- `review_features`: rasgos por reseña ya calculados con UNA definición común (ver `queries/prepare/02_review_features.sql`):
  `n_chars`, `n_words`, `n_exclamations`, `n_questions`, `n_caps_words`, `n_negations`, `n_contrast`,
  `n_en_markers`, `n_de_markers`, `n_fr_markers`, `lang_guess`.
- `review_terms`: (`row_id`, `split`, `stars`, `term`) DISTINCT, solo reseñas en inglés. 60.095.929 filas.
- `star_mentions`: reseñas en inglés con "verbo + N stars" en el texto. `mentioned_values` (lista; 0 = "zero/no stars"), `has_counterfactual_v1` (primera versión de la marca),
  `has_half` (3.5 stars), `has_counterfactual` (would/wish/if/not... delante), `first_context`.

## Trampas conocidas
1. **`label` va de 0 a 4.** Usa `stars`. La ficha del dataset dice "1-5 estrellas" pero el Parquet guarda 0-4.
2. **`text_raw` está escapado como cadena JSON.** `\n` literal (350.784 reseñas), `\"` (125.990), `\u00e9` (16.473), `\r`, `\\`.
   - `replace()` en cadena NO basta: deja 16.979 reseñas con barras y no traduce `\u00e9`.
   - Lo correcto (ya hecho en `text`): `json_extract_string(('"' || text_raw || '"')::JSON, '$')`.
3. **Balanceo artificial.** Los autores tomaron 130.000 + 10.000 reseñas al azar POR NOTA. La proporción de notas
   no dice nada sobre Yelp. P(rasgo | nota) sí; P(nota | rasgo) no.
4. **Otros idiomas.** Alemán y francés detectados por palabras vacías. Español y portugués NO se detectan
   (3 de 30 reseñas "inglesas con pocas palabras inglesas" eran es/pt). Son pocas, pero existen.
5. **Notas escritas en el texto engañan.** "I'd give it 5 stars but...", "the pizza deserves 3 stars",
   "Yelp rated it 4 stars". Ver la revisión manual en `results/manual_checks/`.
6. **MAYÚSCULAS ≠ gritos.** `n_caps_words` cuenta también siglas (BBQ, AYCE, USA). Úsalo solo para comparar notas.
7. **Palabras "de 5★" no siempre crecen con la nota.** "delish" aparece más en 4★ (1,11 %) que en 5★ (0,85 %).
   Mira siempre el perfil por nota (`results/04_distinctive_words_by_star.csv`), no solo 1★ frente a 5★.

## Qué NO se puede preguntar a estos datos
- Fechas, tendencias, ciudades, negocios, categorías o usuarios: no hay esas columnas.
- La nota media de Yelp o cuántas reseñas negativas hay: el balanceo la fija.
- Causas: es texto observado, no un experimento.
- Generalizar al Yelp actual: son reseñas anteriores a 2015, de las ciudades del Dataset Challenge.
