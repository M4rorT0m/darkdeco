#!/usr/bin/env python3
"""Corner test far city: writes cornertest/regions/far_city.gd from far_template.gd and scene 1's
SHAPES / RAMPS (regions/far_city.gd), with the pieces restructured into consistent solids."""
import json
import re

SRC = r'C:/code/darkdeco/regions/far_city.gd'
OUT = r'C:/code/darkdeco/cornertest/regions/far_city.gd'
src = open(SRC, encoding='utf-8').read()
blk = re.search(r'const SHAPES := \{\n(.*?)\n\}\n', src, re.S).group(1)
ramps_blk = re.search(r'(## Measured color ramps per piece.*?\n\}\n)', src, re.S).group(1)

OVR = {
    'F1_needle': {'o': 19.5},
    'F1_spire': {'o': 5},
    'FL_haze': {'px': [255, 106, 289, 106, 289, 330, 255, 330]},
    'A_needle': {'o': 5.7, 't': 0.6, 'px': [304.9, 19, 304.9, 10, 305.45, 5.5, 306.0, 10, 306.0, 19]},
    'A_crown': {'o': 4, 't': 4},
    'A_pinR': {'o': 2.3, 't': 0.8},
    'A_tier': {'o': 2, 't': 8},
    'A_shaft': {'t': 12},
    'LF1': {'t': 12, 'px': [270.3, 144, 278.6, 134, 290, 134, 290, 330, 270.3, 330]},
    'DB_bridge': {'d': 518.5, 't': 9, 'px': [240, 166.5, 329.6, 166.5, 329.6, 186, 240, 186]},
    'LB2': {'t': 10, 'px': [250, 186, 300, 186, 303, 187.5, 304.2, 190.5, 304.2, 330, 250, 330]},
    'LS_spire': {'o': 2.6, 't': 0.8},
    'DB2': {'t': 12},
    'B_body': {'t': 16},
    'D_slant': {'t': 14},
    'LS_body': {'t': 6, 'px': [283, 224, 292.0, 224, 292.0, 236.4, 294.8, 236.4, 294.8, 254.5, 303.7, 254.5, 303.7, 265,
                       314.2, 265, 314.2, 330, 252, 330, 252, 253.4, 280, 253.4, 280, 236.4, 283, 236.4]},
    'B_needle': {'o': 7.6, 't': 0.8},
    'B_spire': {'o': 3, 't': 10, 'px': [336.4, 80, 339.4, 80, 341.6, 84.5, 341.8, 95, 344.2, 97, 345.4, 115.4,
                                        330.4, 115.4, 331.4, 97, 333.4, 95, 333.8, 84.5]},
    'SB_bridge': {'d': 904, 't': 8, 'px': [340, 179, 412, 179, 412, 194.5, 340, 194.5]},
    'G_spire': {'o': 13},
    'G_crown': {'o': 8.5, 't': 11},
    'G_tower1': {'t': 28},
    'G_tower3': {'px': [375.5, 227.5, 392, 227.5, 392, 330, 375.5, 330]},
    'G_haze5': {'px': [391.5, 188, 396.8, 188, 396.8, 330, 391.5, 330]},
    'C_needle': {'o': 6.6, 't': 0.7},
    'C_spire': {'o': 3, 'px': [429, 66.8, 433.6, 66.8, 434.2, 72, 434.9, 76, 435.6, 80.4, 427.4, 80.4, 427.8, 76, 428.2, 72]},
    'C_core': {'px': [424, 79.6, 436.8, 79.6, 437.2, 100, 437, 132.5, 424.3, 132.5, 424, 100]},
    'D_spire': {'o': 5.6, 't': 0.8},
}
RENAME = {
    'A_rib4': ('A_pinM', {'d': 560, 'o': 2.3, 't': 0.8, 'px': [309.8, 46.2, 309.8, 40.6, 311, 40.6, 311, 46.2], 'color': '625a60'}),
    'R_top': ('R_far', {'d': 700, 't': 16, 'px': [615, 131.5, 628.5, 131.5, 628.5, 330, 615, 330], 'hg': 1}),
}
def _side():
    out = []
    for i, off in enumerate((9.0, 27.0, 45.0)):
        k = 420.0 / (420.0 + off)
        ul = 530 + (473.5 - 530) * k
        ur = 530 + (615 - 530) * k
        um = 530 + (607.4 - 530) * k
        out.append(('BT_sl%d' % i, {'d': 420, 'o': off, 't': 6, 'px': [round(ul - 1.0, 2), 60, round(ul + 0.7, 2), 60, round(ul + 0.7, 2), 330, round(ul - 1.0, 2), 330], 'ramp': 'BT_f_left'}))
        out.append(('BT_sr%d' % i, {'d': 420, 'o': off, 't': 6, 'px': [round(ur - 0.7, 2), 136, round(ur + 1.0, 2), 136, round(ur + 1.0, 2), 330, round(ur - 0.7, 2), 330], 'ramp': 'BT_f_r3'}))
        out.append(('BT_su%d' % i, {'d': 420, 'o': off, 't': 6, 'px': [round(um - 0.7, 2), 50, round(um + 1.0, 2), 50, round(um + 1.0, 2), 128.5, round(um - 0.7, 2), 128.5], 'ramp': 'BT_f_r3'}))
    return out


