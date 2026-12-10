# machin-texgen

Agent-first CLI for tiling PBR textures: an image model (OpenRouter) paints the albedo; seams and maps are done locally in
[machin](https://github.com/javimosch/machin). Status: M0 spike.

    ./build.sh      # needs machin and a C compiler; stb headers are vendored
    export OPENROUTER_API_KEY=...     # or: sealed exec --env OPENROUTER_API_KEY=openrouter/texgen -- ./texgen ...
    ./texgen gen "grey and brown river gravel" --size 2 --out out/gravel
    ./texgen seam out/gravel/albedo.png          # free local blend; writes a 2x2 preview
    ./texgen maps out/gravel/albedo-seamless.png --out out/gravel   # height, normal, ao, roughness
    ./texgen view out/gravel     # writes out/gravel/view.html: sphere, floor and 2D (three.js from a CDN)

`--material stone|wood|metal|fabric` (on `gen`, `maps`, `view`; remembered in the folder) sets bump strength, height smoothing,
roughness, metalness and the preview displacement. Metalness is one value for the whole texture.

Every command prints one JSON object. Spend is added to `~/.texgen-ledger` (`TEXGEN_LEDGER`); `gen` stops at `--max-usd` (default 1).
Put a limit on the key too.

## Procedural materials
    ./texgen palette ref.png --n 7        # colours of a reference image, dark to light
    ./texgen render materials/mossbrick.mat --out out/brick --seed 3 --set moss=0.8     # free, tiles, exact maps
    ./texgen view out/brick

A `.mat` file is one statement per line: `name = op args` over tiling fields, then `albedo`, `height`, `rough`, `material`, `param`.
Ops: `noise stones bricks herringbone grain warp add sub mul max min top mix step light rand ramp vary over`.
The idea: an image model paints a reference once, an agent writes a `.mat` that reproduces it, and every later edit is free.

## Measured (2026-12-10, 1024 px, two materials, one run each)
| call | cost |
|---|---|
| gen, openai/gpt-image-2 low | $0.006 |
| seam --method model, gpt-image-2 low | $0.014 |
| gen, google/gemini-nano-banana-3 1K | $0.045 |

- Irregular materials (gravel): `seam` (blend) is enough.
- Structured ones (herringbone): blend ghosts the planks and `--method model` smears a band. Use a good first image instead
  (nano-banana-3's herringbone tiled well with no repair).
- The seam score (1.0 = wrap edge like any other column) is a hint only: look at the 2x2 preview.
- Maps are estimates from brightness, not scans.

Not done: 2K/4K, JPEG replies beyond what stb reads, other aspect ratios.
