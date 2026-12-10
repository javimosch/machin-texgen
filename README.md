<p align="center"><img src="docs/icon.svg" width="112" alt="machin-texgen icon"></p>

# machin-texgen

Tiling PBR textures from a text file an agent can write. An image model (optional, OpenRouter) paints one reference; a short `.mat`
program reproduces it, and from then on seeds and edits are free, maps are computed from the real height, and the result tiles.
Written in [machin](https://github.com/javimosch/machin).

![Four materials rendered by texgen: river gravel, herringbone oak, mossy brick, terracotta roof](docs/spheres.jpg)

**Experimental.** Built and tested on Linux only. The `.mat` language will change. Procedural results are not photo quality: they are
flatter and more regular than the AI references they imitate. **[Website](https://javimosch.github.io/machin-texgen/)**

## Quick start

    ./build.sh      # needs machin, python3 and a C compiler; the stb image headers are vendored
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
