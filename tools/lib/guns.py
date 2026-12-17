"""guns.py: the set's one gun table. MESH: how each source mesh becomes gun-frame parts. GUN: what each gun is and does
(numbers are Golden Souls' own, decorate/dec_weps.dec of Remastered 1.4)."""
import os
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
M = os.path.join(REPO, 'meshes') + '/'

# src, frame: the MD3 and its frame. length_cm: the real length the mesh is scaled to (x extent of the surfaces not in
# not_length). grip: the controller's place in the normalised frame (cm: x from the rear end, y from the bore's middle,
# z from the lowest point). parts: part name -> source surface indices; what is left over is the body.
MESH = {
 'revolver': dict(src=M + 'revolver/revolver.md3', length_cm=30.0, parts={'cylinder': [1, 2, 3, 4]}),
 'overunder': dict(src=M + 'overunder/overunder.md3', length_cm=96.0, fatten=1.35, parts={'barrels': [0, 1, 2, 3, 4, 5], 'shell': [7]}, drop=[8]),
 'ak47': dict(src=M + 'ak47/ak47.md3', length_cm=87.0, drop=[3, 4, 5], parts={'mag': [2], 'bolt': [1]}, centre_on=0),
 'autoshotgun': dict(src=M + 'autoshotgun/AssaultShotgun.md3', frame=4, length_cm=93.5, parts={'mag': [6]}, centre_on=3),
 'cannon': dict(src=M + 'cannon/cannon_rig.md3', length_cm=100.0, parts={'ball': [1]}, not_length=[1]),	# tools/make_cannonball.py
 'spikegun': dict(src=M + 'spikegun/spikegun.md3', length_cm=49.0, parts={'mag': [1, 2, 3, 6, 7], 'bolt': [5]}),	# the spike magazine (its strips and spikes); the cross knob racks it
 'railbow': dict(src=M + 'railbow/XM21.md3', length_cm=105.0, parts={}, centre_on=9),
}

# grip: see MESH. Chosen on tools/gunview.py pictures (docs/parts_*.png): the middle of the hand on the grip, 3 to 4 cm
# behind and below the trigger.
MESH['revolver'].update(grip=(5.5, 0, 5.5))
MESH['overunder'].update(grip=(25.0, 0, 9.0))
MESH['ak47'].update(grip=(25.5, 0, 12.5))
MESH['autoshotgun'].update(grip=(29.5, 0, 11.5), parts={'mag': [6], 'bolt': [2]})
# the cannon: 80 cm (William Riel's mesh is 101; a hand has to carry it), the hand under the barrel 32 cm from the breech
MESH['cannon'].update(length_cm=80.0, grip=(32.0, 0, 3.0 - 5.0))
MESH['spikegun'].update(grip=(14.5, 0, 6.5))
MESH['railbow'].update(grip=(32.0, 0, 10.5), parts={'glass': [10]})
MESH['revolver']['parts'] = {'cylinder': [1, 3, 4], 'rounds': [2]}
MESH['overunder']['parts'] = {'barrels': [0, 1, 3, 4, 5], 'shells': [7, 8], 'shell': [7]}
MESH['overunder']['drop'] = []

# which texture a surface wears when the MD3 does not say (BD22 VR's Assault Shotgun and its XM21 name theirs in MODELDEF)
SKIN = {
 'autoshotgun': {None: 'AssaultShotgun.png'},
 'railbow': {None: 'mini14.png', 0: '223_rem.png', 3: 'leupold_vx1.png', 10: 'RSQGSSCP', 11: 'scope_reticle.png'},
}
# the glass in the gun's body keeps its plain tile; the part 'glass' (frame D, shown while the scope is on) wears the camera
BODY_SKIN = {'railbow': {10: 'scope_glass.png'}}

# ---- what each gun is and does -------------------------------------------------------------------------------------
# parent: Golden Souls' class. slot / order: its Player.WeaponSlot and SelectionOrder. reserve / loaded: its ammo classes.
# fire: its A_FireBullets (spread x, spread y, pellets, damage) or its projectile. tics: its whole fire time.
# hold: the off hand's hold frame for the part it carries (lib/holds.py).  buzz: kick haptics (strength, tics, both hands).
G = {}
def gun(key, **k): k['key'] = key; G[key] = k

