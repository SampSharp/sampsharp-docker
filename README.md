sampsharp-docker
================

Slim base image for SampSharp gamemodes running on open.mp x64.

Contents:

* `/server/components/SampSharp.so` — native host that loads the .NET runtime
  and your gamemode assembly inside open.mp's component system.
* `.NET 10 runtime` — for executing managed gamemodes.
* `tini` as the entry-point wrapper for clean signal handling.

What's intentionally **not** included:

* `omp-server` and the open.mp core components (`Actors.so`, `Vehicles.so`, …).
  The image isn't tied to a specific open.mp version — bring your own
  `omp-server` build (from source, a release artefact, or a separate image)
  in the consumer Dockerfile. See `example/` for a working pattern.

Usage
-----

```Dockerfile
FROM ghcr.io/<owner>/sampsharp-docker:latest

# 1) Provide omp-server + open.mp core components (your build/release).
COPY --from=<your-omp-image> /omp-server         /server/omp-server
COPY --from=<your-omp-image> /components/        /server/components/

# 2) Drop your published .NET gamemode in.
COPY ./gamemode-publish/ /server/gamemode/MyMode/

# 3) open.mp config that points at your gamemode.
COPY ./config.json /server/config.json
```

The base image sets `WORKDIR=/server`, `ENTRYPOINT=tini`, `CMD=./omp-server`,
and `EXPOSE 7777/udp` — override any of those if your scenario needs it.

Building locally
----------------

```sh
docker build -t sampsharp-docker:dev .
```

To pin a specific SampSharp commit / tag instead of `master`:

```sh
docker build \
  --build-arg SAMPSHARP_REF=v0.11.0 \
  -t sampsharp-docker:0.11.0 .
```

Tags published by CI
--------------------

* `:latest`  — `master` of SampSharp, rebuilt weekly.
* `:sha-<short>` — every push to the default branch.
* `:<git-tag>` — release tags pushed to this repo.

CI is defined in `.github/workflows/build-and-publish.yml`. The default branch
push rebuilds and republishes; `workflow_dispatch` can override
`SAMPSHARP_REF` to build against an arbitrary upstream ref on demand.

Example
-------

See [`example/`](./example) for a complete consumer Dockerfile that builds a
trivial SampSharp gamemode against this base image, pulls in `omp-server` from
source, and runs the result.

Legacy (SampSharp 6.0.3 + classic SA-MP)
----------------------------------------

The previous incarnation of this image, targeting SampSharp 6.0.3 on classic
SA-MP via `sampctl`, is preserved under [`6.0.3/`](./6.0.3) along with its
matching example in [`6.0.3/example/`](./6.0.3/example). It's no longer built
by CI but kept for reference and for users still on the classic stack.
