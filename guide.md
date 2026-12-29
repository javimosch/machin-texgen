# texgen guide (for agents)

texgen makes tiling PBR textures. Two ways: paint with an image model (`gen`, costs money) or render a `.mat` program (`render`, free,
exact maps, seeds and parameters). The usual job: get ONE reference image, then write a `.mat` that reproduces it.
You are the fitting loop: render, LOOK at the PNGs, edit the file, repeat.

## Commands (each prints one JSON object)
    texgen examples [NAME|--all] [--out DIR]   working .mat files to start from (no reference needed); without --out they go to ./texgen-examples/
    texgen render FILE.mat --out DIR [--seed N] [--size 1024] [--set name=value]...   albedo/height/normal/ao/roughness.png
    texgen palette IMG [--n 7]        colours of an image, dark to light (for ramps)
    texgen grid IMG --out OUT.png     the image at 2x its size with a line every 64 image pixels, brighter every 256 (to read coordinates)
    texgen view DIR                   DIR/view.html: sphere, floor, 2D
    texgen seam IMG | maps IMG | score IMG | spent
    texgen gen "subject" --out DIR    paid; needs OPENROUTER_API_KEY

## .mat files
One statement per line; `#` starts a comment line. `name = op args...`; an arg is a number, a param name or an earlier name.
Every field is a tiling square of values, normally 0..1. Colours are `#rrggbb` (lower case) or a colour field.
Required: `albedo NAME`, `height NAME`. Optional: `rough NAME`, `material stone|wood|metal|fabric`, `param NAME VALUE`,
`tile METRES` (how wide one tile is) and `depth METRES` (how far white stands above black in the height map).

Give `tile` and `depth` real values (a brick wall: `tile 1.3`, `depth 0.012`). The height map uses 0..1 whatever the material, so
these are the only record of its scale: they go to `relief.json`, `view` displaces to true scale, and `texgen preview DIR` writes
`preview.png`, a low-angle view with sun shadows and a true-proportion cross-section. Look at it: spikes mean too much depth.
The normal map does not change with `depth`; use `--strength` for that.

Layouts (X also gives X.id, a random value per piece; X.mask; X.u X.v, position inside the piece):
    X = stones grid radius salt          one rounded stone per grid cell (radius ~0.6-0.8 cell units); also X.dome (round profile)
    X = bricks cols rows gap bevel [shift]   gap and bevel in brick heights; each row moves by `shift` of a brick
                                         (default 0.5 running bond, 0 straight columns); rows*shift must be whole
    X = herringbone planks length gap bevel   at 45 degrees; widths: planks = how many across, a multiple of length
    X = top A B                          two stone layers, the higher wins (keeps id/mask/dome/u/v)
    X = scale A factor                   lower a stone layer, keeping its id/mask/dome/u/v
    X = blades grid count long wide chance salt   tufts of curved tapered strokes (grass; short + wide = leaves). long/wide in
                                         cell units. X = height, X.mask, X.id per blade, X.u root to tip, X.v across
    X = scatter KIND grid chance long wide salt [holes]   KIND leaf|oval|lobed|needle|twig. Randomly turned and stacked; long/wide in
                                         cell units (needle/twig: wide = thickness). X = height, X.mask, X.id, X.u X.v, X.rib (veins),
                                         X.spot (blotches); holes 0..1 eats holes in leaves
    X = scatter cutout grid chance long salt sheet.png [dome] [veins] [curl]
                                         relief: dome 0 flat .. 1 round (pebbles), veins raises markings, curl lifts the ends
                                         (defaults 0.2 0.6 0.4); strew the separate objects found on the picture's plain background (a sheet
                                         of leaves on white). X = height, X.mask, X.id, X.color (their pixels: col = over col X.color X.mask)
    X = chips A depth freq               bites out of brick/plank edges (depth ~0.1-0.4)
    X = warp A WX WY amount              displace by two noise fields (amount in texture widths, ~0.01)
