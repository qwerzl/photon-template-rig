# Railway builds the agent from this file. It listens on the PORT Railway sets.
FROM rust:1.99-slim-bookworm@sha256:f2c004e3d2d8b547e8cf7ffbc29205385f4e71d23e53e4e383065db5e9f822cd AS build
WORKDIR /app
COPY Cargo.toml Cargo.lock ./
COPY src src
RUN cargo build --release --locked

FROM gcr.io/distroless/cc-debian12@sha256:e5d81ddde149641e2a9ba55be4545bc125c67de07508b03ba4c22e6eb0ded5aa
COPY --from=build /app/target/release/rig-photon /rig-photon
# Saved conversations; photon.jsonc mounts a volume here.
ENV DATA_DIR=/data
CMD ["/rig-photon"]
