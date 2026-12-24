#!/usr/bin/env python3
"""Gemini 그림(또는 화면 캡처)을 도트 1칸 = 1px 그림으로 바꾸고 검사하는 도구.

쓰는 법: python3 tools/pixel_from_screen.py 입력.png 출력.png 가로칸 세로칸 [--max 가로 세로] [--parts 1]
  가로칸 세로칸 : 초록 배경까지 포함한 전체 칸수 (먼저 눈으로 세기)
  --max        : 이 칸수를 넘으면 실패로 알려 줌 (1칸 장애물 35 61, 2칸 장애물 71 61)
  --ramps      : 쓸 색 줄 (예: 종이 나무 귀신빛). 안 적으면 팔레트 전체라서 비슷한 색이 섞여 얼룩질 수 있음
  --parts      : 남길 덩어리 수 (버튼, 둥근 모서리 같은 찌꺼기 지우기. 발자국처럼 둘이면 2, 0이면 다 남김)
"""
import argparse, json, re, statistics, sys
from collections import deque
from pathlib import Path
from PIL import Image

PALETTE = Path(__file__).resolve().parent.parent / "art" / "palette_ramps.json"
RAMPS = json.loads(PALETTE.read_text(encoding="utf-8"))
def _rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
PAL = [tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
       for h in sorted(set(re.findall(r"#[0-9a-fA-F]{6}", PALETTE.read_text(encoding="utf-8"))))]

def ramps(names):
    """색 줄 이름의 앞부분으로 고름. 예: ["종이", "귀신빛"]. 잉크는 늘 들어감"""
    return [_rgb(h) for k, v in RAMPS.items() if k.startswith("잉크") or any(k.startswith(n) for n in names) for h in v]

def grid(img, W, H, pal=None):
    """칸마다 가운데 9곳의 색을 읽어 초록은 지우고 나머지는 팔레트 색으로 맞춤"""
    img = img.convert("RGB")
    cw, ch = img.width / W, img.height / H
    out = Image.new("RGBA", (W, H))
    for y in range(H):
        for x in range(W):
            s = [img.getpixel((min(img.width - 1, int((x + a) * cw)), min(img.height - 1, int((y + b) * ch))))
                 for a in (.35, .5, .65) for b in (.35, .5, .65)]
            c = tuple(int(statistics.median(p[k] for p in s)) for k in range(3))
            if c[1] > 95 and c[1] > c[0] * 1.6 and c[1] > c[2] * 1.6:
                continue
            c = min(pal or PAL, key=lambda p: 2 * (p[0] - c[0]) ** 2 + 4 * (p[1] - c[1]) ** 2 + 3 * (p[2] - c[2]) ** 2)
            out.putpixel((x, y), c + (255,))
    return out

def parts(img):
    """이어진 덩어리를 큰 것부터"""
    W, H = img.size
    px, seen, res = img.load(), set(), []
    for y in range(H):
        for x in range(W):
            if not px[x, y][3] or (x, y) in seen:
                continue
            q, c = deque([(x, y)]), []
            seen.add((x, y))
            while q:
                a, b = q.popleft()
                c.append((a, b))
                for d in (-1, 0, 1):
                    for e in (-1, 0, 1):
                        n = (a + d, b + e)
                        if 0 <= n[0] < W and 0 <= n[1] < H and px[n][3] and n not in seen:
                            seen.add(n)
                            q.append(n)
            res.append(c)
    return sorted(res, key=len, reverse=True)

def main():
    p = argparse.ArgumentParser()
    p.add_argument("src"); p.add_argument("dst")
    p.add_argument("w", type=int); p.add_argument("h", type=int)
    p.add_argument("--max", nargs=2, type=int); p.add_argument("--parts", type=int, default=1)
    p.add_argument("--ramps", nargs="+")
    a = p.parse_args()
    img = grid(Image.open(a.src), a.w, a.h, ramps(a.ramps) if a.ramps else None)
    if a.parts:
        keep = {q for c in parts(img)[:a.parts] for q in c}
        n = Image.new("RGBA", img.size)
        for q in keep:
            n.putpixel(q, img.getpixel(q))
        img = n
    if not img.getbbox():
        sys.exit("실패: 그림이 비어 있음")
    img = img.crop(img.getbbox())
    print("칸수 %dx%d, 색 %d개" % (*img.size, len({c for _, c in img.getcolors(99999) if c[3]})))
    if a.max and (img.width > a.max[0] or img.height > a.max[1]):
        sys.exit("실패: %dx%d칸을 넘음. 다시 그려 달라고 하기" % tuple(a.max))
    img.save(a.dst)

if __name__ == "__main__":
    main()
