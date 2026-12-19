import struct, sys, json
path = sys.argv[1]
raw = open(path, 'rb').read()
magic, nrec, nfld, recsize, strsize = struct.unpack('<4sIIII', raw[:20])
print("magic:", magic, "registros:", nrec, "campos:", nfld, "tamaño:", recsize, "bloque de texto:", strsize)
assert magic == b'WDBC', "no es un DBC"
body = raw[20:20 + nrec * recsize]
strs = raw[20 + nrec * recsize:]
def s(off):
    e = strs.index(b'\0', off)
    return strs[off:e].decode('utf-8', 'replace')
rows = []
for i in range(nrec):
    r = body[i * recsize:(i + 1) * recsize]
    ID, mapID, areaID, nameOff = struct.unpack('<IIII', r[:16])
    ll, lr, lt, lb = struct.unpack('<ffff', r[16:32])
    rows.append(dict(id=ID, map=mapID, area=areaID, name=s(nameOff), ll=ll, lr=lr, lt=lt, lb=lb))
json.dump(rows, open('/home/claude/dbcwork/wma.json', 'w'))
print("filas leidas:", len(rows))
print("\n=== continentes (areaID 0) ===")
for r in rows:
    if r['area'] == 0 and r['map'] in (0, 1, 530, 571):
        print(f"  map {r['map']:3d} {r['name']:14s} LocLeft={r['ll']:10.2f} LocRight={r['lr']:10.2f} "
              f"LocTop={r['lt']:10.2f} LocBottom={r['lb']:10.2f}  ancho={r['ll']-r['lr']:.1f} alto={r['lt']-r['lb']:.1f}")
