"""Writes the offline test fixtures (PLAN.md 6.2, chain and layout suites). Not installed with the add-on.

    python tools/make_chain_fixtures.py [QuestieDB folder]

- tests/fixtures/chains.lua: the QuestieDB graph for every chained quest in the approved data.js: each quest the
  chain walk reaches, with the raw fields our Lua reads (name, questLevel, requiredLevel, requiredRaces,
  preQuestSingle, preQuestGroup, parentQuest, nextQuestInChain, childQuests, startedBy, finishedBy, objectivesText,
  zoneOrSort), their NPCs (name, zoneID, the first spawn per zone), the objects of steps with no NPC giver or turn-in
  (the same fields: Logic.FirstPlace falls back to them), zone names and Questie's quest XP. Read with the mock's own
  tools/reference/questdb.py from the installed QuestieDB, read only.
- tests/fixtures/mockdata.lua: data.js as a Lua table (the expected chain rows, the quests, zones and player).
"""
import json
import os
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
QDIR = sys.argv[1] if len(sys.argv) > 1 else r"D:\World of Warcraft\_forever_\Interface\AddOns\QuestieDB"
DATA = os.path.normpath(os.path.join(ROOT, "..", "Clean Quest Log - Mockup", "data.js"))

sys.argv = [sys.argv[0], QDIR, os.devnull]
sys.path.insert(0, os.path.join(TOOLS, "reference"))
import questdb as db  # noqa: E402  (reads the store at import, as gen_data.py does)


LUA_KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local",
                "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"}


def lua(v, ind=""):
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(float(v))
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        return "{" + ", ".join(lua(x, ind) for x in v) + "}"
    if isinstance(v, dict):
        items = []
        for k, x in v.items():
            if isinstance(k, int):
                key = "[%d]" % k
            elif isinstance(k, str) and k.isidentifier() and k not in LUA_KEYWORDS:
                key = k
            else:
                key = "[%s]" % json.dumps(k, ensure_ascii=False)
            items.append("%s = %s" % (key, lua(x, ind + " ")))
        return "{" + ", ".join(items) + "}"
    raise TypeError(type(v))


def id_list(value):
    """A Questie id field as a Lua array, in the order questdb.ids() reads it."""
    return db.ids(value)


def as_lists(value):
    """startedBy / finishedBy: {npcs, objects, items} as arrays of ids."""
    if value is None:
        return None
    return [id_list(db.slot(value, n)) for n in (1, 2, 3)]


def main():
    text = open(DATA, encoding="utf-8").read()
    data = json.loads(text[text.index("{"):text.rindex("}") + 1])
    chained = [q["id"] for q in data["quests"] if q.get("chain")]
    nodes = set()
    for qid in chained:
        for s in db.chain(qid):
            nodes.add(s["id"])
    quests, npcs, objects, zones = {}, {}, {}, {}

    def zone(zid):
        if isinstance(zid, int) and zid in db.zones:
            zones[zid] = db.zones[zid]

    def npc(nid):
        if nid in npcs:
            return
        r = db.row("Npc", nid) or {}
        spawns = db.field("Npc", nid, 7)
        first = {}
        if isinstance(spawns, dict):
            for zid, pts in spawns.items():  # CBOR map order, which questdb.npc() falls back to
                if pts:
                    first[zid] = [[float(pts[0][0]), float(pts[0][1])]]  # Questie shape: a list of points
                    zone(zid)
        npcs[nid] = {"name": r.get(1), "zoneID": r.get(9), "spawns": first,
                     "spawnOrder": [z for z in first]}

    def obj(oid):  # Object fields: 1 name, 4 spawns, 5 zoneID
        if oid in objects:
            return
        r = db.row("Object", oid) or {}
        spawns = db.field("Object", oid, 4)
        first = {}
        if isinstance(spawns, dict):
            for zid, pts in spawns.items():
                if pts:
                    first[zid] = [[float(pts[0][0]), float(pts[0][1])]]
                    zone(zid)
        objects[oid] = {"name": r.get(1), "zoneID": r.get(5), "spawns": first}

    for qid in sorted(nodes):
        r = db.row("Quest", qid)
        if not r:
            continue
        started, finished = db.field("Quest", qid, 2), db.field("Quest", qid, 3)
        rec = {
            "name": r.get(1), "requiredLevel": r.get(4), "questLevel": r.get(5), "requiredRaces": r.get(6),
            "zoneOrSort": r.get(17), "nextQuestInChain": r.get(22) if isinstance(r.get(22), int) else None,
            "parentQuest": r.get(25) if isinstance(r.get(25), int) else None,
            "preQuestSingle": id_list(db.field("Quest", qid, 13)),
            "preQuestGroup": id_list(db.field("Quest", qid, 12)),
            "childQuests": id_list(db.field("Quest", qid, 14)),
            "startedBy": as_lists(started), "finishedBy": as_lists(finished),
            "objectivesText": db.field("Quest", qid, 8),
            "xp": db.xp.get(qid, (None, None))[1],
        }
        zone(rec["zoneOrSort"])
        for by in (rec["startedBy"], rec["finishedBy"]):
            by = by or [[], [], []]
            for nid in by[0][:1]:
                npc(nid)
            if not by[0]:  # Logic.FirstPlace falls back to the first object
                for oid in by[1][:1]:
                    obj(oid)
        quests[qid] = rec

    out = os.path.join(ROOT, "tests", "fixtures")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "chains.lua"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("-- Generated by tools/make_chain_fixtures.py from the installed QuestieDB (read only). Do not edit.\n")
        fh.write("return {\n quests = {\n")
        for qid in sorted(quests):
            fh.write("  [%d] = %s,\n" % (qid, lua(quests[qid])))
        fh.write(" },\n npcs = {\n")
        for nid in sorted(npcs):
            fh.write("  [%d] = %s,\n" % (nid, lua(npcs[nid])))
        fh.write(" },\n objects = {\n")
        for oid in sorted(objects):
            fh.write("  [%d] = %s,\n" % (oid, lua(objects[oid])))
        fh.write(" },\n zones = %s,\n chained = %s,\n}\n" % (lua(dict(sorted(zones.items()))), lua(chained)))
    with open(os.path.join(out, "mockdata.lua"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("-- Generated by tools/make_chain_fixtures.py from the approved mock's data.js. Do not edit.\n")
        fh.write("return {\n player = %s,\n maxQuests = %d,\n zones = %s,\n quests = {\n"
                 % (lua(data["player"]), data["maxQuests"], lua(data["zones"])))
        for q in data["quests"]:
            fh.write("  %s,\n" % lua(q))
        fh.write(" },\n}\n")
    print("chained quests:", len(chained), "graph quests:", len(quests), "npcs:", len(npcs), "objects:", len(objects),
          "zones:", len(zones))


if __name__ == "__main__":
    main()