Fields:
    X = noise freq octaves gain          fractal noise 0..1
    X = dots grid radius chance salt     sparse round dots (speckles, pits)
    X = grain PIECES freqU freqV octaves streaks along planks or bricks
    X = add|sub|mul|max|min A B
    X = mix A B T                        A + (B - A) * T
    X = step A lo hi                     smooth threshold
    X = rand A salt                      another random value per distinct A (e.g. of X.id)
    X = light HEIGHT gain                1 on flat ground, more/less on slopes lit from the top left (gain ~1)
Layers (multi-material):
    X = include other.mat [param=value ...]   another material as a layer: X is its colour, X.height, X.rough
    M = heightblend LOW TOP soft         M is 1 where height TOP stands above height LOW; M.height is the combined height
        then: col = over A B M      height M.height      r = mix A.rough B.rough M
Colour:
    C = ramp A #c1 #c2 ...               colours along A
    C = vary C A lo hi                   brightness multiply, lo at A=0 and hi at A=1
    C = over C1 C2 MASK                  C2 where MASK is 1
    C = skin PIECES ref.jpg cx cy length width degrees [cx cy ...]
        colour each piece from a patch of the reference (centre, size, angle, in ITS pixels). Give several patches. Keep each patch
        strictly inside one stone/brick/plank, or gap lines appear in every piece. The path is relative to where you run texgen.

## Example
    material stone
    param moss 0.4
    b = bricks 6 20 0.2 0.14
    tone = ramp b.id #7b3f30 #a45a43 #b06a50
    col = over #8a8478 tone b.mask
    patch = noise 3 6 0.62
    hi = sub 1.1 moss
    m0 = sub patch hi
    m = step m0 0.0 0.16
    col2 = over col #4d5424 m
    albedo col2
    height b

## Working method
1. Look at the reference. Count the pieces across and down: that fixes the layout numbers.
2. Get the layout right with flat colours first; compare side by side.
3. Add colour (`palette`, then `skin` for real surface detail; `grid` to read patch coordinates).
4. Add wear last and lightly: dots and noise are easy to overdo.
5. Check seeds 1..3 and any param you expose. Tiling is automatic.

## Details that matter
- `warp`: a pixel is read from `(WX - 0.5) * amount` across and `(WY - 0.5) * amount` down (in texture widths). A number works as a field.
- `.u` runs along a brick/plank from 0 to 1, `.v` across it; on bricks `.v` is 0 at the top. On stones both span the stone.
- `skin`: `length` goes along `.u`, `width` along `.v`, `degrees` turns the patch clockwise from "length points right". Patches are picked
  at random per piece and mirrored half the time; repeat a patch in the list to make it more frequent.
- Math ops do not clamp: `sub` can go negative, and only `ramp`, `over`, `step` and the written images clamp to 0..1.
- `rough NAME` is the roughness map (0 mirror, 1 matt). `material` picks the default roughness, bump strength and preview settings.
- `seam` in the output: the wrap edge against ordinary columns; about 1 is clean. Rendered files tile by construction.

## Telemetry
texgen sends one anonymous usage event after a command finishes: tool, version, event (install on the first run, then run or error), verb (one of gen seam maps grid view render palette score spent examples guide), os, arch, exit class (0, 80, 90, 100, 110) and a UTC timestamp. No identifier, argument, file name, material name, path, prompt or error text. `version`, `update`, `install`, `uninstall`, `telemetry` and unknown commands send nothing.
- The first run prints a 3-line notice on stderr (never stdout), once.
- `texgen telemetry` prints the real next payload; `texgen telemetry --off` turns it off for good, `--on` back on.
- `TEXGEN_TELEMETRY=0` or `DO_NOT_TRACK=1` turn it off for one run; it is off when `CI`, `GITHUB_ACTIONS`, `GITLAB_CI` or `BUILDKITE` is set.
- Collector: https://grange.intrane.fr/t, override with `TEXGEN_TELEMETRY_URL`. The send is last, waits at most 2 seconds, never retries and never changes the exit code.

