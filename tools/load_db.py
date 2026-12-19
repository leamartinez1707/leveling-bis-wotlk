#!/usr/bin/env python3
"""Carga tablas elegidas de AzerothCore (volcados MySQL + updates) en SQLite.

Uso: python3 -I load_db.py <carpeta db_world base> <carpeta updates db_world> <salida.sqlite>
"""
import os
import re
import sqlite3
import sys

WANTED = {
    "item_template", "quest_template", "quest_template_addon", "creature_template",
    "creature_loot_template", "reference_loot_template", "npc_vendor", "creature",
    "creature_queststarter", "creature_template_locale", "quest_template_locale",
    "areatable_dbc", "item_template_locale",
}

TOKEN = re.compile(r"'(?:[^'\\]|\\.|'')*'|--[^\n]*|/\*.*?\*/|;", re.S)
ESC = {"0": "\0", "n": "\n", "r": "\r", "t": "\t", "b": "\b", "Z": "\x1a"}


def unescape(lit):
    """Literal MySQL entre comillas simples -> literal SQLite."""
    body = lit[1:-1]
    out = []
    i = 0
    n = len(body)
    while i < n:
        c = body[i]
        if c == "\\" and i + 1 < n:
            d = body[i + 1]
            out.append(ESC.get(d, d))
            i += 2
        elif c == "'" and i + 1 < n and body[i + 1] == "'":
            out.append("'")
            i += 2
        else:
            out.append(c)
            i += 1
    return "'" + "".join(out).replace("'", "''") + "'"


def statements(text):
    """Genera sentencias SQL ya convertidas (strings re-escapadas, sin comentarios)."""
    parts = []
    last = 0
    for m in TOKEN.finditer(text):
        tok = m.group(0)
        parts.append(text[last:m.start()])
        last = m.end()
        if tok == ";":
            stmt = "".join(parts).strip()
            parts = []
            if stmt:
                yield stmt
        elif tok[0] == "'":
            parts.append(unescape(tok))
        elif tok.startswith("/*!") or tok.startswith("--") or tok.startswith("/*"):
            pass
    tail = ("".join(parts) + text[last:]).strip()
    if tail:
        yield tail


VERB = re.compile(
    r"^\s*(?:INSERT\s+(?:IGNORE\s+)?INTO|REPLACE\s+INTO|UPDATE|DELETE\s+FROM|CREATE\s+TABLE(?:\s+IF\s+NOT\s+EXISTS)?)\s+`?(\w+)`?",
    re.I,
)
COLDEF = re.compile(r"^\s*`(\w+)`\s+(\w+)(.*)$")
DEFAULT = re.compile(r"DEFAULT\s+('(?:[^']|'')*'|NULL|-?[\d.]+)", re.I)
PK = re.compile(r"PRIMARY KEY\s*\(([^)]*)\)", re.I)


def make_create(stmt, table):
    cols = []
    pk = None
    for line in stmt.splitlines():
        m = COLDEF.match(line)
        if m:
            name, typ, rest = m.groups()
            d = DEFAULT.search(rest)
            dflt = ""
            if d:
                v = d.group(1)
                dflt = " DEFAULT " + v
            elif "NOT NULL" in rest.upper():
                dflt = " DEFAULT 0" if typ.lower() not in ("char", "varchar", "text", "tinytext", "mediumtext", "longtext") else " DEFAULT ''"
            cols.append(f'"{name}"{dflt}')
            continue
        p = PK.search(line)
        if p:
            pk = [c.strip().strip("`") for c in p.group(1).split(",")]
            pk = [re.sub(r"\(\d+\)$", "", c).strip("`") for c in pk]
    sql = f'CREATE TABLE "{table}" (' + ", ".join(cols)
    if pk:
        sql += ", PRIMARY KEY (" + ", ".join(f'"{c}"' for c in pk) + ")"
    return sql + ")"


def clean_sql(stmt):
    stmt = stmt.replace("`", '"')
    return stmt


def main(base_dir, upd_dir, out):
    if os.path.exists(out):
        os.remove(out)
    db = sqlite3.connect(out)
    db.execute("PRAGMA journal_mode=OFF")
    db.execute("PRAGMA synchronous=OFF")
    # base
    for table in sorted(WANTED):
        path = os.path.join(base_dir, table + ".sql")
        if not os.path.exists(path):
            print("falta", path)
            continue
        with open(path, encoding="utf-8", errors="replace") as f:
            text = f.read()
        n = 0
        for st in statements(text):
            m = VERB.match(st)
            if not m or m.group(1) != table:
                continue
            if st.upper().startswith("CREATE"):
                db.execute(make_create(st, table))
            else:
                db.execute(clean_sql(st))
                n += 1
        db.commit()
        print(f"base {table}: {n} sentencias")
    # updates
    files = sorted(f for f in os.listdir(upd_dir) if f.endswith(".sql"))
    ok = bad = skipped = 0
    bad_by_table = {}
    for fn in files:
        with open(os.path.join(upd_dir, fn), encoding="utf-8", errors="replace") as f:
            text = f.read()
        for st in statements(text):
            m = VERB.match(st)
            if not m or m.group(1) not in WANTED:
                skipped += 1
                continue
            try:
                db.execute(clean_sql(st))
                ok += 1
            except sqlite3.Error as e:
                bad += 1
                bad_by_table.setdefault(m.group(1), []).append((fn, str(e), st[:160]))
    db.commit()
    print(f"updates: {len(files)} archivos, ok={ok}, fallidas={bad}, ignoradas={skipped}")
    for t, lst in bad_by_table.items():
        print(f"  fallidas en {t}: {len(lst)}")
        for fn, e, s in lst[:3]:
            print("    ", fn, e, "|", s.replace("\n", " "))
    db.close()


if __name__ == "__main__":
    main(*sys.argv[1:4])
