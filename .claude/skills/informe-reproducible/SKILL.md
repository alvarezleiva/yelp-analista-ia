---
name: informe-reproducible
description: Cómo escribir o actualizar report.md para que cada cifra se pueda rastrear hasta un CSV de results/ y otra persona pueda repetir el análisis. Úsala cuando se pida el informe, un resumen de resultados, la entrega o documentar un error de la IA.
---

# Informe reproducible (`report.md`)

## Antes de escribir una sola cifra
1. `uv run scripts/03_run_queries.py` → regenera `results/*.csv` y `results/fingerprints.json`.
2. `uv run scripts/05_verify.py` → tiene que acabar con todas las comprobaciones en PASS.
3. `uv run scripts/03_run_queries.py --check` → tiene que decir REPRODUCIBLE.

## Reglas
- Cada cifra lleva n y el CSV del que sale, por ejemplo: «58,50 % (n = 139.301; `results/02_tone_markers_by_stars.csv`)».
- Copia los números del CSV; no los redondees de cabeza ni los recalcules en el texto.
- Si una cifra no está en ningún CSV, o se añade una consulta en `queries/` o no va en el informe.
- Los resultados de la revisión manual se citan con su n, su intervalo de Wilson y su CSV en `results/manual_checks/`.
  Di quién anotó y si la muestra es de desarrollo (`*_v1`) o de validación (`*_validation_v2`).

## Secciones (en este orden)
1. Pregunta y respuesta corta.
2. Datos: origen, revisión, filas, filtros (idioma) y cuántas filas se quedan fuera.
3. Método: qué consulta responde a cada subpregunta.
4. Resultados por subpregunta: tabla con n y una frase de lectura sin lenguaje causal.
5. Cómo se comprobó cada resultado (verificación A/B/C, revisión manual, estabilidad train/test).
6. Limitaciones: qué no se puede concluir y por qué.
7. Errores de la IA: qué hizo mal, cómo se detectó y qué regla, skill o código lo evita ahora.
8. Cómo reproducirlo: los comandos exactos del README.
