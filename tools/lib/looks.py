"""looks.py: the palette pass on the gun textures (owner 2026-12-16: retexturing allowed "to make it more visually in
line with the visuals of Golden Souls", a bright, saturated game). Each source texture stays as it came in meshes/;
the build writes the changed copy into the pack. What is done to each is listed in meshes/SOURCES.txt."""
import shutil, numpy as np
from PIL import Image, ImageFilter, ImageEnhance

def pop(im, sat=1.25, bright=1.10):
    a = im.getchannel('A') if im.mode == 'RGBA' else None
    rgb = ImageEnhance.Brightness(ImageEnhance.Color(im.convert('RGB')).enhance(sat)).enhance(bright)
    if a is not None: rgb.putalpha(a)
    return rgb

def ramp(im, lo, hi, blur=0):
    """the picture's brightness, smoothed, as a ramp from colour lo to colour hi; strongly coloured pixels are kept"""
    src = im.convert('RGB'); g = src.convert('L')
    if blur: g = g.filter(ImageFilter.GaussianBlur(blur))
    L = np.asarray(g, float) / 255.0; L = (L - L.min()) / max(1e-6, L.max() - L.min())
    out = np.array(lo, float)[None, None, :] * (1 - L[..., None]) + np.array(hi, float)[None, None, :] * L[..., None]
    S = np.asarray(src, float); mx, mn = S.max(2), S.min(2); keep = ((mx - mn) / np.maximum(mx, 1) > 0.45) & (mx > 90)
    out[keep] = S[keep]
    r = Image.fromarray(out.clip(0, 255).astype('uint8'), 'RGB')
    if im.mode == 'RGBA': r.putalpha(im.getchannel('A'))
    return r

def retexture(gun, name, src, dst):
    im = Image.open(src); im = im.convert('RGBA') if im.mode in ('P', 'LA') else im
    if gun == 'autoshotgun':		# the camo goes (owner): a plain bright red gun, the sights' coloured dots kept
        im = ramp(im, (96, 14, 18), (236, 58, 44), blur=10)
    elif gun == 'cannon':			# near black in the source: a Bill Blaster's black, lifted so its bands read
        im = ramp(im, (22, 22, 30), (120, 124, 140), blur=0)
    elif name in ('scope_glass.png', 'scope_reticle.png'): pass
    else: im = pop(im)
    im.save(dst)
