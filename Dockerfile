# Build stage
# amd64 only — the image runs on regere-yotta (x86_64)
FROM rust:1-bookworm AS builder

WORKDIR /app

# Build dependencies against stub sources so this layer stays cached
# until Cargo.toml/Cargo.lock change
COPY Cargo.toml Cargo.lock ./
RUN mkdir src && echo 'fn main() {}' > src/main.rs && touch src/lib.rs \
    && cargo build --release --locked \
    && rm -rf src target/release/.fingerprint/workflow-engine-* \
       target/release/deps/workflow_engine-* target/release/deps/libworkflow_engine-*

COPY src ./src
COPY migrations ./migrations

# Build release binary
RUN cargo build --release --locked

# Runtime stage
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    libssl3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy binary and migrations from builder
COPY --from=builder /app/target/release/workflow-engine /app/workflow-engine
COPY --from=builder /app/migrations /app/migrations

EXPOSE 3000

ENV PORT=3000

CMD ["/app/workflow-engine"]
