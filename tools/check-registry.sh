#!/usr/bin/env bash
# Registry gate: TODO13 is complete, coherent and consistent.
#
#   tools/check-registry.sh          # check; fails on any defect
#   tools/check-registry.sh --quiet  # one line on success
#   tools/check-registry.sh --soft   # V14 is reported, not enforced
#
# Checks: size budgets, registry schema and ids, section references,
# test references, the TODO12 capability/invariant/requirement inventory,
# reason codes, hardening and tamper vectors, and the test suite.
#
# This gate is red until the spec artifacts exist: a claimed row whose
# test artifact is missing under spec/ or tests/ is a failure, not a pass.
set -euo pipefail
cd "$(dirname "$0")/.."
exec python3 - "$@" <<'PY'
import json, re, sys, pathlib

root = pathlib.Path('.')
quiet = '--quiet' in sys.argv
soft = '--soft' in sys.argv
fails, warns = [], []

def check(cond, msg):
    if not cond:
        fails.append(msg)

def read(p):
    return (root / p).read_text(encoding='utf-8')

spec = read('TODO13.md')
proto = read('TODO13.protocol.md')
rows = [json.loads(l) for l in read('plan/registry.jsonl').splitlines() if l.strip()]

# 1. budgets
for path, cap in [('TODO13.md', 20480), ('TODO13.protocol.md', 8192)]:
    n = len(read(path).encode())
    check(n <= cap, f'{path}: {n} > {cap} bytes')
    if not quiet:
        print(f'  {path}: {n}/{cap} bytes')

# 2. schema and ids
KINDS = {'capability','invariant','requirement','reason','name','test','adapter','scene',
         'gate','open','vector','probe','milestone'}
FIELDS = {'id','kind','claim','rule','phase','test','milestone','status','tags'}
ids = [r['id'] for r in rows]
check(len(ids) == len(set(ids)), 'duplicate registry ids')
for r in rows:
    missing = FIELDS - set(r)
    check(not missing, f'{r.get("id")}: missing fields {sorted(missing)}')
    check(r.get('kind') in KINDS, f'{r.get("id")}: unknown kind {r.get("kind")}')
    check(r.get('status') in {'claimed','specified'},
          f'{r.get("id")}: unknown status {r.get("status")}')
    check(r.get('phase') in {'v1','v1.1','v1.2','v2','v3'},
          f'{r.get("id")}: unknown phase {r.get("phase")}')
    check((r.get('status') == 'claimed') == (r.get('phase') == 'v1'),
          f'{r.get("id")}: status and phase disagree')

# 3. section references resolve
spec_secs = set(re.findall(r'^## (\d+)\.', spec, re.M))
spec_rules = spec_secs | set(re.findall(r'\*\*§(\d+\.\d+) ', spec))
proto_secs = set(re.findall(r'^## (\d+)\.', proto, re.M))
for r in rows:
    rule = r['rule']
    ok = False
    m = re.fullmatch(r'§(\d+(?:\.\d+)?)', rule)
    if m: ok = m.group(1) in spec_rules
    m = re.fullmatch(r'P§(\d+)', rule)
    if m: ok = m.group(1) in proto_secs
    check(ok, f'{r["id"]}: unresolved rule reference {rule}')
for ref in set(re.findall(r'§(\d+(?:\.\d+)?)', re.sub(r'TODO12 §\d+', '', spec))):
    check(ref in spec_rules, f'TODO13.md: unresolved internal reference §{ref}')
for ref in set(re.findall(r'§(\d+(?:\.\d+)?)', proto)):
    check(ref.split('.')[0] in proto_secs or ref in spec_rules,
          f'TODO13.protocol.md: unresolved reference §{ref}')

# 4. test references resolve
tests = {r['id'][5:] for r in rows if r['kind'] == 'test'}
def resolves(t):
    return (not t) or t in tests or t.split('/')[0] in tests or t.split('/')[-1] in tests
for r in rows:
    check(resolves(r['test']), f'{r["id"]}: unresolved test {r["test"]}')

# 5. TODO12 inventories
t12 = read('TODO12.md')
reg = {r['id']: r for r in rows}

sec = t12[t12.index('## 35.'):t12.index('## 36.')]
caps = []
for l in sec.splitlines():
    if not l.startswith('|') or '---' in l: continue
    c = [x.strip() for x in l.strip('|').split('|')]
    if c[0].startswith('Capability'): continue
    caps.append((c[0].strip('`').lower(), c[3].strip('`').split()[0]))
