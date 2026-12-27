# Decisions: the README and the CurseForge page

The add-on's page (`README.md`, which doubles as the CurseForge description) and its icon, word for word.

## The page, again (25 Dec 2026, after round 82)
The user: "do what we did for the clean quest tracker repo ... a before and after ... of like what Blizzard's looks like today, and then what mine looks
like whenever it switches over it. Making sure that there's no layout shift at all. You're anchoring from the top border ... generate me up the
different sections ... that highlight the main features of this add-on, what it can do and what it shows." The page of 17 Dec: the archive.
- **Two copies, the same words**: `README.md` and `docs/curseforge-description.html`, which is pasted into CurseForge's description (source view). Its
  films come from the repo's `main` on GitHub, so push first.
- **The order**: the map film as the opening; the quest chain; the list; the XP bar; the themes; then text: Works
  with (Questie, Clean Quest Tracker only: no Spoken, no Kerzo), Install and get started, Found a problem? (CurseForge comments).
- **Films carry the words**, as Clean Quest Tracker's do: a dark card, a gold headline, one sentence, a bar for each step; over the whole window, or
  beside a close-up of it. Seven headings on the page, at most two sentences under one.
- **The map film opens the page** (the user, 26 Dec 2026: "at the very top, to be like the hero"). The old opening film went: it "shares a lot of
  similarities" with the map's, and the chain it dug into is "already shown by the section where it says the whole quest chain".
- **No before and after** (the user, the same day: "I don't really want that"). The old opening film and the two wipes went the
  same day, once the new text was on CurseForge.
- **Films start on the defaults** (the user, 26 Dec: "defaulted with the pin on ... That's only if they click it and turns it on"): the pin is off in
  all of them, and the list's film clicks it. It opens with the sort panel and drags Dungeons to the top, "so as we can see that and how dungeons look".
- **The window never moves in its card.**
- **Quicker, after the first look** (the user, 25 Dec: "some of your steps take quite a long time to kind of get to the bloody point"): 9 to 14
  seconds each (the list, since the drag, 18); the pointer starts on the window and goes straight from one thing to the next. "I don't think we should start with auto open
  chains enabled": every film opens the chain by its bar. "how far along it is on completing its step": each step's bar fills until the next one.
- **The chain and the right-click are "a main selling feature"**: the chain's section has the right-click in bold; the chain and map
  films end on it, with a label at the pointer (drawn for the film; not in the add-on).
- **The XP bar is one picture** with its tooltip ("I don't even think that needs to be even a movie").
- **Still the rule**: "show what CQL does differently or adds, never re-teach Blizzard's default behaviour".
- **Honest pictures**: stand-ins: the party (Brannel, Tilly and a third), level 58 with its XP, and where the player is.
- Made by `python tools/films.py` (it says how) from recordings of the game, which are not kept. WebP, 1536 wide, each under 4.5 MB.
- CurseForge's editor and an animated WebP: untried for this page; Clean Quest Tracker's page is made the same way. If one doesn't play there, tell the
  user; don't switch quietly.

## The add-on's icon (27 Dec 2026; round 85, the user's pick)
**Quill and needle**: a thin aged-brass square with cut corners, stitched leather in it and a brass compass ring with four points. Here
the leather is blue and a cream quill lies across the ring; Clean Quest Tracker's is green, with the compass needle on the same slant.
The user: "Q should be the design language we go for". It replaced the bookmark and two lines of 17 Dec, the same picture in both add-ons.
- The look: painted like the game's own item icons (seen as a reference, nothing copied): real, worn materials, one clear thing inside, a
  border and a background. Turned down: smooth, glossy, rounded icons ("plastic ... Play-Doh"), a gold "!" set into a book and a compass
  ("cartoonish"), a book lying on the compass. Shown beside it: a ribboned journal and compass, a scroll and an arrow, a raven and a wolf.
- Painted with Codex; squared and the ring set on the middle by us: `tools/art-src/addon_icon.png` (1024 px). `tools/make_art.py` makes
  the rest. Change one add-on's icon only together with the other's.
- In game: `## IconTexture` -> `Media/AddonIcon.tga`, 64 x 64 32-bit; the add-on list draws it at 20 x 20 units
  (`Blizzard_AddOnList/AddonList.lua`), 36 px on the 4K screen. Without it the list showed the game's red question mark.
- Outside: `docs/icon-400.png` is the CurseForge avatar (CurseForge's moderation policy: "All avatars need to be 400x400 pixels"; WebP
  avoided), put there by hand; `docs/icon-128.png` heads the README; `docs/icon.png` is 512.
