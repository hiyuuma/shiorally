#!/usr/bin/env python3
"""第2波（tsumugi/rio/hiyori/chikane）の28イベントをDSLで生成する。

使い方:
  python3 tools/gen_wave2.py --char tsumugi --event tsumugi_c1
  python3 tools/gen_wave2.py --char tsumugi
  python3 tools/gen_wave2.py --all
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_wave1 as base  # noqa: E402
from wave2_data import CHARACTERS, OUTLINES  # noqa: E402

base.WAVE_TAG = "wave2"
base.CHARACTERS.update(CHARACTERS)
base.OUTLINES.update(OUTLINES)
base.DSL = base.DSL.replace(
    "- 第1波の立ち絵あり: mio, megumi, kotoko, honoka（表情6種・衣装2種）。suzu/tsumugi/makoto は normal のみ。",
    "- 第2波の立ち絵: tsumugi, rio, hiyori, chikane（表情6種・衣装2種を用意予定）。suzu/tsumugi/makoto は normal のみ。",
)

if __name__ == "__main__":
    base.main()
