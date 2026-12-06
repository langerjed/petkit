import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = sys.argv[1]; OUT = sys.argv[2]
names = ["Pip", "Mochi", "Bramble", "Nova"]
def font(size, weight="Regular"):
    f = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", size)
    try: f.set_variation_by_name(weight)
    except Exception: pass
    return f
def gradient(w, h, top, bottom):
    g = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(g)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,))
    return g
def shadowed(base, im, pos, radius=28, offset=(0, 18), alpha=90):
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
    mask = Image.new("L", im.size, 0); ImageDraw.Draw(mask).rounded_rectangle([0, 0, im.width, im.height], 24, fill=alpha)
    sh.paste((0, 0, 0, 255), (pos[0] + offset[0], pos[1] + offset[1]), mask)
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(radius)))
    rmask = Image.new("L", im.size, 0); ImageDraw.Draw(rmask).rounded_rectangle([0, 0, im.width - 1, im.height - 1], 22, fill=255)
    base.paste(im, pos, rmask)
def bubble(base, text, center_x, bottom_y, f):
    d = ImageDraw.Draw(base)
    l, t, r, b = d.textbbox((0, 0), text, font=f)
    w, h = r - l + 44, b - t + 30
    x0, y0 = center_x - w // 2, bottom_y - h
    d.rounded_rectangle([x0, y0, x0 + w, y0 + h], 22, fill=(255, 255, 255, 245), outline=(210, 214, 224, 255), width=2)
    d.polygon([(center_x - 12, y0 + h - 1), (center_x + 12, y0 + h - 1), (center_x, y0 + h + 16)], fill=(255, 255, 255, 245))
    d.text((x0 + 22 - l, y0 + 15 - t), text, font=f, fill=(30, 32, 40, 255))

# ---- hero ----
W, H = 2400, 1260
hero = gradient(W, H, (40, 48, 92), (236, 150, 120))
d = ImageDraw.Draw(hero)
d.text((150, 170), "PetKit", font=font(170, "Bold"), fill=(255, 255, 255, 255))
d.text((156, 380), "Make your own desktop pet for macOS.", font=font(62, "Semibold"), fill=(255, 255, 255, 235))
d.text((156, 470), "It wanders your screen, knows your projects,\nsearches the web, and chats in its own personality.\nPowered by Claude. Read-only by design.", font=font(44), fill=(255, 255, 255, 205), spacing=14)
chat = Image.open(f"{R}/chat.png").convert("RGBA")
shadowed(hero, chat, (W - chat.width - 150, 120))
# dock-like strip with the pets standing on it
strip = Image.new("RGBA", hero.size, (0, 0, 0, 0))
ImageDraw.Draw(strip).rounded_rectangle([110, H - 120, W - 110, H - 40], 40, fill=(255, 255, 255, 70))
hero.alpha_composite(strip)
xs = [250, 570, 890, 1210]
for x, n in zip(xs, names):
    pose = "hop" if n == "Mochi" else ("blink" if n == "Bramble" else "idle")
    im = Image.open(f"{R}/{n}/{pose}.png").convert("RGBA")
    hero.alpha_composite(im, (x - im.width // 2, H - 95 - im.height))
bubble(hero, "Boop!", xs[0], H - 95 - 255, font(40, "Semibold"))
bubble(hero, "Got any news?", xs[3], H - 95 - 300, font(40, "Semibold"))
hero.convert("RGB").resize((W // 2, H // 2), Image.LANCZOS).save(f"{OUT}/hero.png", optimize=True)

# ---- animated gif of all four ----
frames = []
for f in range(48):
    fr = Image.new("RGBA", (4 * 300, 300), (246, 247, 251, 255))
    for i, n in enumerate(names):
        im = Image.open(f"{R}/{n}/frame-{(f + i * 9) % 48:02d}.png").convert("RGBA").resize((300, 254), Image.LANCZOS)
        fr.alpha_composite(im, (i * 300, 300 - 254))
    frames.append(fr.convert("P", palette=Image.ADAPTIVE, colors=128))
frames[0].save(f"{OUT}/pets.gif", save_all=True, append_images=frames[1:], duration=50, loop=0, optimize=True, disposal=2)

# ---- ear styles sheet with labels ----
sheet = Image.new("RGBA", (4 * 330, 380), (246, 247, 251, 255)); sd = ImageDraw.Draw(sheet)
for i, (n, label) in enumerate(zip(names, ['"cat"', '"bunny"', '"bear"', '"antenna"'])):
    im = Image.open(f"{R}/{n}/idle.png").convert("RGBA").resize((330, 280), Image.LANCZOS)
    sheet.alpha_composite(im, (i * 330, 10))
    sd.text((i * 330 + 165, 330), f"{n} · ears: {label}", font=font(24, "Medium"), fill=(70, 74, 90, 255), anchor="mm")
sheet.convert("RGB").save(f"{OUT}/ears.png", optimize=True)

# ---- chat on its own ----
c = Image.new("RGBA", (chat.width + 120, chat.height + 120), (0, 0, 0, 0))
shadowed(c, chat, (60, 40), radius=22, alpha=70)
c.save(f"{OUT}/chat.png", optimize=True)
print("ok")
