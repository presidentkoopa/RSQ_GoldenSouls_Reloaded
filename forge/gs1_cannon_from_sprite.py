# Golden Souls 1 Cannon as a cube model made from its own pickup sprite (CNWD A), a study beside the realistic mesh.
import sys
sys.path.insert(0, '/home/claude/gs_work/tools')
import sprite_forge


def build():
    m = sprite_forge.model('/mnt/user-data/uploads/GOLDENSOULS/00_SMD2_A1_GoldenSouls1_Full_1.4/sprites/cnwda0.png',
                           'gs1_cannon_sprite', rnd=1.0)
    print(m.notes, m.counts())
    return m
