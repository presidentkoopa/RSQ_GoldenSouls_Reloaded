# Golden Souls 1: the Revolver, as a cube model. Drawn from the game's own first-person frames
# (sprites/weapons/revolver: REVO*, REV2*, REV3*) and the owner's reference photo (ref_owner_revolver.png,
# 2026-12-16): a blued double-action revolver, swing-out
# six-shot cylinder, brass cartridges. Units are main cubes (3.4 mm). x = rear -> muzzle, +y = gun's left, z = up.
import math
import forge
import forge_parts as fp

# ---- sizes (cubes)
CYL_X0, CYL_X1 = 12.0, 23.5          # cylinder, rear face to front face (39 mm)
CYL_R = 5.5                          # cylinder radius (37 mm across)
CYL_Z = 10.5                         # cylinder axis height
CHAMBER_R = 3.5                      # chamber centres' distance from the axis
BORE_Z = CYL_Z + CHAMBER_R           # the barrel sits on the top chamber
BARREL_X0, BARREL_X1 = 26.0, 56.0    # 30 cubes = 102 mm, a four inch barrel
BARREL_R = 2.4
ROUND_R = 1.1                        # cartridge rim radius
# ---- colours
STEEL = (30, 36, 60)
STEEL_DARK = (18, 21, 36)
CYL_STEEL = (36, 44, 74)
SHEEN = (120, 150, 215)             # the blue shine along the top of round parts
STEEL_LIGHT = (86, 100, 140)
WOOD_LIGHT = (132, 72, 34)
WOOD_DARK = (74, 36, 16)
CHECK_A = (96, 50, 22)
CHECK_B = (54, 26, 10)
BRASS = (218, 152, 44)
PRIMER = (150, 98, 30)
SIGHT_RED = (200, 40, 30)


def blued(rgb, zc, r, seed=1):
    """Blued steel on a round part: a bright blue band where the light catches the upper curve."""
    base = fp.metal(rgb, seed=seed)

    def f(x, y, z):
        t = (z - zc) / r
        k = max(0.0, 1.0 - abs(t - 0.62) / 0.2)
        return forge.mix(base(x, y, z), SHEEN, 0.75 * k)
    return f