by_name = {r.get('name','').lower(): r for r in rows if r['kind'] == 'capability'}
for name, phase in caps:
    r = by_name.get(name)
    check(r is not None, f'capability missing from registry: {name}')
    if r: check(r['phase'] == phase, f'capability {name}: phase {r["phase"]} != {phase}')

sec = t12[t12.index('## 40. Requirements'):t12.index('## 41.')]
for l in sec.splitlines():
    if not l.startswith('| R-'): continue
    c = [x.strip() for x in l.strip('|').split('|')]
    rid, phase = c[0], c[3].strip('`')
    r = reg.get(rid)
    check(r is not None, f'requirement missing: {rid}')
    if r: check(r['phase'] == phase, f'requirement {rid}: phase {r["phase"]} != {phase}')

sec = t12[t12.index('### 4.3 Reasons'):t12.index('### 4.4')]
for code in re.findall(r'^\| `(\w+)` \|', sec, re.M):
    check('reason.' + code in reg, f'reason code missing: {code}')

sec = t12[t12.index('### 17.3 Hardening'):t12.index('### 17.4')]
for h in re.findall(r'^\| (H\d+) \|', sec, re.M):
    check('vec.' + h in reg, f'hardening vector missing: {h}')

sec = t12[t12.index('### 17.2 Tamper'):t12.index('### 17.3')]
tamper = [x for x in re.findall(r'^\| `([^`]+)` \|', sec, re.M)]
for name in tamper:
    check('vec.T.' + name.replace(' ', '-') in reg, f'tamper class missing: {name}')

sec = t12[t12.index('### 34.2 `core`'):t12.index('### 34.3')]
core = re.findall(r'^\| `([^`]+)` \|', sec, re.M)
ora = re.findall(r'`([\w-]+)`', re.search(r'`full-kinds`.*?`conflict-family`', t12, re.S).group(0))
infra = re.findall(r'`([\w-]+)`', re.search(r'`lift-stable`.*?`schema-drift`', t12, re.S).group(0))
for name in core + ora + infra:
    check('test.' + name in reg, f'test entry missing: {name}')

# 5b. every TODO12 name inventory is a registry row
def sec_of(a, b):
    i = t12.index(a); j = t12.index(b); return t12[i:j]
names = {}
names['verb.'] = (re.findall(r'`(\w+)`', re.search(r'Kept unchanged from the shipped CLI: (.*?)\.', sec_of('### 21.1 Verbs', '### 21.2')).group(1))
                  + re.findall(r'\| `sumo ([\w-]+)', sec_of('### 21.1 Verbs', '### 21.2')))
names['field.'] = re.findall(r'^\| `(\w+)` \|', sec_of('### 1.3 FactMeta', '### 1.4'), re.M)
names['builtin.'] = sum([re.findall(r'`?(\w+)\(', c[0])
                        for c in [x for x in (l.strip('|').split('|') for l in sec_of('## 10. Builtins', '### 10.1').splitlines()
                                              if l.startswith('|') and '---' not in l and not l.startswith('| Builtin'))
                                 ]], [])
names['node.'] = re.findall(r'^\| `(\w+)` \|', sec_of('### 14.2 Node kinds', '### 14.3'), re.M)
names['domain.'] = re.findall(r'`(sumo-[\w-]+)`', re.search(r'Domain tags, one per object kind: (.*?)\.', sec_of('### 7.2 Hashes', '### 7.3')).group(1))
names['class.'] = re.findall(r'`(\w+)`', re.search(r'\*\*Classes \(\d+\)\.\*\* (.*?)\n', sec_of('### 24.2 The frozen table', '### 24.3'), re.S).group(1))
names['relation.'] = re.findall(r'^\| `(\w+)` \|', sec_of('### 24.2 The frozen table', '### 24.3'), re.M)
names['partition.'] = re.findall(r'^\| `(\w+)` \|', sec_of('### 17.1 Partitions', '### 17.2'), re.M)
names['mode.'] = re.findall(r'^\| \*\*([SCFX])\*\*', sec_of('### 0.3 Profiles and modes', '### 0.4'), re.M)
ms = sec_of('### 0.3 Profiles and modes', '### 0.4')
names['profile.engine.'] = [v for v in re.findall(r'^\| `(\w+)`', ms, re.M) if v in ('core','full')]
names['profile.ontology.'] = [v for v in [x.split(' ')[0].strip('`') for x in re.findall(r'^\| (`[^`]+`)', ms, re.M)] if v in ('core-only','core+sumo')]
names['adapter.'] = [c[0].replace('`','').replace('/','-').strip().lower() for c in (l.strip('|').split('|') for l in sec_of('## 26. Adapter backlog', '## 27.').splitlines() if l.startswith('|') and '---' not in l) if c[0].strip().startswith('`')]
names['gate.'] = re.findall(r'^\d+\. `([\w-]+)`', sec_of('## 37. CI gates', '## 38.'), re.M)
names['exit.'] = re.findall(r'`(\d)` (?:clear|violation|unknown|CLI|bundle)', sec_of('### 4.4 Exit codes', '## 5.'))
names['status.cli.'] = [x for x in re.findall(r'^\| `(\w+)` \|', sec_of('### 4.2 Statuses', '### 4.3'), re.M)]
names['status.engine.'] = ['violation', 'clear', 'unknown']
names['quota.'] = re.findall(r'`([\w/]+)`', re.search(r'Per peer: (.*?)\.', sec_of('### 38.2 Quotas', '### 38.3')).group(1))
scenes = re.findall(r'^\d+\. \*\*(.+?)\*\*', sec_of('## 36. Scenes', '## 37.'), re.M)
check(len(scenes) == 7, f'scenes parsed {len(scenes)}')
opens = [m for m in re.findall(r'^- (.+)', sec_of('## 43. Open items', '## Appendix A'), re.M)]
check(len(opens) == 7, f'open items parsed {len(opens)}')
for pre, vals in names.items():
    for v in vals:
        check(pre + v in reg, f'name missing from registry: {pre}{v}')
