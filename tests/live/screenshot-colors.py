#!/usr/bin/env python3
import sys
from PIL import Image

def main():
    args = sys.argv[1:]
    if not args:
        print('usage: screenshot-colors.py <png> [--region x,y,w,h] [--tol N] <#rrggbb> ...')
        return 2
    path = args.pop(0)
    region = None
    tol = 0
    colors = []
    i = 0
    while i < len(args):
        if args[i] == '--region':
            region = tuple(int(x) for x in args[i + 1].strip().strip(',').split(',')); i += 2
        elif args[i] == '--tol':
            tol = int(args[i + 1]); i += 2
        else:
            h = args[i].lstrip('#')
            colors.append((h, tuple(int(h[j:j+2], 16) for j in (0, 2, 4)))); i += 1
    im = Image.open(path).convert('RGB')
    if region:
        x, y, w, h = region
        im = im.crop((x, y, x + w, y + h))
    px = im.load()
    W, H = im.size
    print(f'image {path} size={W}x{H} region={region} tol={tol}')
    for name, (r, g, b) in colors:
        count = 0
        x0 = y0 = None
        x1 = y1 = None
        for y in range(H):
            for x in range(W):
                c = px[x, y]
                if abs(c[0] - r) <= tol and abs(c[1] - g) <= tol and abs(c[2] - b) <= tol:
                    count += 1
                    if x0 is None or x < x0: x0 = x
                    if y0 is None or y < y0: y0 = y
                    if x1 is None or x > x1: x1 = x
                    if y1 is None or y > y1: y1 = y
        bbox = f' bbox=({x0},{y0})-({x1},{y1})' if count else ''
        print(f'  {name}: {count} px{bbox}')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
