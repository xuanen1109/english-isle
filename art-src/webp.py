# Writes the WebP files the app loads (../art/) from the renders in out/.
import os
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__))
O, A = os.path.join(H, 'out'), os.path.join(H, '..', 'art')
os.makedirs(A, exist_ok=True)
for s in range(7):
    for t in 'dn':
        Image.open(f'{O}/final/isl-{s}-{t}.png').convert('RGB').save(f'{A}/isl-{s}-{t}.webp', 'WEBP', quality=80, method=6)
for m in range(3):
    Image.open(f'{O}/sprites/otter-{m}.png').convert('RGBA').save(f'{A}/otter-{m}.webp', 'WEBP', quality=88, method=6)
    Image.open(f'{O}/sprites/face-{m}.png').convert('RGBA').save(f'{A}/face-{m}.webp', 'WEBP', quality=88, method=6)
for k, n in enumerate(['words', 'mis', 'chat', 'me']):
    Image.open(f'{O}/props/p-{k}.png').convert('RGBA').save(f'{A}/hd-{n}.webp', 'WEBP', quality=88, method=6)
print('art written to', os.path.normpath(A))
