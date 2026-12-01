FROM rust:1-bookworm AS builder
WORKDIR /app
RUN apt-get update && apt-get install -y pkg-config libssl-dev && rm -rf /var/lib/apt/lists/*
COPY Cargo.toml Cargo.lock* ./
RUN mkdir -p src && echo "fn main() {}" > src/main.rs && cargo build --release || true
COPY . .
RUN touch src/main.rs src/lib.rs && cargo build --release

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y ca-certificates libssl3 && rm -rf /var/lib/apt/lists/* \
    && useradd -r -u 10001 -m yukdiet
WORKDIR /app
COPY --from=builder /app/target/release/yukdiet-backend /usr/local/bin/yukdiet-backend
COPY migrations ./migrations
RUN chown -R yukdiet:yukdiet /app
USER yukdiet
EXPOSE 8080
CMD ["yukdiet-backend"]
