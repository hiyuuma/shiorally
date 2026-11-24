#!/usr/bin/env python3
"""Story DSL linter for スマッシュ・ガールズ. Usage: lint_story.py FILE [FILE...]"""
import re
import sys

HEROINES = {"sakura", "akane", "fuko", "yui", "mio", "megumi", "kotoko", "honoka",
            "tsumugi", "rio", "hiyori", "chikane", "suzu", "koharu", "hinata", "nagisa"}
SUPPORT_SPRITES = {"makoto"}
SPRITES = HEROINES | SUPPORT_SPRITES
VOICE_ONLY = {"takumi", "yoshino",
              "shiho", "renka", "announcer", "all", "unknown"}
SPEAKERS = {"narr", "you"} | SPRITES | VOICE_ONLY
EXPRS = {"normal", "smile", "sad", "worried", "shy", "focus"}
OUTFITS = {"uniform", "sport"}
BGS = {"gym_day", "gym_evening", "clubroom", "classroom", "classroom_evening", "road", "road_sunset", "community",
       "yunagi_gym", "camp", "camp_night", "arena", "black"}
CGS = {"cg_sakura_r", "cg_sakura_f", "cg_akane_r", "cg_akane_f", "cg_fuko_r", "cg_fuko_f", "cg_yui_r", "cg_yui_f",
       "cg_sakura_d", "cg_akane_d", "cg_fuko_d", "cg_yui_d",
       "cg_mio_r", "cg_mio_f", "cg_mio_d", "cg_megumi_r", "cg_megumi_f", "cg_megumi_d",
       "cg_kotoko_r", "cg_kotoko_f", "cg_kotoko_d", "cg_honoka_r", "cg_honoka_f", "cg_honoka_d",
       "cg_tsumugi_r", "cg_tsumugi_f", "cg_tsumugi_d", "cg_rio_r", "cg_rio_f", "cg_rio_d",
       "cg_hiyori_r", "cg_hiyori_f", "cg_hiyori_d", "cg_chikane_r", "cg_chikane_f", "cg_chikane_d",
       "cg_suzu_r", "cg_suzu_f", "cg_suzu_d", "cg_koharu_r", "cg_koharu_f", "cg_koharu_d",
       "cg_hinata_r", "cg_hinata_f", "cg_hinata_d", "cg_nagisa_r", "cg_nagisa_f", "cg_nagisa_d"}
BGMS = {"title", "daily", "practice", "intimate", "match", "match_close", "none"}
SES = {"confirm", "notify", "hit", "point", "game", "team", "skill", "day"}
PLAYERS = {"sakura", "megumi", "suzu", "tsumugi", "mio", "kotoko", "rio", "hiyori", "chikane", "koharu", "hinata",
           "nagisa"}
STATS = {"serve", "receive", "drive", "block", "cut", "finish", "footwork", "stamina", "tactics", "adapt", "focus",
         "calm"}
POS = {"left", "center", "right"}

LINE_DIALOGUE = re.compile(r"^([a-z_]+)(?:\((\w+)\))?:\s*(.+)$")
RE_LABEL = re.compile(r"^:([A-Z0-9_]+)$")
RE_COND = [
    re.compile(r"^(bond|trust) (sakura|akane|fuko|yui|mio|megumi|kotoko|honoka)>=(\d+)$"),
    re.compile(r"^team>=(\d+)$"),
    re.compile(r"^!?flag ([a-z0-9_]+)$"),
]


