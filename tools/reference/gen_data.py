"""Write data.js for the Clean Quest Log mock-up.

Usage: python gen_data.py <QuestieDB folder> <out data.js>
Known quests and texts come from the user's two Kerzo snips; chains, givers, zones, levels
and XP come from QuestieDB (same graph walk as Kerzo's puenteQuestie.lua). Quests in the
collapsed zones are real database quests used as a sample fill (flagged sample: true).
"""
import json
import os
import sys

QDIR, OUT = sys.argv[1], sys.argv[2]
sys.argv = [sys.argv[0], QDIR, os.devnull]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import questdb as db  # noqa: E402

ALLIANCE = 77
PLAYER = {"name": "Lumi Lightwhistle", "level": 56, "xp": 7802, "max": 187900}


def alliance(qid):
    races = (db.row("Quest", qid) or {}).get(6)
    return not (isinstance(races, int) and races and not (races & ALLIANCE))


def place(npc):
    if not npc:
        return None
    w = npc.get("where") or {}
    out = {"name": npc.get("name"), "zone": w.get("zone")}
    if w.get("x") not in (None, -1) and w.get("x", 0) >= 0:
        out["x"], out["y"] = w["x"], w["y"]
    return out


def chain_rows(qid):
    """Kerzo-style chain, Alliance-only, consecutive same-title steps merged."""
    steps = [s for s in db.chain(qid) if alliance(s["id"])]
    if len(steps) <= 1:
        return None
    # renumber steps densely after the faction filter
    order = sorted({s["step"] for s in steps})
    renum = {v: i + 1 for i, v in enumerate(order)}
    groups = []
    for s in steps:
        s = dict(s, step=renum[s["step"]])
        if groups and groups[-1]["title"] == s["name"]:
            groups[-1]["members"].append(s)
        else:
            groups.append({"title": s["name"], "members": [s]})
    cur_step = next(renum[s["step"]] for s in db.chain(qid) if s["id"] == qid)
    rows = []
    for g in groups:
        m = g["members"]
        first, last = m[0], m[-1]
        lo, hi = first["step"], last["step"]
        lv = [x["level"] for x in m if x["level"]]
        cur = any(x["id"] == qid for x in m)
        if cur:
            state = "current"
        elif hi < cur_step:
            state = "done"
        else:
            state = "future"
        xps = [x["xp"] for x in m if x["xp"]]
        obj = next((x["objectives"][0] for x in m if x["objectives"] and x["objectives"][0]), None)
        rows.append({
            "range": str(lo) if lo == hi else "%d-%d" % (lo, hi),
            "lo": lo, "hi": hi,
            "title": g["title"],
            "level": min(lv) if lv else None,
            "levelHi": max(lv) if lv else None,
            "req": first["reqLevel"],
            "xp": sum(xps) if xps else None,
            "zone": first["zone"] if isinstance(first["zone"], str) else None,
            "start": place(first["startNpc"]),
            "end": place(last["endNpc"]),
            "obj": obj,
            "state": state,
            "count": len(m),
        })
    nxt = next((r for r in rows if r["state"] == "future"), None)
    if nxt:
        nxt["state"] = "next"
    return {"total": max(r["hi"] for r in rows), "current": cur_step, "rows": rows}


def dbq(qid):
    q = db.quest(qid)
    return {
        "level": q["level"], "req": q["reqLevel"], "zone": q["zone"] if isinstance(q["zone"], str) else None,
        "obj": (q["objectives"] or [None])[0], "start": place(q["startNpc"]), "end": place(q["endNpc"]),
        "dbxp": q["xp"],
    }


# ---------------------------------------------------------------- the user's real quests
FLINT_DESC = ("The only information we have thus far, then, is that Nathanos Marris may have been slain by "
              "this Blightcaller. We assume the Blightcaller is the same fiend that disposed of my agents.\n\n"
              "Flint Shadowmore, another SI:7 operative, is stationed at the Alliance encampment of Chillwind "
              "Point in the Western Plaguelands. Seek him out; he will debrief you on the current situation in "
              "the Plagues and give you an assignment.\n\nGood luck, Lumi Lightwhistle.")
CLAWS_DESC = ("Two behemoths patrol the place the Blackmaw once called home: Bonesnout, the Unbroken and "
              "Withermaw, the great bear. Generations of hunters have tried to fell them, and all have failed.\n\n"
              "I take no joy in asking you to slay these magnificent beasts, but my people need to be able to "
              "return home. The least I can do is ensure their deaths are not in vain. If you bring me their "
              "remains, I will fashion a weapon in memory of their strength.")

known = [
    # zone, id, state, xp shown by Kerzo, extra
    ("Alterac Valley", 7261, "ready", 6600, {"tag": "PvP"}),
    ("Blackmaw Hold", 92069, "progress", 12400, {
        "tag": "Dungeon", "desc": CLAWS_DESC,
        "goals": [["Claws of the Great Bear", 0, 1], ["Tusks of the Unbroken", 0, 1]],
        "choice": ["rw_claw", "rw_staff", "rw_malleus"]}),
    ("Stormwind City", 5066, "ready", 380, {}),
    ("Stormwind City", 3789, "ready", 380, {}),
    ("Stormwind City", 1015, "ready", 550, {}),
    ("Stormwind City", 6501, "ready", 6600, {}),
    ("Western Plaguelands", 6184, "ready", 4950, {"elite": True, "desc": FLINT_DESC, "tracked": True}),
]

