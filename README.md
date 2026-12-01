# Analista de Big Data con IA: reseñas de Yelp

Análisis reproducible de **700.000 reseñas de Yelp** (`Yelp/yelp_review_full`) con DuckDB y Claude Code:
¿qué rasgos del texto acompañan a cada nota de 1 a 5 estrellas, y confirma el texto la nota que puso el autor?

- Pregunta y subpreguntas: [question.md](question.md)
- Informe con resultados, comprobaciones, limitaciones y errores de la IA: [report.md](report.md)
- Reglas para Claude: [CLAUDE.md](CLAUDE.md) · Skills: [.claude/skills/](.claude/skills/)

## Requisitos

- [Git](https://git-scm.com/downloads) y [uv](https://docs.astral.sh/uv/getting-started/installation/). uv instala Python 3.12 si no lo tienes.
- Unos **3 GB libres** (300 MB de datos descargados y 1,9 GB de base DuckDB) y 8 GB de RAM.
- Opcional, para trabajar con la IA: [Claude Code](https://code.claude.com/docs/en/setup).

## Repetir el análisis paso a paso

Desde una terminal (PowerShell, bash o zsh):

```bash
git clone https://github.com/alvarezleiva/yelp-analista-ia.git
cd yelp-analista-ia
uv sync
```

1. **Descargar los datos** (unos 300 MB, revisión fija del dataset; comprueba 650.000 + 50.000 filas):
   ```bash
   uv run scripts/01_download.py
   ```
2. **Construir la base DuckDB** `data/yelp.duckdb` (unos 45 s). Es el único paso que escribe en la base:
   ```bash
   uv run scripts/02_prepare.py
   ```
3. **Ejecutar todas las consultas y comprobar que salen los mismos resultados** que en `results/`:
   ```bash
   uv run scripts/03_run_queries.py --check
   ```
   Tiene que terminar en **REPRODUCIBLE**. Sin `--check` sobrescribe `results/*.csv` y sus huellas.
4. **Verificar los resultados por caminos independientes** (totales cruzados y recálculo en Python):
   ```bash
   uv run scripts/05_verify.py
   ```
   Tiene que terminar en **26/26 comprobaciones correctas** y escribe `results/verification.csv`.

`scripts/04_export_manual_checks.py` exportó las muestras de `results/manual_checks/`,
que después se anotaron **a mano**. Las `*_v1` sirvieron para corregir la regex y `star_mentions_validation_v2.csv`
para medir su precisión final con reseñas que no se habían visto. Las anotaciones están en el repositorio. Si vuelves a ejecutarlo, no las
sobrescribe salvo con `--force`.

### Trabajar con una muestra pequeña

Para probar cambios sin procesar las 700.000 reseñas (y sin gastar cuota de Claude):

```bash
uv run scripts/02_prepare.py --sample 10000
uv run scripts/03_run_queries.py --db data/yelp_sample.duckdb --out results_sample
```

## Usar Claude Code con el proyecto

1. Copia la configuración MCP (usa una ruta relativa: no hay que editarla):
   ```bash
   cp .mcp.json.example .mcp.json
   ```
   En PowerShell: `Copy-Item .mcp.json.example .mcp.json`
2. Abre Claude Code **en la raíz del repositorio** para que cargue `CLAUDE.md`, las skills y el MCP:
   ```bash
   claude
   ```
3. Comprueba con `/mcp` que el servidor `duckdb` está conectado. Abre `data/yelp.duckdb` en **solo lectura**:
   `mcp-server-motherduck` lo hace por defecto si no se le pasa `--read-write`. Se comprobó que rechaza un `DELETE`.

## Estructura

| Ruta | Contenido |
|---|---|
| `pyproject.toml`, `uv.lock` | Dependencias con versiones exactas (`duckdb==1.5.6`, la misma que usa el servidor MCP) |
| `question.md` | Pregunta de investigación y 5 subpreguntas |
| `CLAUDE.md` | 12 reglas de trabajo, cada una con su motivo en los datos o en el método |
| `.claude/skills/yelp-reviews-data/` | Skill del dataset: tablas, cifras de referencia, trampas y limitaciones |
| `.claude/skills/comparar-texto-entre-grupos/` | Skill de método: comparar texto entre grupos, regex validadas a mano y comprobaciones |
| `.claude/skills/informe-reproducible/` | Skill de método: cómo escribir `report.md` con cada cifra rastreable |
| `.mcp.json.example` | Servidor MCP de DuckDB en solo lectura, con ruta relativa |
| `scripts/01_download.py` … `05_verify.py` | Descarga, preparación, consultas, muestras para revisar a mano y verificación |
| `queries/prepare/` | SQL que construye las tablas (`reviews`, `review_features`, `review_terms`, `star_mentions`) |
| `queries/` | Una consulta por resultado, numerada, con `ORDER BY` completo |
| `results/` | Un CSV por consulta, `fingerprints.json`, `verification.csv` y `manual_checks/` anotados a mano |
| `report.md` | Informe final |

No se suben los datos (`data/` está en `.gitignore`), ni claves, ni rutas del ordenador personal.

## Problemas frecuentes

| Problema | Solución |
|---|---|
| `uv` no se reconoce | Cierra la terminal y abre una nueva después de instalarlo. |
| La descarga se corta | Vuelve a ejecutar `uv run scripts/01_download.py`: lo descargado no se repite. Con `uv run hf auth login` tendrás límites de descarga más altos. |
| `--check` dice NO REPRODUCIBLE | Comprueba que `uv sync` instaló `duckdb==1.5.6` y que la descarga dio 650.000 + 50.000 filas. |
| El MCP no conecta | Abre Claude Code en la raíz del repositorio (la ruta `data/yelp.duckdb` es relativa) y ejecuta antes el paso 2. |
| Errores de tildes en la consola de Windows | Los scripts ya fuerzan UTF-8. Si persiste, usa Windows Terminal. |