def build():
    m = forge.Model('gs1_revolver')
    steel = fp.metal(STEEL)
    dark = fp.metal(STEEL_DARK)

    # frame: one side outline around the cylinder window, pushed out 5 cubes wide
    m.part = 'frame'
    outline = [(7.5, 6.0), (8.0, 15.0), (10.0, 18.5), (26.0, 18.5), (27.0, 17.0), (27.0, 8.0),
               (25.0, 4.0), (10.0, 4.0)]
    m.prism(outline, -2.5, 2.5, steel, edge=0.5, bevel=0.75)
    # the cylinder window
    m.box(CYL_X0 - 0.25, CYL_X1 + 0.25, -3.0, 3.0, 5.25, 16.5, None, size=0.25, carve=True)
    # recoil shield: a round plate behind the cylinder, so the cartridges only show when it swings out
    m.cyl(9.5, CYL_X0 - 0.25, 0.0, CYL_Z, CYL_R - 0.25, steel, edge=0.25, keep=True)
    # top strap sight groove and rear sight notch
    m.box(10.0, 26.0, -0.5, 0.5, 18.0, 18.5, None, size=0.25, carve=True)
    m.box(9.0, 10.5, -1.5, 1.5, 18.5, 19.5, dark, size=0.5)
    m.box(9.0, 10.5, -0.5, 0.5, 18.75, 19.5, None, size=0.25, carve=True)

    # barrel, its top rib, the lug under it and the front sight
    m.part = 'barrel'
    fp.barrel(m, BARREL_X0, BARREL_X1, BORE_Z, BARREL_R, blued(STEEL, BORE_Z, BARREL_R), bore=1.2,
              muzzle_ring=(BARREL_R + 0.5, 2.0, STEEL))
    m.box(BARREL_X0, BARREL_X1 - 1.0, -1.0, 1.0, BORE_Z + 2.0, BORE_Z + 3.0, dark, size=0.5)
    m.box(BARREL_X0, BARREL_X0 + 13.0, -1.5, 1.5, BORE_Z - 5.5, BORE_Z - 2.0, steel, edge=0.5, bevel=0.75, bevel_x=1.5)
    m.prism([(BARREL_X1 - 6.0, BORE_Z + 3.0), (BARREL_X1 - 2.0, BORE_Z + 5.0), (BARREL_X1 - 1.5, BORE_Z + 5.0),
             (BARREL_X1 - 1.5, BORE_Z + 3.0)], -0.5, 0.5, dark, size=0.5, edge=0.25)
    m.box(BARREL_X1 - 3.0, BARREL_X1 - 1.5, -0.5, 0.5, BORE_Z + 4.25, BORE_Z + 5.0, SIGHT_RED, size=0.25)

    # ejector rod in the lug's groove
    m.part = 'ejector_rod'
    m.cyl(CYL_X1, BARREL_X0 + 11.0, 0.0, CYL_Z, 0.75, STEEL_LIGHT, size=0.5, edge=0.25)

    # cylinder: flutes between the chambers, chamber mouths at the front
    m.part = 'cylinder'
    m.cyl(CYL_X0, CYL_X1, 0.0, CYL_Z, CYL_R, blued(CYL_STEEL, CYL_Z, CYL_R, seed=2), edge=0.25)
    for i in range(6):
        a = math.radians(90 + 60 * i)
        cy, cz = math.cos(a) * CHAMBER_R, CYL_Z + math.sin(a) * CHAMBER_R
        m.cyl(CYL_X1 - 1.5, CYL_X1 + 0.5, cy, cz, 1.0, None, edge=0.25, carve=True)
        m.cyl(CYL_X0 - 0.5, CYL_X0 + 2.0, cy, cz, 1.0, None, edge=0.25, carve=True)
        f = math.radians(120 + 60 * i)
        fy, fz = math.cos(f) * (CYL_R + 0.4), CYL_Z + math.sin(f) * (CYL_R + 0.4)
        m.cyl(CYL_X0 + 4.0, CYL_X1 + 0.5, fy, fz, 1.75, None, edge=0.25, carve=True)
        m.recolour(lambda x, y, z, fy=fy, fz=fz: CYL_X0 + 3.5 <= x < CYL_X1 and (y - fy) ** 2 + (z - fz) ** 2 <= 2.3 ** 2
                   and y * y + (z - CYL_Z) ** 2 <= CYL_R ** 2, STEEL_DARK)
    m.cyl(CYL_X0 - 0.5, CYL_X0, 0.0, CYL_Z, 1.5, STEEL_LIGHT, size=0.25, edge=0.25)      # ejector star

    # six cartridges, each its own part so a reload can show them one by one
    for i in range(6):
        a = math.radians(90 + 60 * i)
        cy, cz = math.cos(a) * CHAMBER_R, CYL_Z + math.sin(a) * CHAMBER_R
        m.part = 'round%d' % (i + 1)
        m.cyl(CYL_X0 - 0.5, CYL_X0 + 2.0, cy, cz, ROUND_R, BRASS, size=0.25, edge=0.25)
        m.cyl(CYL_X0 - 0.75, CYL_X0 - 0.5, cy, cz, 0.4, PRIMER, size=0.25, edge=0.25)

    # hammer
    m.part = 'hammer'
    m.prism([(8.0, 13.0), (6.0, 15.5), (4.0, 16.5), (4.0, 17.75), (7.0, 17.5), (9.5, 16.0), (9.5, 13.0)],
            -0.75, 0.75, dark, size=0.5, edge=0.25)
    m.box(4.0, 6.0, -1.25, 1.25, 16.75, 17.75, dark, size=0.25)

    # trigger and its guard
    m.part = 'trigger'
    fp.trigger(m, 16.5, 4.0, STEEL_LIGHT, length=5.0, curve=2.0)
    m.part = 'frame'
    fp.guard(m, 11.0, 23.0, -3.5, 4.0, steel, w=2.0, thick=1.25)

    # cylinder latch, side plate screws, on the gun's left
    m.part = 'latch'
    m.box(8.5, 11.0, 2.5, 3.25, 11.0, 13.0, dark, size=0.25)
    m.part = 'frame'
    m.screw(9.5, 7.0, '+y')
    m.screw(24.5, 6.5, '+y')
    m.screw(18.0, 4.75, '-y')

    # grip
    m.part = 'grip'
    wood = fp.wood(WOOD_LIGHT, WOOD_DARK, along='z')

    def grip_col(x, y, z):
        # a checkered diamond panel on each side, plain walnut around it
        if abs(y) > 2.25 and abs(x - 0.5) / 5.0 + abs(z + 6.0) / 6.0 < 1.0:
            return CHECK_A if (math.floor(x * 2 + z * 2) + math.floor(x * 2 - z * 2)) % 2 == 0 else CHECK_B
        return wood(x, y, z)
    m.prism([(8.0, 12.5), (4.0, 11.5), (0.0, 7.0), (-4.0, -1.0), (-9.0, -9.5), (-9.5, -13.0), (7.5, -14.5),
             (8.5, -9.0), (9.0, -4.0), (11.0, -1.0), (12.0, 1.5), (12.0, 4.0), (8.0, 4.0)], -3.0, 3.0, grip_col,
            edge=0.5, bevel=1.75, keep=True)
    m.screw(0.5, -6.0, '+y', col=(196, 160, 70))
    m.screw(0.5, -6.0, '-y', col=(196, 160, 70))

    m.wear_edges(0.3, toward=(140, 165, 225), only=('frame', 'barrel', 'cylinder', 'hammer'))
    m.pivot = (4.0, 0.0, -4.0)       # the middle of the grip: where the hand holds it
    return m
