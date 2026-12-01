# Proyecto: qué dice el texto de una reseña de Yelp sobre su nota

## Contexto
- Pregunta y subpreguntas: `question.md`. Informe: `report.md`.
- Datos: `data/yelp.duckdb` (se crea con los scripts, no está en Git). Tablas:
  - `reviews` (700.000 filas, clave `row_id`): `split`, `stars` (1-5), `label` (0-4, NO usar), `text_raw` (NO usar), `text`.
  - `review_features` (700.000): `n_words`, `n_negations`, `n_exclamations`, `n_questions`, `n_caps_words`, `n_contrast`, `lang_guess`.
  - `review_terms` (60.095.929): una fila por (reseña, palabra) DISTINTA. Solo inglés.
  - `star_mentions` (21.919): reseñas que escriben una nota en el texto ("I give it 3 stars").
- Muestra para probar: `data/yelp_sample.duckdb` (10.000 reseñas, mismas tablas).
- Ejecuta siempre con `uv run` desde la raíz del repositorio. No instales paquetes.

## Reglas de trabajo (cada una con su motivo)

1. **Usa `stars`, nunca `label`.**
   Motivo: en el origen la nota va de 0 a 4. Con `label` la "nota media" sale una estrella por debajo.

2. **Usa `text`, nunca `text_raw`.**
   Motivo: `text_raw` está escapado como JSON: 350.784 reseñas (50 %) tienen `\n` literal, 125.990 `\"` y
   16.473 `\u00e9`. Al tokenizar `text_raw`, "n" aparece en 15.512 de 35.000 reseñas (puesto 21) frente a 531 con `text`,
   y "café" se parte en "caf" (`results/11_error_raw_tokens.csv`).

3. **No interpretes la distribución de notas ni calcules P(nota | rasgo).**
   Motivo: el dataset está balanceado a propósito (140.000 reseñas por nota). Solo valen comparaciones
   entre notas: «el X % de las reseñas de 1★ contiene Y». Nunca «una reseña con Y tiene un Z % de ser de 1★».

4. **Cada cifra va con su n, y no se concluye nada con n < 30 ni con palabras en menos de 1.000 reseñas.**
   Motivo: con soporte bajo, el log-ratio de 1★ frente a 5★ lo ganan nombres propios y erratas.

5. **Cuenta reseñas, no apariciones.** Para palabras usa `review_terms` (ya es DISTINCT).
   Motivo: una reseña que repite "worst" diez veces no es diez reseñas negativas.

6. **El análisis de texto es solo en inglés (`lang_guess = 'en'`) y siempre dices cuántas se excluyen.**
   Motivo: 4.048 reseñas están en alemán o francés (Karlsruhe, Montreal) y las listas de negaciones son inglesas.
   La detección falla con español y portugués (3 de 30 casos revisados a mano): es una limitación, no la ocultes.

7. **Longitudes con mediana y cuartiles, no solo media; marcadores también por cada 100 palabras.**
   Motivo: hay reseñas de 1 palabra y de 1.000; las de 1★ son más largas y por eso tienen "más de todo".

8. **Ninguna regex sobre el texto se da por buena sin revisar a mano una muestra; y la precisión se mide
   con una muestra NUEVA, no con la que se usó para corregirla.**
   Motivo: "N stars" encuentra "a 5 star hotel" y "Yelp rated it 4 stars". La v1 de la marca contrafactual se
   corrigió con la muestra `*_v1.csv`, y la v2 se validó con `star_mentions_validation_v2.csv`: 48 de 60.
   Cita esa precisión, con su intervalo, junto al resultado.

9. **Un resultado vacío o con 0 filas es un error hasta que se demuestre lo contrario.**
   Motivo: un grupo opcional de una regex que no casa devuelve NULL, no ''. `NOT has_half` con NULL
   descartó todas las filas y la concordancia salió vacía. Usa `coalesce` en grupos opcionales.

10. **DuckDB en solo lectura; trae a Python solo resultados agregados.**
    Motivo: `text` ocupa cientos de MB; cargarlo en pandas agota la memoria. Solo `02_prepare.py` escribe la base.

11. **Toda cifra del informe sale de un CSV de `results/`. Las consultas van en `queries/NN_nombre.sql`.**
    Con `ORDER BY` completo, sin rutas absolutas y redondeando en el SQL. Comprueba con
    `uv run scripts/03_run_queries.py --check` (tiene que decir REPRODUCIBLE).

12. **No uses lenguaje causal.**
    Motivo: son datos observacionales. «Las reseñas de 1★ son más largas» no significa que escribir más baje la nota.

## Herramientas del proyecto
- `uv run scripts/03_run_queries.py [--db data/yelp_sample.duckdb --out results_sample]`: ejecuta `queries/`.
- `uv run scripts/05_verify.py`: totales cuadrados y recálculo independiente en Python.
- MCP `duckdb` (copia `.mcp.json.example` a `.mcp.json`): consulta la base en solo lectura.
- Skills: `yelp-reviews-data` (el dataset) y `comparar-texto-entre-grupos` (el método).

## Formato de respuesta
- Primero la respuesta en 2 o 3 líneas, después la tabla con n, después «Qué no sé / qué conviene verificar».
- Si te equivocas y lo detectas, apúntalo para la sección de errores de `report.md`.
