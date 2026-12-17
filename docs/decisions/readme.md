# Decisions: the README and the CurseForge page

The add-on's page (`README.md`, which doubles as the CurseForge description), word for word.

## The page (17 Dec 2026; round 44-readme, the user's picks)
Playground: https://claude.ai/artifact/C682UFb7hWZ15oE3TsmkuW (its source, the drawing of every panel and the copy
review, is in the artifact). Asked for: a page built from pictures that carry the words (Clean Quest Tracker's
labelled close-ups: real in-game rows on a dark panel, thin gold lines to short labels), not an HTML page; every
headline, label and blurb checked from a brand-new player's view (no builder's words: docked, Swap, Overview,
medallion, pill, tick); short and concrete.
- The user's rule (first review): "show what CQL does differently or adds, never re-teach Blizzard's default
  behaviour". So no labels for zone folding, difficulty colours, done / to-do marks, the story, item clicks, XP or
  money, Abandon / Track / Share; no "opens from anywhere" section; no "and lots more" grid. "Show it on screen while
  you play" became "Track this quest". The chain panel: "perfect, keep as is".
- The order: the hero, Before and after (the list wipe first, then the page wipe), the list, the quest page (labels: Back or
  right-click; Auto-open chains; the hand-in line, click to see them on the map; the chain line, click to see every
  step), the quest chain, the map (Winterspring, not Un'Goro: no quest open, then one open), the XP bar; then text:
  Works with (Questie, Clean Quest Tracker only: no Spoken, no Kerzo), Install and get started, Found a problem?.
- The wipes (asked for: "Make the wipe"; then the list first, both views, the same quest): the game's own map and
  quest log (Clean Quest Log off for one /reload) against ours, The Apes of Un'Goro, one scene, shot in one game
  turn. "The top border of both windows the shared baseline", both windows whole, the shorter ending earlier. The
  user picked **WebP** over GIF. Made by `python tools/wipe.py` from `tools/readme-src/` (the windows cut out of
  the 4K shots; the shots themselves are not kept).
- The hero (asked for after the first README, 17 Dec; "Swap it in"): one looping animation recorded in the game,
  in place of two stills (a quest's page with its chain shut, then open). The list, a click on Linken's Memory (not
  Pawn Captures Queen: it needs the list scrolled, and the loop needs the list still), its page (the hand-in pinged
  on the map), a click on its chain line, the chain (step 9 of 13), a right-click on the page, the list: 6.4 s,
  about 2 s on each view, the end the same frame as the start. The real mouse clicked and moved straight off the
  window, so nothing hovers and no tooltip shows; the game's own pointer is drawn in after, gliding eased between
  the real click spots, a little press on each click, no ripples. Caption: "Pick a quest, open its chain,
  right-click to go back"; the title, pitch and small line are text above it. Made by `python tools/hero.py` from
  `tools/readme-src/hero_*` (the frames it uses, cut from the recording; the recording itself is not kept).
- My call (asked to judge it): the list's "Search your quests" and "34 quests of the 40 you can hold" labels left
  out, and "with search" from its blurb: the game's own window has both a search box and "Quests: 34/40" (the list
  wipe shows them), so they re-teach a default.
- Pictures: the panels drawn by the playground at 2x (1720 wide, Friz Quadrata), saved as JPEG (quality 90, no
  chroma subsampling) in `docs/readme/`; the wipes and the hero WebP, 1536 wide. The party counts and names in the list, chain and
  tooltip shots are test members (`Party.Who` overridden for the shot).
- CurseForge: the repo is private, so its copy of the page needs the pictures uploaded to CurseForge. Before that,
  check that its description editor takes an animated WebP and plays it: CurseForge's moderation policy (modified
  22 Oct 2026) says, of project avatars, "There is a known bug currently with webp formats, avoid using those", and
  nothing of description images. If WebP fails there, tell the user (`python tools/wipe.py --gif` and
  `python tools/hero.py --gif` add 1024-wide GIFs: the wipes about 1 MB each, the hero about 4 MB); don't switch
  quietly. Bug reports go to the CurseForge comments for now (the GitHub repo is
  private).
