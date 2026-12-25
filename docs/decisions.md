# Decisions and open deviations

The user's decisions, and the deviations reported to them, are in `docs/decisions/`, a file or more per area. Don't undo a
decision or "fix" a deviation unless the user asks.

## Finding one
`python tools/repomap.py NAME` prints an area with its decisions' sections and their lines; `docs/areas.md` says which files
are whose. Read the sections a task needs, not whole files. What a later decision replaced, and the old build logs, are in
`docs/history/decisions-archive.md` under the same titles; its last two parts say where each old section went.

## Writing one
- A section in its area's file: `## What it is about (date, round, the playground's link)`. A new file goes on its area's
  card in `docs/areas.md`.
- It says **what the user picked and why**, in their own words where the words matter, what they turned down, and what must
  not come back.
- It leaves out how it is built (the code and its comments say that), which files or tests hold it, and whether it is built,
  copied or seen in game (`docs/STATUS.md`). So a later change to the code leaves it alone.
- When a pick replaces an older one, the old text moves to the archive under its title, and one line here says so.
- A section stays under 7,000 bytes. A file has no limit: nobody reads it whole, so nothing older is squeezed to make room.
