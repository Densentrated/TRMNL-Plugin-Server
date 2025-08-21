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
EXPOSE 8080
CMD ["cargo", "watch", "-x", "run"]

# Final production build
FROM builder AS production
COPY . .
RUN cargo build --release
EXPOSE 8080
CMD ["/app/target/release/chans_trmnl_server"]

# Production runtime
FROM docker.io/alpine:3.18 AS runtime
RUN apk add --no-cache ca-certificates
RUN addgroup -g 1001 -S appuser && \
    adduser -S -u 1001 -G appuser appuser

COPY --from=production /app/target/release/chans_trmnl_server /usr/local/bin/chans_trmnl_server
RUN chown appuser:appuser /usr/local/bin/chans_trmnl_server

USER appuser
EXPOSE 8080
CMD ["chans_trmnl_server"]
