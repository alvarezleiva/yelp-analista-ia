# Informe: qué dice el texto de una reseña de Yelp sobre su nota

## 1. Pregunta y respuesta corta

**¿Qué rasgos del texto acompañan a cada nota (1 a 5 estrellas) y hasta qué punto el propio texto confirma la nota que puso el autor?** (detalle en [question.md](question.md))

- Las reseñas de **1 y 2 estrellas son más largas** que las de 5: mediana de 110 y 117 palabras frente a 75.
- Las negativas **niegan más**: el 89,36 % de las de 1★ tiene una negación, frente al 58,50 % de las de 5★. Las **exclamaciones** siguen una U, con un 43,02 % en 1★, un mínimo del 31,45 % en 2★ y un 62,11 % en 5★. Las palabras de **contraste** (*but*, *however*) siguen una U invertida, con un máximo del 77,68 % en 3★.
- El vocabulario negativo es **más exclusivo** que el positivo. "worst" aparece en el 12,46 % de las reseñas de 1★ y en el 0,24 % de las de 5★. Varias palabras "de 5★" (*delicious*, *yum*, *delish*, *refreshing*) alcanzan su máximo en **4★**, no en 5★.
- Cuando el autor escribe su nota en el texto ("I give it 3 stars"), la regex coincide con la nota real en el **78,19 %** de los casos más limpios (n = 10.747) y en el **91,73 %** a ±1 estrella. La revisión manual muestra que casi todos los desacuerdos son de la regex, no de la etiqueta: hipótesis, notas de un solo aspecto o notas de otro local. Solo 2 de 40 desacuerdos revisados eran una contradicción real.
- Todo se mantiene al calcularlo por separado en train y en test: las diferencias son menores de 1 punto porcentual.

## 2. Datos

