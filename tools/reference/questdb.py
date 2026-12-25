"""Offline reader for QuestieDB's baked TOC store (WoW Forever build).

Usage: python questdb.py <QuestieDB folder> <out.json> "Quest Name" ["Quest Name" ...]

Decodes quest/NPC rows (base64 CBOR in '## X-...' TOC metadata lines), then builds each
named quest's chain the same way Kerzo Classic Quest Log does (puenteQuestie.lua):
predecessors from preQuestSingle / preQuestGroup / parentQuest, successors from
nextQuestInChain / childQuests, longest-path step numbers via a topological sort.
"""
import base64
import json
import os
import re
import struct
import sys

QDIR, OUT = sys.argv[1], sys.argv[2]
WANTED = sys.argv[3:]

store = {}
with open(os.path.join(QDIR, "QuestieDB_Forever.toc"), encoding="utf-8", errors="replace") as fh:
    for line in fh:
        if line.startswith("## X-"):
            key, _, val = line[3:].partition(":")
            store[key.strip()] = val.strip()


def stored(key):
    val = store.get(key)
    if val is None:
        return None
    m = re.match(r"^~(\d+)~$", val)
    if m:
        return "".join(store["%s-%d" % (key, i)] for i in range(1, int(m.group(1)) + 1))
    return val


def cbor(data):
    pos = 0

    def arg(info):
        nonlocal pos
        if info < 24:
            return info
        size = {24: 1, 25: 2, 26: 4, 27: 8}[info]
        v = int.from_bytes(data[pos:pos + size], "big")
        pos += size
        return v

    def item():
        nonlocal pos
        b = data[pos]
        pos += 1
        major, info = b >> 5, b & 31
        if major == 0:
            return arg(info)
        if major == 1:
            return -1 - arg(info)
        if major in (2, 3):
            n = arg(info)
            raw = data[pos:pos + n]
            pos += n
            return raw.decode("utf-8", "replace")  # Lua strings arrive as CBOR byte strings
        if major == 4:
            return [item() for _ in range(arg(info))]
        if major == 5:
            out = {}
            for _ in range(arg(info)):
                k = item()
                out[k] = item()
            return out
        if major == 6:
            arg(info)
            return item()
        if info == 20:
            return False
        if info == 21:
            return True
        if info in (22, 23):
            return None
        if info == 25:
            v = struct.unpack(">e", data[pos:pos + 2])[0]
            pos += 2
            return v
        if info == 26:
            v = struct.unpack(">f", data[pos:pos + 4])[0]
            pos += 4
            return v
        if info == 27:
            v = struct.unpack(">d", data[pos:pos + 8])[0]
            pos += 8
            return v
        raise ValueError("cbor simple %d" % info)

    return item()


def row(kind, eid):
    """A row's fields by number, however QuestieDB packed it: as a map, or, with no gaps, as a list."""
    val = stored("X-%s-%d-S" % (kind, eid))
    r = cbor(base64.b64decode(val)) if val else None
    return dict(enumerate(r, 1)) if isinstance(r, list) else r


def field(kind, eid, idx):
    val = stored("X-%s-%d-%d" % (kind, eid, idx))
    return cbor(base64.b64decode(val)) if val else None


def ids(value):
    """Kerzo's extraerListaIdsQuest: a number or a list of numbers -> list of positive ids."""
    if isinstance(value, int):
        return [value] if value > 0 else []
    if isinstance(value, list):
        return [v for v in value if isinstance(v, int) and v > 0]
    if isinstance(value, dict):
        return [v for _, v in sorted(value.items()) if isinstance(v, int) and v > 0]
    return []


def slot(value, n):
    """Lua-style value[n] for a CBOR array (1-based) or a sparse map."""
    if isinstance(value, list):
        return value[n - 1] if len(value) >= n else None
    if isinstance(value, dict):
        return value.get(n)
    return None


# Zone names from the enum (NAME_LIKE_THIS = id).
zones = {}
with open(os.path.join(QDIR, "src", "corrections", "enum", "zones.lua"), encoding="utf-8") as fh:
    for m in re.finditer(r"^\s*([A-Z0-9_]+)\s*=\s*(-?\d+),", fh.read(), re.M):
        zones.setdefault(int(m.group(2)), m.group(1).replace("_", " ").title().replace("'S", "'s"))

