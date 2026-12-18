import json, struct, sys, re
for f in sys.argv[1:]:
    d = open(f, 'rb').read()
    L = struct.unpack('<I', d[12:16])[0]
    j = json.loads(d[20:20 + L])
    for n in j['nodes']:
        n['name'] = re.sub(r'\.\d{3}$', '', n['name'])
    for m in j.get('meshes', []):
        m['name'] = re.sub(r'\.\d{3}$', '', m['name'])
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * ((4 - len(js) % 4) % 4)
    resto = d[20 + L:]
    corpo = struct.pack('<I', len(js)) + b'JSON' + js + resto
    open(f, 'wb').write(d[:8] + struct.pack('<I', 12 + len(corpo)) + corpo)
