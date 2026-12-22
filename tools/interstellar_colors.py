"""Interstellar color mappings (amber dust, ice, deep space).

yaru_remap: Yaru original -> Interstellar, keeping each hue's meaning:
  accent greens/teals -> burnt amber (the Gargantua disk), orange/yellow -> bright amber, blues/purples -> glacier ice,
  reds -> burnt orange-red, greys -> deep-space blue-grey / cool silver.
"""
import colorsys, re

HUE = {"amber": 30 / 360, "bright": 38 / 360, "ice": 205 / 360, "burn": 16 / 360, "space": 218 / 360, "silver": 214 / 360}


def _hls(h, l, s):
    r, g, b = colorsys.hls_to_rgb(h, max(0, min(1, l)), max(0, min(1, s)))
    return round(r * 255), round(g * 255), round(b * 255)


def yaru_remap(r, g, b):
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if s < 0.12 or l < 0.04 or l > 0.97:                       # neutral
        if l < 0.5: return _hls(HUE["space"], l * 0.78, 0.22)   # deep space
        return _hls(HUE["silver"], 0.68 + (l - 0.5) * 0.55, 0.10)  # cool silver, never pure white
    d = h * 360
    if 80 <= d < 200: return _hls(HUE["amber"], min(max(l, 0.34), 0.60), min(max(s, 0.66), 0.84))   # the accent -> amber
    if 10 <= d < 80:  return _hls(HUE["bright"], min(l + 0.05, 0.80), min(max(s, 0.70), 0.92))      # orange / yellow -> bright amber
    if 200 <= d < 330: return _hls(HUE["ice"], min(l + 0.06, 0.82), min(max(s, 0.38), 0.60))        # blue / purple -> ice
    return _hls(HUE["burn"], min(l + 0.03, 0.62), min(max(s, 0.65), 0.82))                          # reds -> burnt orange


HEX = re.compile(r"#([0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b")
RGBFN = re.compile(r"(rgba?)\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*((?:,[^)]*)?)\)")
ESC = re.compile(r"\b([34]8);2;(\d+);(\d+);(\d+)")


def map_text(text, fn):
    def hx(m):
        v = m.group(1); v = "".join(c * 2 for c in v) if len(v) == 3 else v
        r, g, b = (int(v[i:i + 2], 16) for i in (0, 2, 4)); out = "#%02x%02x%02x" % fn(r, g, b)
        return out.upper() if m.group(1).isupper() and any(c.isalpha() for c in m.group(1)) else out
    text = HEX.sub(hx, text)
    text = RGBFN.sub(lambda m: "%s(%d, %d, %d%s)" % ((m.group(1),) + fn(int(m.group(2)), int(m.group(3)), int(m.group(4))) + (m.group(5),)), text)
    return ESC.sub(lambda m: "%s;2;%d;%d;%d" % ((m.group(1),) + fn(int(m.group(2)), int(m.group(3)), int(m.group(4)))), text)


if __name__ == "__main__":   # self-check
    r, g, b = yaru_remap(0x30, 0x8e, 0x63); assert r > 150 and b < 80                # viridian accent -> amber
    r, g, b = yaru_remap(0xe9, 0x54, 0x20); assert r > 200 and g > 130               # Ubuntu orange -> bright amber
    r, g, b = yaru_remap(0x35, 0x84, 0xe4); assert b > r                              # blue -> ice
    print("ok")