gun('revolver', icon='PISTA0', cls='RSQGS_Revolver', parent='Revolver', spr='RGRV', tag='Revolver', slot=2, order=1900, flags='+WEAPON.WIMPY_WEAPON',
    msg='You got a revolver', obit="%o didn't know that the perfect number is six, according to %k's revolver",
    reserve='Rev_Ammo', loaded='REV_Shot', cap=6, kind='cylinder', per_load=6, hold='T', held='rounds', extra=('rounds', 'X_LOADED'),
    bullets=('REVFIRE', 2.6, 0, 1, 20), tics=20, auto=False, casing=None, break_case='RifleCasing',
    snd=dict(open='REVOPEN', close='REVCLOSE', load='REVINSR', eject='REVEJECT', draw='SWAPREV'),
    kick=0.03, buzz=(0.6, 6, False), dual='Revolver')
gun('overunder', icon='OUWSA0', cls='RSQGS_OverUnder', parent='OverandUnder', spr='RGOU', tag='Over and Under', slot=3, order=300, flags='',
    msg='you got the over and under shotgun!', obit='%o got hunted and killed by %k\'s over and under',
    reserve='Shell', loaded='OaU_Shot', cap=2, kind='break', per_load=0, hold='X', held='shell', extra=('shells', 'X_LOADED'),
    bullets=('OUFIRE', 1.5, 2.0, 10, 5), tics=12, auto=False, casing=None, break_case='ASHOTCasing',
    alt=('ALT_BOTH', dict(rAltSpreadXY=3.0, rAltSpreadZ=4.0, rAltBullets=20, sFireBoth='"OUFIREB"')),
    snd=dict(open='OUOPEN', close='OUCLOSE', load='OUSHEL1', eject='OUEJECT', draw='SwapSHT'),
    kick=0.04, buzz=(0.8, 8, True), dual='Over and Under')
gun('ak47', icon='AK4IA0', cls='RSQGS_AK47', parent='AK47', spr='RGAK', tag='AK47', slot=4, order=1900, flags='',
    msg='You picked up an Assault rifle', obit='%o got his strike countered by %k\'s AK47',
    reserve='AK_Mag', loaded='AK_Shot', cap=30, kind='mag', hold='A', held='mag', bolt_travel=7.0, lock_back=False,
    bullets=('AKFIRE', 7.6, 3.2, 1, 12), tics=4, auto=True, casing='RifleCasing', case_flat='Casing_AssaultRifle', eject='right',
    more=dict(sFireLow='"AKFIRE2"', rLowAt=10, rFireVol=0.8),
    snd=dict(magout='AKEJECT', magin='AKINSERT', back='AKBOLT1', fwd='AKBOLT2', draw='SWAPAK'),
    kick=0.014, buzz=(0.45, 4, False), dual='AK47')
gun('autoshotgun', icon='ASHWA0', cls='RSQGS_AutoShotgun', parent='AutoShotgun', spr='RGAS', tag='Auto Shotgun', slot=3, order=1300, flags='',
    msg='You got the semi-automatic shotgun!', obit='%o chewed on %k\'s boomstick.',
    reserve='Shell', loaded='Ammoshotgun', cap=8, kind='mag', hold='E', held='mag', bolt_travel=6.0, lock_back=True,
    bullets=('weapons/autoshotgunfire', 8.0, 6.0, 10, 6), tics=9, auto=True, casing='ASHOTCasing', case_flat='Casing_AutoShotgun', eject='right',
    more=dict(rFireVol=0.8),
    snd=dict(magout='rsqgs/magout', magin='rsqgs/magin', back='SHTRELO', fwd='SHTRELO', draw='SWAPAUT'),
    kick=0.03, buzz=(0.7, 7, True), dual='Auto Shotgun')
gun('cannon', icon='CNWDA0', cls='RSQGS_Cannon', parent='Cannon', spr='RGCN', tag='Cannon', slot=5, order=2500, flags='',
    msg='you got a portable cannon', obit='',
    # a muzzle loader (2026-12-17, the charter: every gun loads by hand): one ball at the muzzle after each shot, seen in the bore
    reserve='CannonballAmmo', loaded=None, cap=1, kind='muzzle', per_load=1, hold='T', held='ball', extra=('ball', 'X_LOADED'),
    missile=('weapons/cannonfire', 'Bulletbill_cannon'), tics=19, auto=False,
    snd=dict(load='rsqgs/ballin', draw='SWAPCN'), kick=0.06, buzz=(1.0, 12, True), dual='Cannon')