xp = {}
with open(os.path.join(QDIR, "support", "Forever", "QuestXP", "xpDB-classic.lua"), encoding="utf-8") as fh:
    for m in re.finditer(r"\[(\d+)\]\s*=\s*\{(\d+),\s*(\d+)\}", fh.read()):
        xp[int(m.group(1))] = (int(m.group(2)), int(m.group(3)))

quest_ids = sorted({int(m.group(1)) for k in store for m in [re.match(r"X-Quest-(\d+)-S$", k)] if m})
names = {}
for qid in quest_ids:
    r = row("Quest", qid)
    if r and isinstance(r.get(1), str):
        names[qid] = r[1]


def npc(nid):
    r = row("Npc", nid) or {}
    spawns = field("Npc", nid, 7)
    zone_id = r.get(9)
    where = None
    if isinstance(spawns, dict) and spawns:
        zid = zone_id if zone_id in spawns else next(iter(spawns))
        pts = spawns[zid]
        if pts:
            x, y = pts[0][0], pts[0][1]
            where = {"zoneId": zid, "zone": zones.get(zid, "#%s" % zid), "x": round(x, 1), "y": round(y, 1)}
    return {"id": nid, "name": r.get(1), "sub": r.get(14), "where": where}


def quest(qid):
    r = row("Quest", qid) or {}
    started = field("Quest", qid, 2)
    finished = field("Quest", qid, 3)
    giver = ids(slot(started, 1))
    ender = ids(slot(finished, 1))
    zone = r.get(17)
    return {
        "id": qid,
        "name": r.get(1),
        "level": r.get(5),
        "reqLevel": r.get(4),
        "zone": zones.get(zone, zone),
        "xp": xp.get(qid, (None, None))[1],
        "objectives": field("Quest", qid, 8),
        "startNpc": npc(giver[0]) if giver else None,
        "startObject": ids(slot(started, 2))[:1],
        "startItem": ids(slot(started, 3))[:1],
        "endNpc": npc(ender[0]) if ender else None,
        "pre": ids(field("Quest", qid, 13)) + ids(field("Quest", qid, 12)) + ids(r.get(25)),
        "next": ids(r.get(22)) + ids(field("Quest", qid, 14)),
        "races": r.get(6),
    }


def chain(qid, limit=150):
    """Mirror of Kerzo's ObtenerCadenaCompletaMision (minus the completed-quest fallback)."""
    seen, queue, nodes, edges = {qid}, [qid], [], {}
    while queue and len(nodes) < limit:
        cur = queue.pop(0)
        nodes.append(cur)
        q = quest(cur)
        for p in q["pre"]:
            edges.setdefault(p, set()).add(cur)
            if p not in seen:
                seen.add(p)
                queue.append(p)
        for n in q["next"]:
            edges.setdefault(cur, set()).add(n)
            if n not in seen:
                seen.add(n)
                queue.append(n)
    indeg = {n: 0 for n in nodes}
    for a, outs in edges.items():
        if a in indeg:
            for b in outs:
                if b in indeg:
                    indeg[b] += 1
    step = {n: 1 for n in nodes if indeg[n] == 0}
    topo = [n for n in nodes if indeg[n] == 0]
    while topo:
        u = topo.pop(0)
        for v in edges.get(u, ()):
            if v in indeg:
                step[v] = max(step.get(v, 0), step[u] + 1)
                indeg[v] -= 1
                if indeg[v] == 0:
                    topo.append(v)
    out = []
    for n in nodes:
        q = quest(n)
        out.append({"step": step.get(n), **q})
    out.sort(key=lambda s: (s["step"] or 999, s["id"]))
    return out


result = {}
for want in WANTED:
    hits = [qid for qid, nm in names.items() if nm.lower() == want.lower()]
    result[want] = [{"quest": quest(h), "chain": chain(h)} for h in hits]

with open(OUT, "w", encoding="utf-8") as fh:
    json.dump(result, fh, indent=1, ensure_ascii=False, default=str)
print("quests:", len(names), "zones:", len(zones), "xp rows:", len(xp))
for want, hits in result.items():
    print("%-36s -> %s" % (want, [(h["quest"]["id"], len(h["chain"])) for h in hits]))
