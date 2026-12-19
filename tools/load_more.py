#!/usr/bin/env python3
"""Carga incremental de tablas nuevas en ac.sqlite, sin rehacer todo."""
import os, sys, sqlite3, importlib.util

spec = importlib.util.spec_from_file_location("ld", "/home/claude/lbis-build/load_db.py")
ld = importlib.util.module_from_spec(spec)
sys.modules["ld"] = ld
try:
    spec.loader.exec_module(ld)
except SystemExit:
    pass

BASE = "/home/claude/ac-data/src/data/sql/base/db_world"
UPD = "/home/claude/ac-data/src/data/sql/updates/db_world"
OUT = "/home/claude/lbis-build/ac.sqlite"

NEW = sys.argv[1:] or [
    "gameobject_loot_template", "gameobject_template", "gameobject",
    "item_loot_template", "skinning_loot_template", "fishing_loot_template",
    "pickpocketing_loot_template", "spell_loot_template", "mail_loot_template",
]

db = sqlite3.connect(OUT)
db.execute("PRAGMA journal_mode=OFF")
db.execute("PRAGMA synchronous=OFF")

for table in NEW:
    path = os.path.join(BASE, table + ".sql")
    if not os.path.exists(path):
        print("falta", path)
        continue
    db.execute(f'DROP TABLE IF EXISTS "{table}"')
    with open(path, encoding="utf-8", errors="replace") as f:
        text = f.read()
    n = 0
    for st in ld.statements(text):
        m = ld.VERB.match(st)
        if not m or m.group(1) != table:
            continue
        if st.upper().startswith("CREATE"):
            db.execute(ld.make_create(st, table))
        else:
            db.execute(ld.clean_sql(st))
            n += 1
    db.commit()
    print(f"base {table}: {n} sentencias")

# parches
want = set(NEW)
ok = bad = 0
for fn in sorted(f for f in os.listdir(UPD) if f.endswith(".sql")):
    with open(os.path.join(UPD, fn), encoding="utf-8", errors="replace") as f:
        text = f.read()
    for st in ld.statements(text):
        m = ld.VERB.match(st)
        if not m or m.group(1) not in want:
            continue
        try:
            db.execute(ld.clean_sql(st))
            ok += 1
        except Exception:
            bad += 1
db.commit()
print(f"parches: {ok} aplicados, {bad} fallidos")
for t in NEW:
    try:
        print(f"  {t}: {db.execute(f'select count(*) from \"{t}\"').fetchone()[0]} filas")
    except Exception as e:
        print(f"  {t}: {e}")
