# The XP bar's art

`xp_final.py` makes the XP bar's textures in `Media/Themes/default/` (the folder name stays: the frame goldens and
`tests/test_theme.lua` record those paths) from the masters in `tools/art-src/themes/default/xp/`. Python 3 with numpy
and Pillow.

    python tools/themes/xp_final.py          write the TGAs (copies a missing master from the design rounds first)
    python tools/themes/xp_final.py --check  rebuild in memory and compare with the TGAs byte for byte

New or changed TGAs need a full game restart. The painted frame themes and their pipeline were removed on 13 Dec 2026
(`docs/decisions.md`); git history has them.
