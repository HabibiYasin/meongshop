"""Generate demo artwork and Android launcher icons from local assets."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

root = Path(__file__).resolve().parents[1] / 'assets' / 'images'
root.mkdir(parents=True, exist_ok=True)
for name, bg in [('bag', '#e9e7dc'), ('bag_detail', '#dbe4d6'), ('audio', '#e2e7e9'), ('cup', '#eedfd2'), ('shirt', '#e1e9df'), ('placeholder', '#e4ece7')]:
    im = Image.new('RGB', (600, 600), bg)
    shadow = Image.new('RGBA', im.size)
    ImageDraw.Draw(shadow).ellipse((120, 466, 490, 510), fill=(20, 40, 30, 35))
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    im.paste(shadow, mask=shadow.getchannel('A'))
    d = ImageDraw.Draw(im)
    if name.startswith('bag'):
        d.arc((215, 125, 390, 350), 180, 360, fill='#8b755b', width=23)
        d.rounded_rectangle((165, 240, 445, 475), 26, fill='#c1a481', outline='#aa8b67', width=4)
        d.line((190, 265, 190, 445), fill='#e3cfaf', width=3)
        d.line((420, 265, 420, 445), fill='#e3cfaf', width=3)
        d.rounded_rectangle((244, 330, 365, 419), 6, outline='#a48865', width=3)
        d.rounded_rectangle((268, 312, 342, 339), 4, fill='#f0e7d9')
    elif name == 'audio':
        d.arc((160, 120, 440, 440), 180, 360, fill='#284d49', width=42)
        d.rounded_rectangle((135, 270, 220, 435), 37, fill='#203a37')
        d.rounded_rectangle((380, 270, 465, 435), 37, fill='#203a37')
        d.rounded_rectangle((179, 280, 233, 430), 22, fill='#50736b')
        d.rounded_rectangle((367, 280, 421, 430), 22, fill='#50736b')
    elif name == 'cup':
        d.ellipse((348, 265, 483, 411), outline='#b87b59', width=25)
        d.rounded_rectangle((170, 235, 385, 455), 40, fill='#c68e6b')
        d.ellipse((170, 214, 385, 268), fill='#ead4b9', outline='#b27958', width=4)
        d.ellipse((189, 224, 365, 251), fill='#86604a')
        d.arc((230, 115, 275, 190), 80, 260, fill='#d1bba6', width=7)
        d.arc((300, 100, 345, 185), 80, 260, fill='#d1bba6', width=7)
    elif name == 'shirt':
        d.polygon([(220, 180), (265, 180), (300, 215), (335, 180), (380, 180), (473, 265), (415, 325), (385, 300), (385, 465), (215, 465), (215, 300), (185, 325), (127, 265)], fill='#738c6c')
        d.arc((264, 162, 336, 226), 0, 180, fill='#526a4b', width=8)
    else:
        d.rounded_rectangle((195, 250, 405, 445), 22, outline='#729486', width=12)
        d.arc((248, 165, 352, 330), 180, 360, fill='#729486', width=12)
    im.save(root / f'{name}.png', optimize=True)

with Image.open(root / 'Logo Black.png') as source:
    mark = source.convert('RGBA')
mark = mark.crop(mark.getchannel('A').getbbox())
mark.thumbnail((288, 288), Image.Resampling.LANCZOS)
icon = Image.new('RGBA', (432, 432), '#fff0d9')
icon.alpha_composite(mark, ((icon.width - mark.width) // 2, (icon.height - mark.height) // 2))
for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    dest = root.parents[1] / 'android' / 'app' / 'src' / 'main' / 'res' / f'mipmap-{density}' / 'ic_launcher.png'
    icon.resize((size, size), Image.Resampling.LANCZOS).save(dest)
