# Decisions: the README and the CurseForge page

The add-on's page (`README.md`, which doubles as the CurseForge description) and its icon, word for word.

## The page, again (25 Dec 2026, after round 82)
The user: "do what we did for the clean quest tracker repo ... a before and after ... of like what Blizzard's looks like today, and then what mine looks
like whenever it switches over it. Making sure that there's no layout shift at all. You're anchoring from the top border ... generate me up the
different sections ... that highlight the main features of this add-on, what it can do and what it shows." The page of 17 Dec: the archive.
- **Two copies, the same words**: `README.md` and `docs/curseforge-description.html`, which is pasted into CurseForge's description (source view). Its
  films come from the repo's `main` on GitHub, so push first.
- **The order**: the hero; Before and after (the list, then one quest opened); the quest chain; the list; the map; the XP bar; the themes; then text: Works
  with (Questie, Clean Quest Tracker only: no Spoken, no Kerzo), Install and get started, Found a problem? (CurseForge comments).
- **Films carry the words**, as Clean Quest Tracker's do: a dark card, a gold headline, one sentence, a bar for each step; over the whole window, or
  beside a close-up of it. Seven headings on the page, at most two sentences under one.
- **No layout shift**: Blizzard's window is laid on ours by its frame, so the top, left, right and bottom borders fall on the same lines (0.75% wider, 0.52%
  taller); only what is inside changes. In the films the window never moves in its card.
- **Quicker, after the first look** (the user, the same day: "some of your steps take quite a long time to kind of get to the bloody point"): 9 to 14
  seconds each, about half; the pointer starts on the window and goes straight from one thing to the next. "I don't think we should start with auto open
  chains enabled": every film opens the chain by its bar. "how far along it is on completing its step": each step's bar fills until the next one.
- **The chain and the right-click are "a main selling feature"**: the chain's section comes first, with the right-click in bold; the hero, chain and map
  films end on it, with a label at the pointer (drawn for the film; not in the add-on).
- **The XP bar is one picture** with its tooltip ("I don't even think that needs to be even a movie").
- **Still the rule**: "show what CQL does differently or adds, never re-teach Blizzard's default behaviour".
- **Honest pictures**: Blizzard's side is the game with Clean Quest Log and Spoken off for one /reload, every heading opened, Questie on as in ours. Two
  marks of ForeverQuestTint (an infinity sign after a name) were taken off that still. Blizzard's page really shows Tanaris for Fire Plume Forged
  (`QuestMapFrame_ShowQuestDetails` goes to the quest's zone); ours goes to the goal. Stand-ins in ours: the party (Brannel, Tilly and a third), level 58 with
  its XP, and where the player is.
- Made by `python tools/films.py` (it says how): the wipes from the four stills in `tools/readme-src/`; the films from recordings of the game, which are
  not kept. WebP, 1536 wide, each under 4.5 MB.
- CurseForge's editor and an animated WebP: untried for this page; Clean Quest Tracker's page is made the same way. If one doesn't play there, tell the
  user; don't switch quietly.

## The add-on's icon (17 Dec 2026; round 45-addon-icon, the user's picks)
Playground: https://claude.ai/artifact/DXiccvFgcfRHHc2AjgpbrF. Asked for: Clean Quest Tracker's icon with CQL's blue in
place of its green, so the two read as a family. The user's picks: **Earned blue** (`#1f4fbf`, `C.xpfEarned`, the XP
bar's earned part; offered beside the ready part's ice `#3fc0e8`), **depth 100%** (the leather averages `#1e4dbd`),
mark **List** (CQT's bookmark and two lines; a painted open-book mark was offered and not taken).
- Made from CQT's 1254 px painting: only the green leather was rebuilt (OKLab: each pixel's shading kept as a share of
  the light, the leather's average set on the blue); the gold rim, stitching, ribbon and cream bars are CQT's pixels.
  The result is `tools/art-src/addon_icon.png`; `tools/make_art.py` makes the rest.
- In game: `## IconTexture` -> `Media/AddonIcon.tga`, 64 x 64 32-bit, cropped flush like CQT's; the add-on list draws
  it at 20 x 20 units (`Blizzard_AddOnList/AddonList.lua`), 36 px on the 4K screen. Without it the list showed the
  game's red question mark.
- Outside: `docs/icon-400.png` is the CurseForge avatar (CurseForge's moderation policy: "All avatars need to be
  400x400 pixels"; WebP avoided); `docs/icon.png` (512) and `docs/icon-128.png` match CQT's README files.