SIDE = _side()
ADD_AFTER = {
    'DB_bridge': ['\t# the tower the band runs into on its left (hidden behind the left building from scene 1)',
                  ('L0', {'d': 512, 't': 18, 'px': [236, 152, 262, 152, 262, 330, 236, 330], 'ramp': 'DB2'})],
    'SB_bridge': ['\t# the tower the sky bridge lands in, behind tower C (hidden from scene 1)',
                  ('CX', {'d': 902, 't': 24, 'px': [399, 160, 446, 160, 446, 330, 399, 330], 'ramp': 'B_body'})],
    'BT_body': ['\t# the big tower above the frame: setback crown tiers, spire and needle (never seen from scene 1)',
                ('BT_cr1', {'d': 420, 'o': 9, 't': 42, 'px': [505, -59.5, 505, -128, 569, -128, 569, -59.5], 'ramp': 'BT_f_dark'}),
                ('BT_cr2', {'d': 420, 'o': 17, 't': 26, 'px': [519, -127.5, 519, -186, 555, -186, 555, -127.5], 'ramp': 'BT_f_dark'}),
                ('BT_cr3', {'d': 420, 'o': 24, 't': 12, 'px': [530, -185.5, 531.5, -215, 533.5, -236, 540.5, -236, 542.5, -215, 544, -185.5], 'ramp': 'BT_f_dark'}),
                "\t# pilasters on the big tower's side walls (the front's rhythm continued; hidden from scene 1)",
                *SIDE,
                ('BT_needle', {'d': 420, 'o': 29.4, 't': 1.2, 'px': [535.6, -235, 535.6, -290, 537, -318, 538.4, -290, 538.4, -235], 'color': '472d30'})],
}


def fmt(name, d):
    parts = []
    for k, v in d.items():
        if k == 'px':
            nums = ', '.join(','.join(('%g' % x) for x in v[i:i + 2]) for i in range(0, len(v), 2))
            parts.append('"px": [%s]' % nums)
        else:
            parts.append('"%s": %s' % (k, json.dumps(v)))
    return '\t"%s": {%s},' % (name, ', '.join(parts))


out = []
for line in blk.split('\n'):
    m = re.match(r'\t"(\w+)": (\{.*\}),\s*$', line)
    if not m:
        out.append(line)
        continue
    name, d = m.group(1), json.loads(m.group(2))
    if name in RENAME:
        name, d = RENAME[name]
    if name in OVR:
        d.update(OVR[name])
        head = {k: d[k] for k in ['d', 'o', 't', 'px'] if k in d}
        head.update({k: v for k, v in d.items() if k not in ('d', 'o', 't', 'px')})
        d = head
    out.append(fmt(name, d))
    for extra in ADD_AFTER.get(name, []):
        out.append(extra if isinstance(extra, str) else fmt(*extra))
shapes = ("## piece: d = front depth of its tower (m), o = setback of this piece's front behind d, t = depth\n"
          "## of the solid (m; <= 0.45: a facade detail on its host), px = frontal outline [u0,v0, ...] in\n"
          "## scene 1 pixels (rows >= 329 run down into the fog); ramp = use another piece's RAMPS entry,\n"
          "## hg = left / right ramps, grad = [[v, hex], ...], color = flat hex.\n"
          "## Traced from scene 1 (regions/far_city.gd); changed where a consistent solid needed it (see\n"
          "## the header): centered tiers, bridges that end in towers, bodies cut at the frame edge closed.\n"
          "const SHAPES := {\n" + '\n'.join(out) + '\n}\n')
# R_far ramp: R_top's two ramps above row 192, the far spire body's ramp below (the pale strip scene 1 shows there)
rm = re.search(r'\t"R_top": (\{.*\}),', ramps_blk)
rt = json.loads(rm.group(1))
f1 = json.loads(re.search(r'\t"F1_body": (\{.*\}),', ramps_blk).group(1))
for v, c in zip(f1['v'], f1['c']):
    if v > rt['v'][-1]:
        rt['v'].append(v)
        rt['l'].append(c)
        rt['r'].append(c)
ramps = ramps_blk.replace(rm.group(0), '\t"R_far": ' + json.dumps(rt, separators=(',', ':')) + ',')
ramps = '# --- BEGIN SCENE 1 RAMPS (regions/far_city.gd, measured on reference/concept.jpg) ---\n' + ramps + '# --- END SCENE 1 RAMPS ---\n'
tpl = open('far_template.gd', encoding='utf-8').read()
open(OUT, 'w', encoding='utf-8', newline='\n').write(tpl.replace('#@SHAPES@', shapes).replace('#@RAMPS@', ramps))
print('wrote', OUT, len(out), 'shape lines')