# ---------------------------------------------------------------- sample fill (real DB quests)
sample = [
    ("Azshara", 6804, "ready", None, {}), ("Azshara", 6805, "progress", None, {"goals": [["Thundering Charge", 3, 8]]}),
    ("Azshara", 3509, "progress", None, {"goals": [["Name of the beast learned", 0, 1]]}),
    ("Blackrock Depths", 4263, "progress", None, {"tag": "Dungeon"}),
    ("Blackrock Depths", 4286, "ready", None, {"tag": "Dungeon"}),
    ("Blackrock Depths", 4123, "progress", None, {"tag": "Dungeon"}),
    ("Blackrock Spire", 4701, "progress", None, {"tag": "Dungeon"}),
    ("Blackrock Spire", 4729, "progress", None, {"tag": "Dungeon"}),
    ("Blackrock Spire", 4866, "progress", None, {"tag": "Dungeon"}),
    ("Burning Steppes", 3823, "ready", None, {}), ("Burning Steppes", 4726, "ready", None, {}),
    ("Burning Steppes", 3824, "progress", None, {"goals": [["Gor'tesh's Head", 0, 1]]}),
    ("Burning Steppes", 4283, "progress", None, {"goals": [["Blackrock Battlemaster slain", 12, 50]]}),
    ("Dire Maul", 7488, "progress", None, {"tag": "Dungeon"}),
    ("Dire Maul", 7441, "progress", None, {"tag": "Dungeon"}),
    ("Felwood", 4441, "ready", None, {}), ("Felwood", 5156, "ready", None, {}),
    ("Felwood", 4101, "progress", None, {"goals": [["Cenarion Beacon used", 2, 6]]}),
    ("Feralas", 7725, "progress", None, {}),
    ("Ironforge", 3701, "ready", None, {}), ("Ironforge", 7805, "progress", None, {"goals": [["Runecloth", 20, 60]]}),
    ("Searing Gorge", 3566, "progress", None, {}),
    ("Tanaris", 2741, "ready", None, {}),
    ("Un'Goro Crater", 4284, "ready", None, {}), ("Un'Goro Crater", 3881, "progress", None, {}),
    ("Winterspring", 4842, "ready", None, {}), ("Winterspring", 5082, "progress", None, {"goals": [["Winterfall Shaman slain", 4, 8]]}),
    ("Zul'Farrak", 96770, "progress", None, {"tag": "Dungeon"}),
]
extra_named = [("Crafting", "Craftsman's Writ: Free Action Potion", 60, "progress", {}),
               ("The Shaper's Terrace", "Digestible Research", 60, "progress", {})]


def shown_xp(level, base):
    """Classic grey-quest reduction, rounded like the game shows it."""
    if not base:
        return None
    diff = PLAYER["level"] - level
    f = 1 if diff <= 5 else {6: .8, 7: .6, 8: .4, 9: .2}.get(diff, .1)
    v = base * f
    step = 10 if v < 1000 else 50
    return int(round(v / step) * step)


quests = []
qid_by_name = {}


def add(zone, qid, state, xp, extra, is_sample):
    info = dbq(qid)
    name = db.names[qid]
    level = info["level"]
    q = {"id": qid, "zone": zone, "title": name, "level": level, "state": state,
         "xp": xp if xp is not None else shown_xp(level, info["dbxp"]),
         "obj": info["obj"], "start": info["start"], "end": info["end"], "req": info["req"],
         "sample": is_sample}
    q.update(extra)
    ch = chain_rows(qid)
    if ch:
        q["chain"] = ch
    quests.append(q)


for z, qid, st, xp, ex in known:
    add(z, qid, st, xp, ex, False)
for z, qid, st, xp, ex in sample:
    add(z, qid, st, xp, ex, True)
for z, title, lvl, st, ex in extra_named:
    hit = next((i for i, n in db.names.items() if n == title), None)
    if hit:
        add(z, hit, st, None, ex, True)

zones = sorted({q["zone"] for q in quests})
ready = [q for q in quests if q["state"] == "ready"]
print("quests", len(quests), "ready", len(ready), "ready xp", sum(q["xp"] or 0 for q in ready))
print("chains:", [(q["title"], len(q["chain"]["rows"])) for q in quests if q.get("chain")])
payload = {"player": PLAYER, "zones": zones, "quests": quests, "maxQuests": 40}
with open(OUT, "w", encoding="utf-8") as fh:
    fh.write("// Generated by gen_data.py: real quests from the user's snips + QuestieDB; sample: true marks fill.\n")
    fh.write("window.CQL = ")
    json.dump(payload, fh, ensure_ascii=False, separators=(",", ":"))
    fh.write(";\n")
