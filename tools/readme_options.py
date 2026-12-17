#!/usr/bin/env python3
"""readme_options.py: the README's options tables, from the built menu (out/tree: MENUDEF, CVARINFO, tooltip texts), put
between <!-- GEN:options --> and <!-- /GEN:options --> in README.md. Run after tools/build.py, from the repo root."""
import os, re, glob, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = os.path.join(ROOT, 'out', 'tree')
md = open(glob.glob(os.path.join(T, 'MENUDEF.*'))[0]).read()
cv = open(glob.glob(os.path.join(T, 'CVARINFO.*'))[0]).read()
tipsrc = open(os.path.join(ROOT, 'tools', 'build.py')).read()
defaults = {m.group(2): m.group(3).strip() for m in re.finditer(r'(user|server|nosave)\s+\w+\s+(\w+)\s*=\s*([^;]+);', cv)}
values = {m.group(1): dict((v.strip(), n.strip()) for v, n in re.findall(r'^\s*([-\d.]+)\s*,\s*"([^"]*)"', m.group(2), re.M))
          for m in re.finditer(r'OptionValue\s+"(\w+)"\s*\{(.*?)\}', md, re.S)}
tips = {}
for m in re.finditer(r"row\('((?:[^'\\]|\\.)*)',\s*'(?:Option|Slider|Submenu)\s+\"([^\"]+)\"", tipsrc):
    tips[m.group(2)] = m.group(1).replace("\\'", "'")
out = []
pages = {m.group(1): m.group(2) for m in re.finditer(r'OptionMenu\s+"(\w+)"\s*\{(.*?)\n\}', md, re.S)}
titles = {n: (re.search(r'Title\s+"([^"]+)"', b) or [None, n])[1] for n, b in pages.items()}
for name, body in pages.items():
    rows = re.findall(r'^\s*(?:StaticText\s+"([^"]*)",\s*1|(Option|Slider)\s+"([^"]+)"\s*,\s*"(\w+)"(?:\s*,\s*"(\w+)")?(?:\s*,\s*([-\d.]+)\s*,\s*([-\d.]+))?)', body, re.M)
    rows = [r for r in rows if r[0] or r[1]]
    if not any(r[1] for r in rows): continue
    t = ' '.join({'VR': 'VR', 'RSQ': 'RSQ', 'AND': 'and', 'OF': 'of'}.get(w, w.capitalize()) for w in titles[name].split())
    out.append('**%s**\n\n| Option | Default | What it does |\n|---|---|---|' % t)
    for head, kind, label, cvar, vals, lo, hi in rows:
        if head: out.append('| **%s** | | |' % head); continue
        d = defaults.get(cvar, '')
        if kind == 'Option':
            v = values.get(vals, {}); d = {'true': 'On', 'false': 'Off', '1': 'On', '0': 'Off'}.get(d, d) if vals in ('OnOff', 'YesNo') else v.get(d, d)
        elif lo: d = '%s (%s to %s)' % (d, lo, hi)
        tip = tips.get(label, '')
        if not tip and cvar.startswith('rsq_dual_'): tip = 'Lets you hold %s %s in each hand.' % ('an' if label[0] in 'AEIOU' else 'a', label)
        if d == '' and cvar.startswith('vr_'): d = 'QuestZDoom\'s own setting'
        out.append('| %s | %s | %s |' % (label, d, tip))
    out.append('')
r = open(os.path.join(ROOT, 'README.md')).read()
new = '<!-- GEN:options -->\n' + '\n'.join(out) + '<!-- /GEN:options -->'
r = re.sub(r'<!-- GEN:options -->.*?<!-- /GEN:options -->', lambda m: new, r, flags=re.S)
open(os.path.join(ROOT, 'README.md'), 'w').write(r)
print('options: %d rows' % sum(1 for l in out if l.startswith('| ') and not l.startswith('| **')))
