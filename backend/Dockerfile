# ── ETAPA 1: Compilación (Builder) ─────────────────────
FROM python:3.12-slim AS builder
WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ── ETAPA 2: Imagen Final Ejecutable ───────────────────
FROM python:3.12-slim AS final
WORKDIR /app

# INSTALAMOS EL CLIENTE DE POSTGRES (Para que funcione pg_isready)
RUN apt-get update && apt-get install -y --no-install-recommends postgresql-client && rm -rf /var/lib/apt/lists/*

COPY --from=builder /install /usr/local
COPY app.py .
COPY entrypoint.sh .
RUN chmod +x entrypoint.sh

RUN useradd --create-home appuser && chown -R appuser /app
USER appuser

EXPOSE 5000
ENTRYPOINT ["./entrypoint.sh"]
