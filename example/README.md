Docker example
==============

A consumer Dockerfile that demonstrates how to build a SampSharp/open.mp x64
gamemode image on top of `sampsharp-docker`. The Dockerfile is split into
three stages:

1. **`openmp-builder`** — clones and builds open.mp from upstream sources,
   producing `omp-server` and the core `components/*.so`. In production you'd
   typically replace this stage with a `COPY --from=<your-omp-image>` to avoid
   rebuilding the server on every gamemode commit.
2. **`gamemode-builder`** — placeholder stage. Replace it with a real `dotnet
   publish` of your `MyMode.csproj`.
3. **Final image** — pulls `SampSharp.so` and the .NET runtime from the
   `sampsharp-docker` base, plus omp-server, the gamemode publish output, and
   `config.json`.

Building
--------

```sh
docker build -t sampsharp-example .
```

The first build compiles open.mp, which takes ~10 minutes on a clean cache.
Subsequent rebuilds reuse the cached open.mp build unless its source ref
changes.

Running
-------

```sh
docker run --rm -it -p 7777:7777/udp sampsharp-example
```

Notes
-----

- The placeholder gamemode stage produces an empty `gamemode/MyMode/`. With
  no actual managed assembly the server will start, fail to load the gamemode
  and exit. Wire up your own `dotnet publish` step before expecting it to
  serve.
- Replace `<owner>` in the final-stage `FROM` directive with the GHCR namespace
  the base image is published under.
