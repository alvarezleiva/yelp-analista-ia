# Pregunta de investigación

**En las reseñas de Yelp, ¿qué rasgos del texto acompañan a cada nota (de 1 a 5 estrellas) y hasta qué punto el propio texto confirma la nota que puso el autor?**

Dataset: [`Yelp/yelp_review_full`](https://huggingface.co/datasets/Yelp/yelp_review_full), 700.000 reseñas (650.000 de train + 50.000 de test), con texto libre y nota.

## Subpreguntas

| # | Subpregunta | Cómo se responde | Consulta |
|---|---|---|---|
| 1 | ¿Cambia la **longitud** de la reseña (en palabras) según las estrellas? | Mediana y cuartiles de palabras por nota, con n | `queries/01_length_by_stars.sql` |
| 2 | ¿Cambian los **marcadores de tono** (negaciones, exclamaciones, preguntas, MAYÚSCULAS, palabras de contraste como *but*) según las estrellas? | % de reseñas con cada marcador y tasa por cada 100 palabras, por nota | `queries/02_tone_markers_by_stars.sql` |
| 3 | ¿Qué **palabras** distinguen más a las reseñas de 1 estrella de las de 5, y cómo evolucionan en las notas intermedias? | Frecuencia de documento (en cuántas reseñas aparece) y log-ratio suavizado entre 1★ y 5★, con soporte mínimo | `queries/03_distinctive_words.sql`, `queries/04_distinctive_words_by_star.sql` |
| 4 | Cuando el autor **escribe una nota en el texto** ("I give it 3 stars"), ¿coincide con la nota real? ¿Por qué falla cuando no coincide? | Extracción con regex validada a mano, concordancia exacta y a ±1, matriz de confusión | `queries/05_*.sql`, `queries/06_*.sql`, `queries/07_*.sql`, `queries/10_*.sql` |
| 5 | ¿Se mantienen los resultados al calcularlos **por separado en train y en test**? | Mismas métricas por partición y solapamiento de las palabras más distintivas | `queries/08_*.sql`, `queries/09_*.sql` |

## Qué NO pregunta (y por qué)

- **Cuántas reseñas de Yelp son de 1 o de 5 estrellas.** El dataset está balanceado a propósito (140.000 reseñas por nota): la proporción de notas no es la real.
- **Qué probabilidad tiene una reseña de ser negativa si contiene X.** Por el mismo motivo, solo se puede estimar «qué % de reseñas de N estrellas contiene X», no al revés.
- **Evolución en el tiempo, por ciudad o por negocio.** El dataset no trae fecha, ciudad, negocio ni usuario.
- **Causas.** Que las reseñas de 1 estrella sean más largas no significa que escribir más baje la nota.
