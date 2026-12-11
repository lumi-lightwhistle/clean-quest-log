# Theme art pipeline

Builds a painted theme's frame art (`THEMES-PLAN.md`) from Codex paintings to the game's TGAs. Python 3 with numpy
and Pillow; every script runs from any folder. The theme is `$CQL_THEME` (default `default`).

| Where | What |
|---|---|
| `tools/themes/` | these scripts and `base.png` (the in-game shot of the open window, 1.8 px per unit) |
| `tools/art-src/themes/<theme>/` | masters (the PNGs the TGAs are made from), `manifest.json` (each texture's size and use), `geom-full.json` / `geom-trimmed.json` (each piece's place in window units), `choice.json` (which painted variant each piece uses) |
| `.../<theme>/src/` | the raw paintings, every variant (`<job>_<n>.png`) |
| `.../<theme>/ref/` | the concept, `reg.json` (concept to window units), `boxes.json` and `crops/` (what Codex was shown) |
| `.../<theme>/prompts/` | the Codex prompts and `jobs.txt` (job and the crop it attaches) |
| `Media/Themes/<theme>/` | the runtime TGAs (32-bit, straight alpha, power-of-two, about 2x on-screen size) |
| `tools/themes/work/<theme>/` | scratch, not in git: `out/` (mock renders), `gen/` (Codex sheets), `logs/` |

## Changing the art

- **A tweak to a piece** (colour, a detail): edit its painting in `src/` (the variant `choice.json` names), then
  `python tools/themes/assemble.py` (the mock, `work/<theme>/out/full.png` and `trimmed.png`) and
  `python tools/themes/export.py` (masters, TGAs, manifest, geometry). Look before exporting:
  `python tools/themes/zoom.py <name> u0 v0 u1 v1 [full|trimmed] [scale]` enlarges a region;
  `python tools/themes/cmp.py <name> u0 v0 u1 v1` puts it beside the concept.
- **Repainting a piece**: `bash tools/themes/gen.sh <job> <crop> [out]` (Codex; `$CODEX` is its exe), then
  `python tools/themes/split.py <out>`, set the new variant in `choice.json`, assemble, export.
- **Moving a piece**: its anchor is in `assemble.py` (`EXTRAS`, the bands `TOP`/`LEFT`/`RIGHT`/`BOT`, the plaque,
  crest, drawer and XP functions); after T1 the game reads positions from the theme table in the Lua.
- In game, a changed TGA needs a full game restart (`AGENTS.md`, step 4).

## How the frame is built (keep it so: no seams)

- **One design, mirrored left to right** (the user's consistency pass, 11 Dec): the bottom-right corner is the
  bottom-left mirrored (`sprite()`), the top-right is the top-left mirrored with its ring painted out
  (`mirror_tr.py`: Codex repaints only the ring's disc, from `ref/crops/tr_inpaint.png`; every other pixel stays
  the top-left's), and each right-hand rail is the left-hand one mirrored, meeting at the same height. So a change
  to a left-hand piece is a change to both sides: after editing the top-left, rerun `mirror_tr.py`.
- Corners are scaled from their own cut-edge bands and anchored at the outer edges; the top-left ring lands on the
  book.
- **Rails are the corners' own rails carried on**, never a separately painted strip: each corner is cut at a plain
  stretch (`CUTS`), the stretch just before the cut is mirror-tiled outward (the first copy mirrored at the cut, so
  no edge shows) and the two halves of a side blend over 16 units: under the plaque on top, under the boss at the
  foot, and on the sides where the two strips look most alike. A big colour change to one corner therefore wants
  the same change on its neighbours.
- The top rail runs plain past each corner's one spike (`PLAIN`): a tile repeated straight, its plank made periodic,
  its mouldings levelled; the corner eases into it. Default has no extras (the user cut them all).
- The quest chain's border is the main top-right and bottom-right corners at 0.75, cut shorter (`DCUTS`). Trimmed is everything at 0.85 about
  each band's inner edge, extras hidden.
- `CUTS`, `EXTRAS` and the anchors are in Default's sprite pixels: another theme's paintings need their own values.
- New concept: `reg.py` registers it to `base.png` (writes `ref/reg.json`), `crops.py` cuts the crops from
  `ref/boxes.json`; Default's combined sheets (`xp_style.png`, `extras.png`) were put together by hand.
  `make_prompts.py` holds Default's prompt wording.
