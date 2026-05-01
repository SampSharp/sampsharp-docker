# syntax=docker/dockerfile:1.7
#
# Example consumer of sampsharp-docker.
#
# Stage 1: builds open.mp x64 from upstream sources to provide omp-server +
#          core components (Actors.so, Vehicles.so, etc.). In a real deployment
#          you'd typically replace this with `COPY --from=<your-omp-image>`.
# Stage 2: placeholder for your .NET gamemode build (csproj + publish dir).
# Stage 3: assembly - pulls SampSharp.so from the base image, omp-server from
#          stage 1, your gamemode from stage 2, plus the config.json next to
#          this Dockerfile.

# =============================================================================
# Stage 1: open.mp build (replace with your own image / release artefact in prod)
# =============================================================================
FROM debian:bookworm-slim AS openmp-builder
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build git ca-certificates pkg-config \
        clang lld libssl-dev python3 python3-pip \
    && pip install --break-system-packages 'conan<2' \
    && rm -rf /var/lib/apt/lists/*

ARG OPENMP_REPO=https://github.com/openmultiplayer/open.mp.git
ARG OPENMP_REF=master
WORKDIR /build
RUN git clone --recursive "$OPENMP_REPO" open.mp \
    && git -C open.mp checkout "$OPENMP_REF" \
    && git -C open.mp submodule update --init --recursive

RUN --mount=type=cache,target=/root/.conan \
    --mount=type=cache,target=/build/openmp-build \
    set -e; \
    rm -f /build/openmp-build/CMakeCache.txt; \
    rm -rf /build/openmp-build/CMakeFiles; \
    cmake -B /build/openmp-build -S open.mp -G Ninja \
        -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DTARGET_BUILD_ARCH=x86_64 -DSHARED_OPENSSL=TRUE; \
    cmake --build /build/openmp-build --config RelWithDebInfo; \
    mkdir -p /artifacts/components; \
    find /build/openmp-build -maxdepth 6 -name omp-server -executable -type f -exec cp {} /artifacts/ \; ; \
    find /build/openmp-build -maxdepth 6 -name '*.so' -path '*components*' -exec cp {} /artifacts/components/ \; ; \
    test -x /artifacts/omp-server

# =============================================================================
# Stage 2: your gamemode (placeholder — replace with the real build)
# =============================================================================
# Real example would look something like:
#
#   FROM mcr.microsoft.com/dotnet/sdk:10.0 AS gamemode-builder
#   WORKDIR /src
#   COPY MyMode.csproj ./
#   RUN dotnet restore
#   COPY . .
#   RUN dotnet publish MyMode.csproj -c Release -o /publish
#
# For this example we just stage an empty directory.
FROM busybox:stable AS gamemode-builder
RUN mkdir -p /publish

# =============================================================================
# Stage 3: final image
# =============================================================================
FROM ghcr.io/<owner>/sampsharp-docker:latest
# (Replace <owner> with the actual repository owner once the image is published.)

COPY --from=openmp-builder    /artifacts/omp-server  /server/omp-server
COPY --from=openmp-builder    /artifacts/components/ /server/components/

COPY --from=gamemode-builder  /publish               /server/gamemode/MyMode/

COPY ./config.json            /server/config.json

# WORKDIR, ENTRYPOINT, CMD, EXPOSE are inherited from the base image.