gun('spikegun', icon='NAGWA0', cls='RSQGS_SpikeGun', parent='SpikeGun', spr='RGSP', tag='Spikegun', slot=6, order=1, flags='',
    msg='You got the spike gun!', obit='',
    # a 50-spike magazine on top, swapped by hand; the cross knob racks the first spike in; the spike bomb takes ten from it
    reserve='Spikeammo', loaded=None, cap=50, kind='mag', hold='A', held='mag', bolt_travel=4.0, lock_back=False,
    missile=('weapons/spikegun', 'SpikePlayer'), tics=6, auto=True,
    alt=('ALT_MISSILE', dict(rAltProjectile="'SpikeBomb'", rAltCost=10, rAltTics=12, rAltInTics=13, rAltPitch=10, sAlt='"weapons/spikebomb"',
                             sAltIn='"weapons/spikechange1"', sAltOut='"weapons/spikechange2"')),
    more=dict(rSideOfs=1.5),
    snd=dict(magout='rsqgs/magout', magin='rsqgs/magin', back='weapons/spikechange1', fwd='weapons/spikechange2', draw='SwapSPK'), kick=0.012, buzz=(0.35, 3, False), dual='Spikegun')
gun('railbow', icon='RBGWA0', cls='RSQGS_RailBow', parent='RailBow', spr='RGRB', tag='RailBow', slot=7, order=800, flags='',
    msg='you got the railbow gun!', obit='',
    reserve='RainbowAmmo', loaded=None, cap=0, kind='direct', extra=('glass', 'X_SCOPE'),
    rail=('RailSND', 700), tics=19, auto=False,
    alt=('ALT_SCOPE', {}),
    more=dict(rPreTics=8, sPre='"weapons/railbowcharge1"'),
    snd=dict(draw='SWAPRLB'), kick=0.05, buzz=(1.0, 12, True), dual='RailBow')
ORDER = ['revolver', 'overunder', 'ak47', 'autoshotgun', 'cannon', 'spikegun', 'railbow']

# the set's own sounds, where Golden Souls has none for the action: RS CombatFX (rs_combatfx/sounds/<file>)
SOUNDS = {
 'rsqgs/dry': 'revolver/hammer/REVOHAM.ogg',
 'rsqgs/magout': 'pistol/magout/DEAGOUT.ogg',
 'rsqgs/magin': 'pistol/magin/DEAGIN.ogg',
 'rsqgs/railon': 'pistol/magin/PSRLFIN.ogg',
 'rsqgs/pouch': 'pistol/pickup/PISTPKUP.wav',
 'rsqgs/magfloor': 'pistol/magdrop/DeagleMagToss.wav',
 'rsqgs/kick': 'melee/unsorted/SWING1.ogg',
 'rsqgs/kickhit': 'melee/unsorted/PUNCH.ogg',
 'rsqgs/ballin': 'launcher/unsorted/RL_MagPlace.ogg',	# a cannonball pushed home in the Cannon's muzzle
}


# ---- the cube look (tools/cube_guns.py, build.py --look cube): the same guns, cube models made from Golden Souls' own
# pickup sprites (the Revolver: the cube study forge/gs1_revolver.py). Same lengths; grips from the sprite pixel where the
# hand holds each gun; parts by surface from meshes/cube/cube_parts.json.
def cube_mesh():
    import json
    info = json.load(open(M + 'cube/cube_parts.json'))
    out = {}
    for key, spec in MESH.items():
        i = info[key]; t = i['parts']; L = spec['length_cm']
        c = dict(src=M + 'cube/%s.md3' % key, length_cm=L)
        if 'grip_frac' in i: c['grip'] = (i['grip_frac'][0] * L, 0, i['grip_frac'][1] * L)
        else: c['grip'] = spec['grip']
        names = {'ak47': ('mag', 'bolt'), 'autoshotgun': ('mag', 'bolt'), 'overunder': ('barrels', 'shell', 'shells'),
                 'revolver': ('cylinder', 'rounds'), 'railbow': ('glass',), 'spikegun': ('mag', 'bolt'), 'cannon': ('ball',)}.get(key, ())
        c['parts'] = {n: [t[n]] for n in names}
        if key == 'railbow': c['scope_surface'] = t['scope']
        out[key] = c
    return out
SKIN_CUBE = {'railbow': {None: None}}		# every cube surface names its own palette; the RailBow's glass wears the scope camera (set in build.py)