| | |
|---|---|
| Origen | Hugging Face [`Yelp/yelp_review_full`](https://huggingface.co/datasets/Yelp/yelp_review_full), revisión fija `c1f9ee93` (`scripts/common.py`) |
| Licencia | Términos de Yelp (uso no comercial) |
| Filas | 700.000 = 650.000 de train + 50.000 de test, 140.000 por nota (`results/00_profile_counts.csv`) |
| Filtro | Análisis de texto solo en inglés (`lang_guess = 'en'`): **695.952** reseñas. Quedan fuera 1.303 en alemán y 2.745 en francés |
| Columnas | `label` (0-4, convertida a `stars` = 1-5) y `text` (texto libre). Ninguna otra: ni fecha, ni negocio, ni usuario |

Calidad (`results/00_profile_quality.csv`, n = 700.000): no hay textos nulos ni vacíos; 0 textos idénticos en bruto y 699.860 distintos tras normalizar espacios y mayúsculas; 1.844 reseñas tienen 3 palabras o menos. **El texto viene escapado como JSON**: 350.784 reseñas tienen `\n` literal, 125.990 tienen `\"` y 16.473 tienen escapes `é`. Se desescapa con `json_extract_string` en `queries/prepare/01_reviews.sql`.

## 3. Método

1. `scripts/01_download.py` descarga los dos Parquet y comprueba sus filas.
2. `scripts/02_prepare.py` ejecuta `queries/prepare/*.sql` y crea 4 tablas con UNA definición común de palabra, negación, idioma y mención de nota.
3. `scripts/03_run_queries.py` ejecuta `queries/*.sql` en solo lectura y guarda cada resultado en `results/` con una huella SHA-256.
4. `scripts/04_export_manual_checks.py` exporta muestras fijas que una persona anota a mano.
5. `scripts/05_verify.py` cuadra totales y recalcula en Python puro, sin SQL.

| Subpregunta | Consulta | Resultado |
|---|---|---|
| 1. Longitud | `queries/01_length_by_stars.sql` | `results/01_length_by_stars.csv` |
| 2. Marcadores de tono | `queries/02_tone_markers_by_stars.sql` | `results/02_tone_markers_by_stars.csv` |
| 3. Palabras distintivas | `queries/03_*.sql`, `queries/04_*.sql` | `results/03_*.csv`, `results/04_*.csv` |
| 4. Nota escrita en el texto | `queries/05_*.sql` a `queries/07_*.sql`, `queries/10_*.sql` | `results/05_*.csv` a `results/07_*.csv`, `results/10_*.csv` |
| 5. Estabilidad train/test | `queries/08_*.sql`, `queries/09_*.sql` | `results/08_*.csv`, `results/09_*.csv` |
| Errores detectados | `queries/11_*.sql`, `queries/12_*.sql` | `results/11_*.csv`, `results/12_*.csv` |

## 4. Resultados

### Subpregunta 1: longitud según la nota
Fuente: `results/01_length_by_stars.csv` (solo inglés).

| Nota | n | Q1 | **Mediana de palabras** | Q3 | Media | % con 300+ palabras |
|---|---|---|---|---|---|---|
| 1★ | 139.550 | 57 | **110** | 199 | 153,2 | 12,31 % |
| 2★ | 139.276 | 65 | **117** | 202 | 154,2 | 11,48 % |
| 3★ | 138.949 | 59 | **109** | 185 | 140,9 | 9,08 % |
| 4★ | 138.876 | 50 | **95** | 166 | 125,4 | 6,98 % |
| 5★ | 139.301 | 40 | **75** | 136 | 106,2 | 5,16 % |

Lectura: las reseñas de 1 a 3★ tienen una mediana de 109 a 117 palabras y las de 5★, de 75. La más larga es la de 2★, no la de 1★. La media queda siempre por encima de la mediana: unas pocas reseñas muy largas tiran de ella.

### Subpregunta 2: marcadores de tono
Fuente: `results/02_tone_markers_by_stars.csv` (mismas n que la tabla anterior).

| Nota | % con negación | Negaciones / 100 palabras | % con «!» | «!» / 100 palabras | % con «?» | % con contraste (*but*…) | Contraste / 100 palabras | % con palabra en MAYÚSCULAS |
|---|---|---|---|---|---|---|---|---|
| 1★ | 89,36 | 2,470 | 43,02 | 1,036 | 24,47 | 54,88 | 0,732 | 37,39 |
| 2★ | 89,07 | 2,287 | 31,45 | 0,515 | 23,57 | 73,85 | 1,136 | 29,63 |
| 3★ | 81,98 | 1,938 | 33,10 | 0,554 | 17,74 | **77,68** | **1,340** | 25,39 |
| 4★ | 67,52 | 1,455 | 49,88 | 1,051 | 12,87 | 62,76 | 1,062 | 25,33 |
| 5★ | 58,50 | 1,307 | **62,11** | **1,833** | 9,62 | 42,64 | 0,734 | 27,45 |

Lectura:
- **Negaciones y preguntas** bajan con la nota. Las negaciones por cada 100 palabras también bajan (de 2,470 a 1,307), así que no es solo que las negativas sean más largas.
- **Exclamaciones**: forman una U. Las reseñas de 5★ son las más exclamativas, pero las de 1★ (1,036 por 100 palabras) superan a las de 2★ y 3★.
- **Contraste** (*but*, *however*, *although*, *though*): máximo en 3★ (1,340 por 100 palabras), casi el doble que en 1★ o 5★. Encaja con reseñas intermedias que pesan pros y contras.
- **MAYÚSCULAS**: el máximo está en 1★ (37,39 %), pero la medida incluye siglas (BBQ, AYCE), así que se toma con cautela.

### Subpregunta 3: palabras que distinguen 1★ de 5★
Fuente: `results/03_distinctive_words.csv` (25 por lado; n₁ = 139.550, n₅ = 139.301; soporte ≥ 1.000 reseñas) y `results/04_distinctive_words_by_star.csv`.

| Típica de 1★ | % en 1★ | % en 5★ | | Típica de 5★ | % en 1★ | % en 5★ |
|---|---|---|---|---|---|---|
| unacceptable | 0,98 | 0,01 | | perfection | 0,07 | 1,53 |
| unprofessional | 2,03 | 0,01 | | gem | 0,09 | 1,62 |
| rudely | 0,87 | 0,01 | | delish | 0,05 | 0,85 |
| apology | 1,40 | 0,02 | | refreshing | 0,06 | 0,94 |
| **worst** | **12,46** (17.383) | **0,24** (337) | | superb | 0,06 | 0,94 |
| inedible | 0,83 | 0,02 | | yum | 0,13 | 1,63 |
| disgusting | 3,22 | 0,07 | | phenomenal | 0,09 | 1,11 |
| refund | 2,25 | 0,05 | | **delicious** | **1,26** (1.756) | **13,94** (19.425) |
| flavorless | 1,00 | 0,02 | | favorites | 0,13 | 1,37 |
| poisoning | 0,87 | 0,02 | | fantastic | 0,56 | 5,81 |

Lectura:
- Las palabras de 1★ hablan sobre todo del **trato** (*unprofessional*, *rudely*, *ignored*, *refused*, *lied*, *acknowledge*), del **dinero** (*refund*, *scam*) y de la **comida o la higiene** (*inedible*, *flavorless*, *poisoning*, *filthy*). Las de 5★ son **elogios generales** (*gem*, *perfection*, *phenomenal*) y de **sabor** (*delicious*, *yum*).
- El vocabulario negativo es **más exclusivo**: el mayor log2-ratio de 1★ es 7,413 (*unacceptable*) y el de 5★, −4,365 (*perfection*). Hay palabras que casi solo aparecen en 1★; las positivas también salen en las notas intermedias.
- **Perfil en las cinco notas** (`peak_stars`): 9 de las 10 primeras de 1★ alcanzan su máximo en 1★; *flavorless* lo alcanza en 2★ (1,35 % frente a 1,00 %). De las 10 primeras de 5★, solo 6 tienen su máximo en 5★. *delish*, *refreshing*, *yum* y *delicious* lo tienen en **4★**: *delicious* está en el 14,20 % de las de 4★ y en el 13,94 % de las de 5★. Comparar solo los extremos habría ocultado esto.
- Aparecen dos grafías, *knowledgeable* y *knowledgable*: el conteo no corrige erratas.

### Subpregunta 4: ¿confirma el texto la nota?
Fuentes: `results/05_star_mentions_by_stars.csv`, `results/06_star_mentions_agreement.csv`, `results/07_star_mentions_confusion.csv` y `results/10_manual_check_summary.csv`.

**Cuántas reseñas escriben una nota** ("verbo + N stars"): 21.919 reseñas en inglés. Es el 3,56 % de las de 1★ y solo el 1,04 % de las de 5★. Se descartan 1.055 con medias estrellas y 499 que mencionan notas distintas. Quedan **20.365** comparables.

| Subconjunto | n | Coincide exacto | Coincide a ±1 | Mencionada > real | Mencionada < real |
|---|---|---|---|---|---|
| Todas las comparables | 20.365 | 68,73 % (13.996) | 90,70 % (18.472) | 4.769 | 1.600 |
| Con *would / if / not / reason…* delante | 9.618 | 58,15 % (5.593) | 89,56 % | 3.121 | 904 |
| **Sin esa marca (más limpio)** | **10.747** | **78,19 % (8.403)** | **91,73 % (9.858)** | 1.648 | 696 |

Matriz del subconjunto limpio (% de cada nota real que menciona la misma nota): 1★ 84,18 % (n = 1.972), 2★ 77,13 % (n = 3.187), 3★ 74,92 % (n = 2.835), 4★ 70,35 % (n = 1.703), 5★ 91,71 % (n = 1.050). La confusión más frecuente: el 21,84 % de las reseñas de 4★ con mención (372 de 1.703) habla de 5 estrellas.

**Revisión a mano** (`results/manual_checks/`, resumen en `results/10_manual_check_summary.csv`):
- **Precisión de la extracción.** En 60 menciones al azar del subconjunto limpio, 46 (76,7 %) son la nota del propio autor, 13 (21,7 %) no lo son y 1 es dudosa.
- **Por qué no coincide.** En 40 desacuerdos al azar: 16 son hipótesis («*was going to give 3 stars*», «*the only reason I didn't give 5*»), 13 son notas de un solo aspecto («*the pizza deserves 3 stars*»), 4 hablan de otro local o de la media de Yelp, 3 de una nota anterior y 2 son dudas («*1 star or 5*»). **Solo 2 de 40 (5 %)** son el autor diciendo su nota con una etiqueta distinta.

Lectura: cuando de verdad es la nota del autor, el texto y la etiqueta casi siempre coinciden. El 21,81 % de desacuerdo del subconjunto limpio (100 − 78,19) se debe sobre todo a los límites de la regex, no a etiquetas erróneas. Cuando el texto da otra nota, suele ser **más alta** que la real (1.648 frente a 696): son hipótesis del tipo «le daría 5, pero…».

### Subpregunta 5: estabilidad entre train y test
Fuentes: `results/08_split_stability_metrics.csv` (train n ≈ 129.000 por nota; test n ≈ 9.950 por nota) y `results/09_split_stability_words.csv`.

- La mediana de palabras coincide en las 5 notas o se desvía como mucho 2 palabras (1★: 109 en train y 111 en test).
- Diferencias máximas entre particiones: 0,37 puntos en % con negación, 0,69 en % con exclamación y 0,76 en % con contraste. Todas las tendencias (bajada, U, U invertida) se repiten.
- De las 25 palabras más distintivas, **19 de 25** (1★) y **20 de 25** (5★) coinciden entre train y test. Las que cambian son del mismo tipo: *scam* y *stale* en train frente a *lied* y *nasty* en test, o *excellent* frente a *impeccable*.

## 5. Cómo se comprobó cada resultado

| Comprobación | Qué demuestra | Resultado |
|---|---|---|
| A. Totales cruzados (`scripts/05_verify.py`) | Que las n de unas tablas cuadran con las de otras: 700.000 = suma por nota, inglés + alemán + francés = total, embudo de menciones = matriz, diagonal de la matriz = exactas | 11/11 PASS |
| B. Recálculo en Python puro, muestra fija de 5.000 | Que el desescapado (`json.loads`), las palabras, las negaciones, el contraste, las exclamaciones, las mayúsculas y la detección de menciones son iguales fila a fila | 7/7 PASS (5.000 de 5.000 en todas; 4.969 de 4.969 en menciones) |
| C. Otro método de conteo | Que contar *worst*, *rude*, *delicious* y *amazing* con una regex sobre el texto da lo mismo que `review_terms` | 8/8 PASS (diferencias de 0 a 3 reseñas, por apóstrofos pegados a la palabra) |
| Longitud máxima del texto limpio | Que el desescapado es correcto: 5.000 caracteres es el límite de Yelp | 5.000 (`results/00_profile_quality.csv`) |
| Revisión manual | Precisión de la regex de notas y de la detección de idioma | Ver subpregunta 4 y limitaciones |
| Huellas SHA-256 | Que otra persona obtiene exactamente los mismos CSV | `scripts/03_run_queries.py --check` → REPRODUCIBLE |

Detalle de cada comprobación en `results/verification.csv` (26/26 PASS).

## 6. Limitaciones

- **Balanceo artificial.** Los autores eligieron 140.000 reseñas por nota. No se puede decir cuántas reseñas de Yelp son negativas ni qué probabilidad tiene una reseña con *worst* de ser de 1★. Solo valen comparaciones del tipo «el X % de las de N★».
- **Sin contexto.** No hay fecha, ciudad, negocio ni usuario. Son reseñas anteriores a 2015 de las ciudades del Yelp Dataset Challenge; no representan el Yelp actual.
- **Idioma.** La detección por palabras vacías acertó en 30 de 30 casos marcados como alemán o francés. Pero en 30 reseñas «inglesas» con pocas palabras inglesas, 3 eran español o portugués, que no se detectan. Son pocas frente a 695.952, pero el filtro no es perfecto.
- **Extracción de notas.** La precisión medida a mano es del 76,7 %, con n = 60, así que es una estimación con mucha incertidumbre. La lista de marcas contrafactuales no recoge *was going to*, *prevented me from* ni *didnt* sin apóstrofo (casos vistos en la revisión). No se ha ajustado la regex con esa misma muestra para no «aprenderse» la validación; queda como mejora con una muestra nueva.
- **Revisión manual hecha por una sola persona,** sin un segundo anotador. Las categorías *hypothetical* y *partial_aspect* a veces se solapan.
- **MAYÚSCULAS** incluye siglas. **Negaciones y contraste** son listas cerradas en inglés.
- **Sin pruebas estadísticas formales.** Con unas 139.000 reseñas por nota, casi cualquier diferencia sería «significativa». Se ha preferido comprobar la estabilidad entre particiones.
- **Correlación, no causa.** Nada de esto dice que escribir más, negar más o usar ciertas palabras cambie la nota.

## 7. Errores de la IA detectados y corregidos

Este análisis se hizo con Claude Code. Estos son los errores que cometió, cómo se detectaron y qué se cambió para que no se repitan.

1. **Tokenizar el texto en bruto.** En la exploración, Claude tokenizó `text` tal como venía (ahora `text_raw`). La palabra "n" salió entre las más frecuentes y "café" se partía en "caf" + "u00e9". *Detección:* tokens de una letra entre los primeros puestos. *Cifras* (`results/11_error_raw_tokens.csv`, muestra de 35.000): con el texto en bruto, "n" aparece en 15.512 reseñas (puesto 21); con el texto limpio, en 531 (puesto 853, usos reales como *rock n roll*). *Cambio:* columna `text` desescapada en la preparación, regla 2 de `CLAUDE.md` y señal de alarma en la skill `comparar-texto-entre-grupos`.
2. **Desescapar con `replace()` encadenados.** El primer arreglo solo trataba `\n`, `\"` y `\\`. *Detección:* aún quedaban barras invertidas, y la longitud máxima superaba el límite de 5.000 caracteres de Yelp. *Cifras* (`results/12_error_naive_unescape.csv`): con `replace()` quedan 16.979 reseñas con barras, 16.473 con escapes `\uXXXX` y 23 de más de 5.000 caracteres (máximo 5.545). Con JSON quedan 349 barras legítimas (la persona escribió «\»), 0 escapes y un máximo de exactamente 5.000. *Cambio:* `json_extract_string`, comprobación A11 en `scripts/05_verify.py` y trampa 2 en la skill del dataset.
3. **Resultado vacío dado por posible.** La primera consulta de concordancia devolvió 0 filas. La marca de media estrella salía de un grupo opcional de la regex, que vale NULL (no '') cuando no casa, y `NOT NULL` descartaba todas las filas. *Detección:* había 21.919 reseñas con mención, así que 0 comparables era imposible. *Cambio:* `coalesce` en `queries/prepare/04_star_mentions.sql`, regla 9 de `CLAUDE.md` («un resultado vacío es un error hasta que se demuestre lo contrario») y nota en la skill de método.
4. **Regex recompilada en cada fila.** La primera versión de la tabla `star_mentions` tardó unos 7,5 minutos sobre 700.000 filas, porque la regex salía de una tabla auxiliar. *Cambio:* macro constante, que tarda menos de 1 segundo en la muestra. Está documentado en la skill de método. No cambiaba resultados, pero hacía impracticable repetir el análisis.
5. **Muestra de desarrollo casi tan grande como la base completa.** Crear la muestra borrando filas de la base completa dejaba un fichero de 1,75 GB para 10.000 reseñas, porque DuckDB no libera espacio al borrar. *Cambio:* la muestra se construye en memoria y se copia (31 MB), en `scripts/02_prepare.py`.
6. **Regex de notas demasiado ingenua.** La primera búsqueda era solo "N stars" y encontraba "a 5 star hotel" y la media de Yelp. *Detección:* lectura de 25 casos al azar. *Cambio:* exigir un verbo de puntuar delante, marcar medias estrellas y contrafactuales, medir la precisión a mano (regla 8) y dar siempre esa precisión junto al resultado.

## 8. Cómo reproducirlo

Ver [README.md](README.md). En resumen:

```bash
uv sync
uv run scripts/01_download.py
uv run scripts/02_prepare.py
uv run scripts/03_run_queries.py --check   # debe terminar en REPRODUCIBLE
uv run scripts/05_verify.py                # debe terminar en 26/26 comprobaciones correctas
```
