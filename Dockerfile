# syntax=docker/dockerfile:1.7
#
# sampsharp-docker — slim base image: SampSharp native host + .NET runtime.
#
# Intentionally does NOT include open.mp / omp-server: SampSharp and open.mp
# have independent release cadences, gluing them into one layer is awkward.
# The consumer brings omp-server from a separate source (built from sources,
# release artefact, or its own image) — see example/.
#
# Contents:
#   /server/components/SampSharp.so   — native host for .NET gamemodes
#   .NET 10 runtime                   — for executing managed gamemodes
#   tini                              — clean SIGTERM handling
#
# Build args:
#   SAMPSHARP_REPO / SAMPSHARP_REF — git source of SampSharp
#   DOTNET_VERSION                 — major .NET runtime for the final stage

ARG DOTNET_VERSION=10.0
ARG SAMPSHARP_REPO=https://github.com/ikkentim/SampSharp.git
ARG SAMPSHARP_REF=master

# =============================================================================
# Stage 1: SampSharp.so (sampsharp-component)
# =============================================================================
FROM debian:bookworm-slim AS sampsharp-builder

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build git ca-certificates pkg-config \
    && rm -rf /var/lib/apt/lists/*

ARG SAMPSHARP_REPO
ARG SAMPSHARP_REF
WORKDIR /build
# Full clone (not --depth=1) — otherwise checkout of an arbitrary SHA fails.
RUN git clone --recursive "$SAMPSHARP_REPO" SampSharp \
    && git -C SampSharp checkout "$SAMPSHARP_REF" \
    && git -C SampSharp submodule update --init --recursive

RUN --mount=type=cache,target=/build/SampSharp-build \
    set -e; \
    rm -f /build/SampSharp-build/CMakeCache.txt; \
    rm -rf /build/SampSharp-build/CMakeFiles; \
    cmake -B /build/SampSharp-build -S SampSharp/src/sampsharp-component -G Ninja \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo; \
    cmake --build /build/SampSharp-build --config RelWithDebInfo; \
    mkdir -p /artifacts; \
    cp /build/SampSharp-build/artifacts/SampSharp.so /artifacts/

# =============================================================================
# Stage 2: runtime (.NET 10 + SampSharp.so)
# =============================================================================
FROM mcr.microsoft.com/dotnet/runtime:${DOTNET_VERSION} AS runtime
WORKDIR /server

RUN apt-get update && apt-get install -y --no-install-recommends \
        libssl3 libstdc++6 ca-certificates tini \
    && rm -rf /var/lib/apt/lists/*

COPY --from=sampsharp-builder /artifacts/SampSharp.so /server/components/SampSharp.so

# Directory skeleton - open.mp expects these to exist at startup.
RUN mkdir -p /server/components /server/plugins /server/scriptfiles \
             /server/gamemodes /server/filterscripts /server/include

# Note: omp-server is not included — the consumer ships its own with the
# gamemode image. tini wraps the entry point; the actual CMD is up to the
# consumer.
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["./omp-server"]
