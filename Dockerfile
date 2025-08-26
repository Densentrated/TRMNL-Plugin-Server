# Build dependencies stage
FROM docker.io/rust:1.88.0-alpine AS chef
RUN apk add --no-cache musl-dev pkgconfig openssl-dev
RUN cargo install cargo-chef
WORKDIR /app

# Prepare recipe
FROM chef AS planner
COPY . .
RUN cargo chef prepare --recipe-path recipe.json

# Build dependencies
FROM chef AS builder
COPY --from=planner /app/recipe.json recipe.json
RUN cargo chef cook --release --recipe-path recipe.json

# Development stage
FROM builder AS development
COPY . .
RUN cargo install cargo-watch

# Create data directory and copy CSV file
RUN mkdir -p /app/data
COPY src/storage/viet_lang_learn.csv /app/data/viet_lang_learn.csv

EXPOSE 8080
ENV DATA_DIR=/app/data
CMD ["cargo", "watch", "-x", "run"]

# Final production build
FROM builder AS production
COPY . .
RUN cargo build --release

# Create data directory and copy CSV file for production build
RUN mkdir -p /app/data
COPY src/storage/viet_lang_learn.csv /app/data/viet_lang_learn.csv

EXPOSE 8080
ENV DATA_DIR=/app/data
CMD ["/app/target/release/chans_trmnl_server"]

# Production runtime
FROM docker.io/alpine:3.18 AS runtime
RUN apk add --no-cache ca-certificates
RUN addgroup -g 1001 -S appuser && \
    adduser -S -u 1001 -G appuser appuser

# Create data directory with proper permissions
RUN mkdir -p /app/data && \
    chown -R appuser:appuser /app

# Copy the binary and data
COPY --from=production /app/target/release/chans_trmnl_server /usr/local/bin/chans_trmnl_server
COPY --from=production /app/data/viet_lang_learn.csv /app/data/viet_lang_learn.csv

# Ensure proper ownership
RUN chown appuser:appuser /usr/local/bin/chans_trmnl_server && \
    chown -R appuser:appuser /app/data

USER appuser
EXPOSE 8080
ENV DATA_DIR=/app/data
CMD ["chans_trmnl_server"]
