#!/usr/bin/env python3
"""第3波（suzu/koharu/hinata/nagisa）の28イベントをDSLで生成する。
使い方:
  python3 tools/gen_wave3.py --char suzu --event suzu_c1
  python3 tools/gen_wave3.py --char suzu
  python3 tools/gen_wave3.py --all
"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_wave1 as base  # noqa: E402
from wave3_data import CHARACTERS, OUTLINES  # noqa: E402
base.WAVE_TAG = "wave3"
base.CHARACTERS.update(CHARACTERS)
base.OUTLINES.update(OUTLINES)
base.DSL = base.DSL.replace(
    "- 第1波の立ち絵あり: mio, megumi, kotoko, honoka（表情6種・衣装2種）。suzu/tsumugi/makoto は normal のみ。",
    "- 第3波の立ち絵: suzu, koharu, hinata, nagisa（表情6種・衣装2種）。既存の12名も表情6種・衣装2種。makoto は normal のみ。",
)
if __name__ == "__main__":
    base.main()
