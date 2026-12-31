import re, sys

def parse(path, label):
    lines = open(path, encoding='utf-8', errors='replace').read().splitlines()
    last = None
    res = {}
    for ln in lines:
        m = re.search(r'total has (-?\d+) \[cnt\]', ln)
        if m:
            last = m.group(1)
            continue
        m = re.search(r'\[Server\] COUNT_%s_(\S+)$' % label, ln)
        if m:
            res[m.group(1)] = last
    return res

if __name__ == '__main__':
    r = parse(sys.argv[1], sys.argv[2])
    for k, v in r.items():
        print("%-30s %s" % (k, v))
