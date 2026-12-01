---
name: comparar-texto-entre-grupos
description: Método para comparar rasgos de texto libre (longitud, palabras, negaciones, signos, patrones con regex) entre grupos como notas de 1 a 5 estrellas, con DuckDB y de forma verificable. Úsala cuando haya que decir qué palabras o rasgos distinguen a unos grupos de otros, extraer algo del texto con expresiones regulares o comprobar a mano una muestra.
---

# Comparar texto entre grupos sin engañarse

## 1. Antes de contar: limpiar y tokenizar UNA vez
- Desescapa el texto antes de nada (en Yelp: `text`, no `text_raw`). Señal de alarma: tokens de una letra
  como "n", "t" o "s" entre los más frecuentes.
- Define la tokenización una sola vez, en una tabla (`review_features`, `review_terms`), y reutilízala.
  Si cada consulta tokeniza a su manera, las cifras no cuadran entre sí.
- Tokens: `regexp_extract_all(lower(replace(text, '’', '''')), '[\p{L}\p{N}]+(?:''[\p{L}]+)*')`.
  `\p{L}` respeta las tildes; el apóstrofo interno mantiene "don't" como una palabra.

## 2. Medir
- **Por documento:** % de reseñas del grupo que contienen el rasgo (`count(*) FILTER (WHERE x > 0) / count(*)`).
- **Por longitud:** apariciones por cada 100 palabras, como `sum(x) / sum(n_words)` del grupo (no la media de cocientes).
  Da las dos: un grupo con textos más largos tiene más de todo.
- **Longitud:** mediana y cuartiles (`quantile_cont`), y la media solo como referencia.

## 3. Palabras distintivas
- Frecuencia de documento por grupo (`review_terms` ya es DISTINCT por reseña).
- `log2_ratio = log2((df_a + 1)/(n_a + 1)) - log2((df_b + 1)/(n_b + 1))`. El +1 evita infinitos.
- **Soporte mínimo** (aquí 1.000 reseñas entre los dos grupos). Sin él ganan nombres propios y erratas.
- Desempata por orden alfabético (`ORDER BY log2_ratio DESC, term`) para que sea repetible.
- Comprueba el perfil en TODOS los grupos, no solo en los extremos: una palabra "de 5★" puede alcanzar su máximo en 4★.

## 4. Extraer con regex
1. Escribe la regex y aplícala a una muestra pequeña (`data/yelp_sample.duckdb`).
2. Mira 20 aciertos al azar y ajusta. Después, CONGELA la regex en `queries/prepare/`.
3. Exporta una muestra fija para revisar a mano (`scripts/04_export_manual_checks.py`) y anótala:
   - `is_own_rating`: yes / no / unclear.
   - `cause` cuando no coincide: `hypothetical` (would/was going to/prevented me from), `partial_aspect`
     (solo la comida, solo el servicio), `other_entity` (otro local, la media de Yelp), `previous_rating`,
     `indecision` (1 o 5), `own_rating_mismatch` (dice su nota y la etiqueta es otra).
4. **Desarrollo y validación separados.** Si la revisión te lleva a corregir la regex, conserva la versión
   anterior (como `has_counterfactual_v1`), congela la nueva y mide su precisión con una muestra NUEVA:
   otra semilla y sin repetir filas (`star_mentions_validation_v2.csv`). Medirla con la muestra con la que
   la corregiste da una precisión inflada.
5. Da la precisión medida a mano JUNTO al resultado, con n e intervalo de Wilson al 95 %
   (macros `wilson_low` y `wilson_high` en `queries/10_*.sql`). Con n = 60 el intervalo mide unos ±10 puntos:
   no presentes como mejora lo que cabe dentro de él.
6. Detalles de DuckDB:
   - Un grupo opcional que no casa devuelve NULL, no '': `coalesce(grupo, '')`.
   - La regex debe ser una constante (literal o macro). Si sale de una tabla, se recompila en cada fila y pasa de segundos a minutos.
   - Dentro de una cadena SQL, el apóstrofo se escribe `''`.

## 5. Comprobar antes de dar por bueno
- **Totales que cuadran:** el n de una tabla coincide con el de las otras (`scripts/05_verify.py`, bloque A).
- **Otro camino:** recalcula en Python puro sobre una muestra fija y compara fila a fila (bloque B).
- **Otro método de conteo:** cuenta una palabra con regex sobre el texto y compárala con `review_terms` (bloque C).
- **Estabilidad:** repite por partición (train frente a test). Si una conclusión cambia, no es una conclusión.

## 6. Cómo escribirlo
- «El 12,46 % de las reseñas de 1★ contiene "worst" (17.383 de 139.550), frente al 0,24 % de las de 5★ (337 de 139.301)».
- Nunca «"worst" hace que la nota baje» ni «una reseña con "worst" tiene un X % de ser de 1★» (dataset balanceado).
