<p align="center"><img src="docs/icon.svg" width="112" alt="machin-texgen icon"></p>

# machin-texgen

**Procedural PBR materials, node-based in plain text:** multi-material blending, height blend, seamless by construction, from a file an
agent can write. An image model (optional, OpenRouter) paints one reference; a short `.mat`
program reproduces it, and from then on seeds and edits are free, maps are computed from the real height, and the result tiles.
Written in [machin](https://github.com/javimosch/machin).

![Four materials rendered by texgen: river gravel, herringbone oak, mossy brick, terracotta roof](docs/spheres.jpg)

**Experimental.** Built and tested on Linux only. The `.mat` language will change. Procedural results are not photo quality: they are
flatter and more regular than the AI references they imitate. **[Website](https://javimosch.github.io/machin-texgen/)**

## Features

- **Node-based procedurals, as text.** Each line of a `.mat` file is a node (`name = op inputs`), names are the wires. There is no
  visual node editor.
- **Multi-material blending.** `include` brings another material in as a layer, with its colour, height and roughness.
- **Height blend.** `heightblend` shows the upper layer only where it stands above the lower one, so stones poke through grass.
- **Layouts:** bricks (running or stacked bond), herringbone, stones, grass blades, with chips, speckles, warp and noise.
- **Scatter:** strew leaves (pointed, oval or lobed, with veins, spots and holes), needles and branching twigs, each turned and stacked
  at its own height.
- **Cut-outs:** `scatter cutout` finds the separate objects on a picture with a plain background (a sheet of leaves on white) and
  strews their real pixels, with relief: a rounded profile, raised veins and markings, curled ends.

![Cut-outs with relief: autumn leaves and river pebbles, each cut from a sheet made with an image model](docs/cutouts.jpg)
- **Image-guided detail:** `skin` colours each brick, plank or stone from a patch of a reference image.
- **PBR maps from a real height field:** albedo, height, normal, ambient occlusion, roughness.
- **Seeds and parameters** for free variations; every output tiles.

![Grass and moss over river gravel, blended by height: sphere, then cover=0.2 and cover=0.8](docs/layers.jpg)

    g = include materials/gravel.mat
    v = include materials/mossgrass.mat tufts=0.7
    patch = noise 3 6 0.6
    lift = sub patch 0.5
    spread = mul lift 3.5
    top = add v.height spread
    m = heightblend g.height top 0.2
    col = over g v m
    albedo col
    height m.height

(`materials/grass_gravel.mat` is the full version; `include` paths are relative to where texgen runs.)

![Leaf litter: drawn leaf shapes, then cut-outs from a leaf sheet, flat and on a sphere](docs/litter.jpg)

    new = scatter leaf 8 0.9 1.15 0.62 4      # grid, chance, length, width, salt
    tw = scatter twig 6 0.6 1.4 0.07 3        # grid, chance, length, thickness, salt
    lv = scatter cutout 6 0.95 1.3 4 materials/refs/leaves.jpg    # grid, chance, size, salt, sheet

## Relief depth and preview

The height map always uses 0..1, so it does not say whether white is 3 mm or 30 cm above black. Two lines in a `.mat` do:

    tile 1.3       # metres one tile covers
    depth 0.012    # metres between black and white in height.png

`render` writes them to `relief.json`, `view` displaces to true scale, and `preview` draws the result as a PNG with no browser: a
low-angle view with sun shadows, and a cross-section of one tile underneath at the same scale up as across.

    texgen render examples/brick.mat --out out
    texgen preview out --angle 20            # out/preview.png
    texgen preview out --depth 0.03          # try another depth without rendering again

## Install and update

    curl -fsSLO https://github.com/javimosch/machin-texgen/releases/download/v0.5.0/texgen-v0.5.0-x86_64-linux
    curl -fsSLO https://github.com/javimosch/machin-texgen/releases/download/v0.5.0/texgen-v0.5.0-x86_64-linux.sha256
    sha256sum -c texgen-v0.5.0-x86_64-linux.sha256
    chmod +x texgen-v*-x86_64-linux && ./texgen-v*-x86_64-linux install     # copies itself to ~/.local/bin/texgen
    texgen update            # --check only reports (exit 5 if newer); the previous binary stays as texgen.bak
    texgen uninstall

`install`, `uninstall` and `update` are in releases after v0.1.0; `update` needs `curl`.

The binary carries starter materials (from v0.3.0): `texgen examples` lists them, `texgen examples --all --out mats` writes them.

## Telemetry

From v0.4.1 texgen counts its own use, anonymously, and says so on the first run. After a command finishes it sends one event to `https://grange.intrane.fr/t`: tool, version, `install` / `run` / `error`, the command name (`gen`, `seam`, `maps`, ...), os, arch, exit class and a timestamp. It never sends an identifier, arguments, file or material names, paths, prompts or error text. `version`, `update`, `install`, `uninstall` and unknown commands send nothing.

    texgen telemetry          # the exact payload it would send next, and whether it is on
    texgen telemetry --off    # off for good (--on to undo)
    TEXGEN_TELEMETRY=0 texgen ...   # or DO_NOT_TRACK=1, for one run

It is also off in CI (`CI`, `GITHUB_ACTIONS`, `GITLAB_CI`, `BUILDKITE`). The send waits at most 2 seconds, never retries, and never changes the result or exit code. Point `TEXGEN_TELEMETRY_URL` at your own collector to keep the signal in house. The protocol is [cli-telemetry-spec](https://github.com/javimosch/cli-telemetry-spec).

## Quick start

Download the static Linux binary (x86_64) from the [releases](https://github.com/javimosch/machin-texgen/releases), or build it:

    ./build.sh      # needs machin, python3 and a C compiler; the stb image headers are vendored
    # the example materials and their reference images are in materials/: run them from the repository root
    ./texgen guide                                         # everything an agent needs
    ./texgen render materials/mossbrick.mat --out out/brick --seed 3 --set moss=0.8
    ./texgen view out/brick                                # out/brick/view.html: sphere, floor, 2D (three.js from a CDN)

`render` writes `albedo.png`, `height.png`, `normal.png` (OpenGL), `ao.png` and `roughness.png`. A 1024 px material takes a few
seconds.

## How it is meant to be used

The CLI prints JSON and has a built-in guide, so the agent driving it is the fitting loop: render, look at the image, edit the file.
`materials/roof.mat` was written that way by a Claude Sonnet agent that had only the binary, the guide and a reference image
(11 renders, one run).

## From an image

    export OPENROUTER_API_KEY=...                          # put a spending limit on the key
    ./texgen gen "grey and brown river gravel" --size 2 --out out/gravel
    ./texgen seam out/gravel/albedo.png                    # free local blend: good for irregular materials, ghosts on structured ones
    ./texgen maps out/gravel/albedo-seamless.png --out out/gravel     # maps estimated from brightness, not scans

Prices seen on 2026-12-10 for one 1024 px image: about $0.006 (`openai/gpt-image-2`, low quality), $0.04 to $0.045
(`google/gemini-nano-banana-3`). `gen` keeps a ledger and stops at `--max-usd` (default 1).

## Licence

MIT. `vendor/` holds [stb](https://github.com/nothings/stb) headers (public domain / MIT). The images in `materials/refs/` were made
with an image model and are there so the examples render.
