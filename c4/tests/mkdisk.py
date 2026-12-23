# mkdisk.py FROM TO PROGRAM: TO is FROM's C4IX disk, file by file as links
# (refreshed if it is there already), with PROGRAM on it as /bin/ztest
import os, re, sys
src, dst, prog = sys.argv[1:]

def put(path, data):                    # a new file in the old one's place: never through a link
    with open(path + '.new', 'wb') as f:
        f.write(data)
    os.replace(path + '.new', path)

for d, _, files in os.walk(src):
    t = os.path.join(dst, os.path.relpath(d, src))
    os.makedirs(t, exist_ok=True)
    for f in files:
        a, b = os.path.join(d, f), os.path.join(t, f)
        if os.path.exists(b) and os.path.samefile(a, b):
            continue
        os.link(a, b + '.new')
        os.replace(b + '.new', b)

data = open(prog, 'rb').read()
put(dst + '/x-ztest', data)
m = open(src + '/c4ix.vfs.txt').read()
k = re.search(r'(?m)^(\s*)[a-z0-9]+: c4ix-[a-z0-9.-]+\.c4r\n', m)
put(dst + '/c4ix.vfs.txt', m.replace(k[0], k[0] + k[1] + 'ztest: x-ztest\n', 1).encode())
z = open(src + '/c4ix.sizes').read()
put(dst + '/c4ix.sizes', (z + '%d x-ztest\n' % len(data)).encode())