class Linter:
    def __init__(self, path):
        self.path = path
        self.errors = []
        self.warns = []
        self.chars = 0

    def err(self, n, msg):
        self.errors.append(f"{self.path}:{n}: ERROR {msg}")

    def warn(self, n, msg):
        self.warns.append(f"{self.path}:{n}: warn {msg}")

    def check_effect(self, n, cmd, labels_used):
        cmd = cmd.strip()
        if not cmd:
            return
        p = cmd.split()
        k = p[0]
        num = lambda s: re.fullmatch(r"[+-]\d+", s)
        if k == "goto":
            if len(p) != 2:
                self.err(n, f"goto syntax: {cmd}")
            else:
                labels_used.append((n, p[1]))
        elif k in ("bond", "trust"):
            if len(p) != 3 or p[1] not in HEROINES or not num(p[2]):
                self.err(n, f"{k} syntax: {cmd}")
            elif int(p[2]) > 8:
                self.warn(n, f"large {k} gain: {cmd}")
        elif k == "stat":
            if len(p) != 4 or p[1] not in PLAYERS or p[2] not in STATS or not num(p[3]):
                self.err(n, f"stat syntax: {cmd}")
            elif abs(int(p[3])) > 3:
                self.warn(n, f"large stat change: {cmd}")
        elif k == "team":
            if len(p) != 2 or not num(p[1]):
                self.err(n, f"team syntax: {cmd}")
        elif k == "fatigue":
            if len(p) != 3 or p[1] not in PLAYERS or not num(p[2]):
                self.err(n, f"fatigue syntax: {cmd}")
        elif k == "flag":
            if len(p) != 2 or not re.fullmatch(r"[a-z0-9_]+", p[1]):
                self.err(n, f"flag syntax: {cmd}")
        else:
            self.err(n, f"unknown effect command: {cmd}")

    def lint(self):
        with open(self.path, encoding="utf-8") as f:
            lines = f.read().split("\n")
        events = {}
        cur = None
        labels, used = {}, []
        for i, raw in enumerate(lines, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("@event"):
                if cur is not None:
                    self.finish(cur, labels, used)
                parts = line.split()
                if len(parts) != 2 or not re.fullmatch(r"[a-z0-9_]+", parts[1]):
                    self.err(i, f"bad @event line: {line}")
                    cur = "?"
                else:
                    cur = parts[1]
                    if cur in events:
                        self.err(i, f"duplicate event id {cur}")
                    events[cur] = 0
                labels, used = {}, []
                continue
            if cur is None:
                self.err(i, "content before first @event")
                continue
            if re.search(r"[\U0001F000-\U0001FFFF\u2600-\u27BF\uFF61-\uFF9F]", line):
                self.err(i, "emoji / halfwidth kana not allowed")
            if re.search(r"[\u2460-\u24FF]", line):
                self.err(i, "circled numbers not allowed")
            m = RE_LABEL.match(line)
            if m:
                if m.group(1) in labels:
                    self.err(i, f"duplicate label {m.group(1)}")
                labels[m.group(1)] = i
                continue
            if line == "choice":
                continue
            if line.startswith(">"):
                body = line[1:].strip()
                if "=>" not in body:
                    self.err(i, "choice needs '=>'")
                    continue
                label, eff = body.split("=>", 1)
                if not label.strip():
                    self.err(i, "empty choice text")
                if len(label.strip()) > 34:
                    self.warn(i, f"long choice text ({len(label.strip())} chars)")
                for e in eff.split(";"):
                    self.check_effect(i, e, used)
                continue
            m = LINE_DIALOGUE.match(line)
            if m and (m.group(1) in SPEAKERS or m.group(1) == "title"):
                who, ex, text = m.group(1), m.group(2), m.group(3)
                if who == "title":
                    continue
                if ex and ex not in EXPRS:
                    self.err(i, f"bad expression {ex}")
                if ex and who not in HEROINES:
                    self.err(i, f"expression only for heroines (sakura/akane/fuko/yui): {who}")
                if "=>" in text or "|" in text or ";" in text:
                    self.err(i, "text contains reserved token (=> | ;)")
                if len(text) > 60:
                    self.warn(i, f"long line ({len(text)} chars)")
                self.chars += len(text)
                events[cur] += len(text)
                continue
            p = line.split()
            k = p[0]
            if k == "bg":
                if len(p) != 2 or p[1] not in BGS:
                    self.err(i, f"bad bg: {line}")
            elif k == "cg":
                if len(p) != 2 or p[1] not in CGS:
                    self.err(i, f"bad cg: {line}")
            elif k == "bgm":
                if len(p) != 2 or p[1] not in BGMS:
                    self.err(i, f"bad bgm: {line}")
            elif k == "se":
                if len(p) != 2 or p[1] not in SES:
                    self.err(i, f"bad se: {line}")
            elif k in ("cgoff", "hideall", "shake", "flash", "end"):
                if len(p) != 1:
                    self.err(i, f"{k} takes no arguments")
            elif k == "show":
                if len(p) not in (3, 4) or p[1] not in SPRITES or p[2] not in EXPRS or (len(p) == 4 and p[3] not in POS):
                    self.err(i, f"bad show: {line}")
                elif p[1] in SUPPORT_SPRITES and p[2] != "normal":
                    self.err(i, f"support sprite {p[1]} only has 'normal'")
            elif k == "expr":
                if len(p) != 3 or p[1] not in HEROINES or p[2] not in EXPRS:
                    self.err(i, f"bad expr: {line}")
            elif k == "outfit":
                if len(p) != 3 or p[1] not in HEROINES or p[2] not in OUTFITS:
                    self.err(i, f"bad outfit: {line}")
            elif k == "hide":
                if len(p) != 2 or p[1] not in SPRITES:
                    self.err(i, f"bad hide: {line}")
            elif k == "wait":
                if len(p) != 2 or not re.fullmatch(r"\d+(\.\d+)?", p[1]):
                    self.err(i, f"bad wait: {line}")
            elif k == "goto":
                self.check_effect(i, line, used)
            elif k == "if":
                m2 = re.match(r"^if (.+) goto ([A-Z0-9_]+)$", line)
                if not m2:
                    self.err(i, f"bad if: {line}")
                else:
                    cond = m2.group(1).strip()
                    if not any(r.match(cond) for r in RE_COND):
                        self.err(i, f"bad condition: {cond}")
                    used.append((i, m2.group(2)))
            elif k in ("bond", "trust", "stat", "team", "fatigue", "flag"):
                self.check_effect(i, line, used)
            else:
                self.err(i, f"unrecognized line: {line[:50]}")
        if cur is not None:
            self.finish(cur, labels, used)
        if not events:
            self.err(0, "no events found")
        return events

    def finish(self, ev, labels, used):
        for n, lab in used:
            if lab not in labels:
                self.err(n, f"[{ev}] goto/if target label '{lab}' not found")


def main():
    total_err = 0
    for path in sys.argv[1:]:
        lt = Linter(path)
        events = lt.lint()
        for w in lt.warns:
            print(w)
        for e in lt.errors:
            print(e)
        print(f"{path}: {len(events)} events, {lt.chars} chars, {len(lt.errors)} errors, {len(lt.warns)} warnings")
        for k, v in events.items():
            print(f"  {k}: {v} chars")
        total_err += len(lt.errors)
    sys.exit(1 if total_err else 0)


if __name__ == "__main__":
    main()