if not quiet:
    print('  names: ' + ', '.join(f'{k.rstrip(".")}={len(v)}' for k, v in names.items()))

# 5c. viability: the vocabulary is typed and the kind list is closed
REQ_CLASSES = {r['id'][6:] for r in rows if r['id'].startswith('class.') and r.get('required')}
REQ_RELATIONS = {r['id'][9:] for r in rows if r['id'].startswith('relation.') and r.get('required')}
check(len(REQ_CLASSES) == 19, f'required classes: {len(REQ_CLASSES)} != 19')
check(len(REQ_RELATIONS) == 8, f'required relations: {len(REQ_RELATIONS)} != 8')
PRIM = {'num','sym','str','any','class','pred','args','grade'}
for r in rows:
    if r['id'].startswith('relation.'):
        check('arity' in r and 'domains' in r, f'{r["id"]}: no arity/domains')
        if r.get('schema'): continue
        for tok in re.findall(r'[A-Za-z_]+', r.get('domains','')):
            check(tok in PRIM or tok in REQ_CLASSES, f'{r["id"]}: domain token {tok}')
edges = [r['id'] for r in rows if r['id'].startswith('edge.')]
check(len(edges) == 4, f'subclass edges: {len(edges)} != 4')
for e in edges:
    a, b = e[5:].split('-')
    check(a in REQ_CLASSES and b in REQ_CLASSES, f'{e}: endpoint not required')
for r in rows:
    if r['id'].startswith('builtin.'):
        check('arity' in r and 'result' in r, f'{r["id"]}: no arity/result')
m = re.search(r'`kind ∈ \{([^}]+)\}`', spec)
check(bool(m), 'TODO13.md: no kind list')
if m:
    spec_kinds = {x.strip() for x in m.group(1).split(',')}
    check(spec_kinds == KINDS, f'kind list drift: spec only {sorted(spec_kinds - KINDS)}, registry only {sorted(KINDS - spec_kinds)}')

# 5d. every verb the repository ships has a row
shipped = re.findall(r'^  ([a-z][a-z-]+)\)$', read('bin/sumo'), re.M)
check(len(shipped) >= 20, f'bin/sumo verbs parsed: {len(shipped)}')
for v in shipped:
    check('verb.' + v in reg, f'shipped verb missing from registry: {v}')
if not quiet:
    print(f'  shipped verbs: {len(shipped)}')

# 6. claimed rows must have a present vector; red until M0
claimed = [r for r in rows if r['status'] == 'claimed']
present = 0
for r in claimed:
    cand = list((root / 'spec/vectors').glob('**/' + r['id'].split('.')[-1] + '.json')) if (root/'spec/vectors').exists() else []
    if cand: present += 1
if not quiet:
    print(f'  registry: {len(rows)} rows, {len(claimed)} claimed, '
          f'{present} with a vector artifact')
if not soft:
    check(present == len(claimed), f'V14: {len(claimed) - present} claimed rows have no vector artifact')

if fails:
    print('FAIL: ' + str(len(fails)) + ' defect(s)')
    for f in fails[:40]:
        print('  - ' + f)
    sys.exit(1)
if quiet:
    print('ok: registry, budgets and TODO12 inventory consistent')
PY
