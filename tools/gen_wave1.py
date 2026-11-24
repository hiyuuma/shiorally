#!/usr/bin/env python3
"""第1波（mio/megumi/kotoko/honoka）の28イベントをDSLで生成する。
使い方:
  python3 tools/gen_wave1.py --char mio --event mio_c1   # 1本だけ
  python3 tools/gen_wave1.py --char mio                  # 澪の28本
  python3 tools/gen_wave1.py --all                       # 4人×28本
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

from openai import OpenAI

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data_src"
MODEL = os.environ.get("WAVE1_MODEL", "gemini-3.8-flash")
WAVE_TAG = os.environ.get("WAVE_TAG", "wave1")
client = OpenAI()

SYSTEM = """あなたは全年齢向け学園卓球ADV『スマッシュ・ガールズ』のシナリオライターです。
日本語で、指定されたイベント1本だけを、指定のDSL形式で出力してください。
出力は @event 行から始め、コードフェンス・説明・見出し・Markdownを一切付けないでください。
恋愛は健全な高校生同士のものとして描き、キス・抱擁・性的描写・身体の対象化は禁止です。
身体接触は手をつなぐ・握手・ハイタッチ・肩を軽く叩くまでです。"""

WORLD = """## 世界と禁止事項
- 舞台は兵庫県の海辺、県立汐風高校女子卓球部。主人公は高瀬一毅（2年・学生コーチ、右利きの元選手、利き腕を骨折してリハビリ中）。
- 正式な監督は篠宮真琴先生。一毅は技術指導を任されているが、登録・引率・最終責任は真琴先生。
- 期間は4月〜翌3月。夏の県予選・全国が山場だが、夏に負けても物語は続く。
- 恋愛は相手の意思を尊重する。フラグを立てる時以外、付き合っている前提で書かない。
- 試合結果を捏造しない。大会の勝敗はゲーム側のフラグに従うため、このイベントでは具体的な勝敗を断定しない（「夏の結果」は曖昧に受け止める）。
- 説教臭い台詞、過度な泣き、暴力、病名の断定、怪我の悪化を書かない。
- 1行は全角45字程度。長い台詞は分ける。"""

DSL = """## DSLの最小規則
- 1行1命令。`@event ID` で開始。`title: 4月2日　放課後の体育館` を必ず1行。
- 背景 `bg gym_day` など。BGM `bgm daily` など。衣装 `outfit mio sport`。
- 立ち絵 `show mio normal center`、表情変更 `mio(smile): 台詞`、`expr mio smile`、`hide mio`、`hideall`。
- 地の文 `narr: ...`、主人公の台詞/心の声 `you: ...`。
- 選択肢:
```
choice
> 「台詞」 => bond mio +5; trust mio +3; goto A
> 「台詞」 => bond mio +3; trust mio +2
:A
narr: ...
```
- 選択肢は2〜3個。最良 +5〜7、中 +3〜4、控えめ +1〜2。bond/trust は必ず指定キャラID。
- 分岐は必ず合流させる。`goto` の飛び先ラベルを必ず定義する。
- 効果は選択肢内の `=>` の後に `;` 区切りで書く。単独行でもよい。
- フラグ `flag g_mio` など。`if flag confess_ok goto YES` も使える。
- 表情は normal/smile/sad/worried/shy/focus のみ。衣装は uniform/sport のみ。
- 使用可能な背景: gym_day, gym_evening, clubroom, classroom, classroom_evening, road, road_sunset, community, yunagi_gym, camp, camp_night, arena, black。
- 使用可能な話者: narr, you, sakura, akane, fuko, yui, mio, megumi, kotoko, honoka, suzu, tsumugi, makoto, rio, hiyori, chikane, koharu, hinata, nagisa, takumi, yoshino, shiho, renka, announcer, all, unknown。
- 第1波の立ち絵あり: mio, megumi, kotoko, honoka（表情6種・衣装2種）。suzu/tsumugi/makoto は normal のみ。
- CGは指定された時だけ `cg cg_mio_r` のように使う。`cgoff` で戻る。"""

CHARACTERS = {
    "mio": {
        "voice": "落ち着いた標準語。語尾は「〜ね」「〜よ」「〜んだ」。女性的な「〜わ」「〜のよ」「〜からよ」や過度な敬語は使わない。一毅を必ず「高瀬くん」と呼ぶ（「コーチ」と呼ばない）。",
        "voice_ban": "あんた／わね／わよ／のよ／かしら／高瀬コーチ",
        "call": "澪先輩",
        "name": "御影 澪",
        "section": """### 御影 澪（みかげ みお）／ C02 ／ 話者ID `mio`
- 汐風高校3年、女子卓球部主将。右利きのカウンター型。一毅を学生コーチに推薦した人物。
- 外見: 黒髪の低いポニーテール、細いヘアピン、落ち着いた目元。汐風ユニフォーム（紺×ミント）。
- 穏やかで判断が早い。部を全国へ導きたい一方、自分の不調まで隠して背負い込む。選手の意思を置き去りにする指導にははっきり異を唱える。
- 親友のめぐみとは、団体の勝利と個人の挑戦をめぐってぶつかる。琴子とは長く組んできた仲間。夕凪の茜とは主将同士で悩みを相談できる。真琴先生とは責任感が似ている。
- 口調: 落ち着いた標準語。一毅を「高瀬くん」。結論から話し、迷いを言葉にする時だけ少し間が空く。
  - 「高瀬くん、結論から話すね。今日のメニュー、私は反対」
  - 「みんなの望みを聞かないまま決めるのが、いちばん怖いんだ」
  - 「……自分の不調を、隠してた。主将だからって、言い訳にはできないよね」
- 成長の軸: 主将として決めることと、自分の弱さを開示することを両立する。部の願いを聞き、自分の願いも諦めない。
- 恋愛: 推薦したコーチと主将という立場から、対等な二人へ。自分の不調や進路を隠さず話せる相手になる。
- 友情: 部を率いる協力者として、次の代へ渡すものを一緒に考える。卒業後も競技を続けるか迷う澪の選択を、一毅は決めつけない。
- 奥義「凪のカウンター」: 相手の強打への対応を一時的に高め、返球の安定性を上げる。攻撃側の能力・配球により打ち破れる。習得の課題は、守るだけのカウンターから自分から流れを変える一歩を選ぶこと。""",
        "cg": "cg_mio",
    },
    "megumi": {
        "voice": "率直な標準語。感情を抑える時ほど語尾が短い。「〜わ」は使わない。一毅を「高瀬」または「高瀬くん」と呼ぶ。",
        "voice_ban": "あんた／わね／わよ／のよ／かしら／高瀬コーチ",
        "call": "めぐみ先輩",
        "name": "芦屋 めぐみ",
        "section": """### 芦屋 めぐみ（あしや めぐみ）／ C03 ／ 話者ID `megumi`
- 汐風高校3年、女子卓球部エース。右利きの両ハンド攻撃型。反復練習でエースになった努力家。
- 外見: 赤茶の高いポニーテール、まっすぐな眉、試合中の鋭い表情。汐風ユニフォーム（紺×ミント）。リストバンドとテーピング。
- 全国で結果を残し、大学でも卓球を続けたい。一毅の感覚的な指導に最も厳しく、自分の挑戦とチームのための起用が食い違うと正面から議論する。
- 桜から憧れられ、現役の間は席を譲らない。澪とは親友であり、起用と勝負の考えでぶつかる。星鳳の碧とは全国の強敵。
- 口調: 率直な標準語。一毅を「高瀬」または「高瀬くん」。感情を抑える時ほど語尾が短い。
  - 「感覚で言われても分からない。言葉にして」
  - 「私は、努力でここまで来た。天才のやり方を押しつけないで」
  - 「最後の夏、自分の挑戦を諦めたくない。……わがまま？」
- 成長の軸: 努力の過程を自分と他人に説明し、団体の勝利と個人の挑戦を同じ言葉で語れるエースになる。
- 恋愛: 指導者と選手の線を引きながら、互いの競技人生を尊重する恋人へ。試合の起用を交際の見返りにしない。
- 友情: 言葉にできない感覚を補い合う、競技者同士の友人。引退後も大学卓球の話を続ける。
- 奥義「積み重ねの連打」: 連続する攻撃機会で両ハンドの安定性を高める。準備不足や疲労時は連続性が下がる。習得の課題は、一本の強打ではなく次の一本へつなぐ足と準備を言葉にすること。""",
        "cg": "cg_megumi",
    },
    "kotoko": {
        "voice": "静かな標準語。文を短く切り、時々乾いた冗談を混ぜる。感嘆詞は少なめ。一毅を「高瀬くん」と呼ぶ。",
        "voice_ban": "あんた／わね／わよ／のよ／かしら",
        "call": "琴子先輩",
        "name": "香枦園 琴子",
        "section": """### 香枦園 琴子（こうろえん ことこ）／ C04 ／ 話者ID `kotoko`
- 汐風高校3年、守備の要。右利きのカット主戦型。ラリーの間合いを楽しむ物静かな選手。美術好き。
- 外見: 長い黒紫の髪を片側で編む、細身の輪郭、眠そうに見える目。汐風ユニフォーム（紺×ミント）。ラケットケースに小さなスケッチブック。
- 堅実な守りに誇りを持ちながら、自分から決める一球を求める。澪とは長く組んできた仲間。ひなたとは対照的なダブルス候補。花篝の九葉とはカット型同士で守備の発想を競う。
- 口調: 静かな標準語。一言多いわけではないが、急に乾いた冗談を言う。一毅を「高瀬くん」。
  - 「……このラリー、あと十本は続けられる」
  - 「守るだけじゃ、終われない。今日は、私から決める」
  - 「その顔、面白い。……描いてもいい？」
- 成長の軸: 守備の誇りを保ったまま、自分から決める一球を選べる選手になる。
- 恋愛: 静かな時間を共有する相手から、自分の希望を言葉にする恋人へ。美術館や海辺のスケッチが二人の場所。
- 友情: 守備型同士の九葉も交え、競技の後に自分の作品と選手としての目標を話せる友人。
- 奥義「静画一閃」: カットから攻撃へ転じる好機の判断を補助する。どの球からでも攻撃できる効果にはしない。習得の課題は、相手の嫌がる一球を自分の意思で選ぶこと。""",
        "cg": "cg_kotoko",
    },
    "honoka": {
        "voice": "明るい標準語。忙しい時ほど早口で語尾が跳ねる。「〜です」「〜ます」基調。一毅を「高瀬さん」または「コーチ」と呼ぶ。",
        "voice_ban": "あんた／わね／わよ／かしら",
        "call": "白石さん",
        "name": "白石 ほのか",
        "section": """### 白石 ほのか（しらいし ほのか）／ C25 ／ 話者ID `honoka`
- 汐風高校1年、マネージャー（運営・連絡担当）。選手ではない。スポーツイベントの企画に憧れる。
- 外見: 栗色の編み込み、表情豊か、小さな手帳。汐風のジャージ。カラフルな付箋。
- 人が集まる場を作ることが好き。部内連絡や遠征準備を担うが、頼られると引き受けすぎる。楓子とはマネージャー同士で進め方が合わず衝突するが、互いの強みを理解していく。こはると同学年の相談相手。莉緒とは広報企画で協力。
- 口調: 明るい標準語。一毅を「高瀬さん」または「コーチ」。忙しい時ほど早口で、語尾が跳ねる。
  - 「はいはーい、遠征の連絡、全部わたしが回しときます！」
  - 「手伝うだけじゃなくて、わたしの企画もやらせてください」
  - 「全部引き受けると、たぶん、また倒れます。……笑わないでくださいね」
- 成長の軸: 頼まれた仕事を抱え込むだけでなく、自分の企画を実現し、人に渡すことを覚える。
- 恋愛: 世話を焼く関係から、互いの「やりたいこと」を応援する恋人へ。文化祭・地域イベントの準備が二人の時間になる。
- 友情: 運営と選手の役割を越えて、自分の夢を語れる友人。楓子・こはるとの三人の仕事術も描く。
- 奥義「みんなの準備完了」: 事前に完了した準備を前提に、試合間の休息・連絡による支援効率を高める。大会の出場資格や登録ミスを魔法のように取り消さない。習得の課題は、完璧に抱えず必要な人に仕事を渡すこと。""",
        "cg": "cg_honoka",
    },
}

# 28枠の共通ルール。summary は各キャラ固有。
SLOTS = [
    ("c1", "common", "出会い／現在を知る。卓球以外の個性。", "choice 2-3。bond/trust 最良+5/+3。"),
    ("c2", "common", "個人課題を暗示する具体的行動。", "choice 2-3。bond/trust 最良+5/+3。"),
    ("c3", "common", "課題が表に出る。本人が望みを話し始める。", "choice 2-3。bond/trust 最良+5/+3。"),
    ("c4", "common", "望みをはっきり言葉にする。ルート選択解放の決定的な場面。", "choice 2-3。bond/trust 最良+6/+4。"),
    ("s1", "common", "技能課題の発見。奥義の前段。", "choice 2-3。bond/trust +3〜5。"),
    ("s2", "common", "実演・検証して奥義を習得。最後に flag skill_<id>。", "choice 2-3。最後に flag skill_<id>。"),
    ("c5", "common", "夏を受け止める。3年生は引退後の立場。", "choice 2-3。bond/trust 最良+5/+3。"),
    ("c6", "common", "年度後半の目標を選ぶ。最後に flag g_<id>。", "choice 2-3。最後に flag g_<id>。"),
    ("msg1", "message", "春の短い連絡。", "choiceなし。8〜14行。"),
    ("msg2", "message", "初夏の短い連絡。", "choiceなし。8〜14行。"),
    ("msg3", "message", "夏の短い連絡。", "choiceなし。8〜14行。"),
    ("msg4", "message", "晩夏の短い連絡。", "choiceなし。8〜14行。"),
    ("msg5", "message", "秋の短い連絡。", "choiceなし。8〜14行。"),
    ("msg6", "message", "冬の短い連絡。", "choiceなし。8〜14行。"),
    ("r1", "romance", "ルート選択後、意識し始める。", "choice 2-3。bond/trust 最良+5/+4。"),
    ("r2", "romance", "対話。互いの弱さと望みを話す。", "choice 2-3。bond/trust 最良+6/+4。"),
    ("r3", "romance", "告白。if flag confess_ok goto YES。成功で flag dating、失敗で flag confession_failed。", "必ず `if flag confess_ok goto YES`。成功側最後に flag dating、失敗側最後に flag confession_failed。"),
    ("r4", "romance", "恋人としての選択。最後に flag couple_<id>。CG <cg>_r を使う。", "CG <cg>_r。最後に flag couple_<id>。choice 2-3。"),
    ("f1", "friendship", "友情ルートの協力。", "choice 2-3。bond/trust 最良+5/+4。"),
    ("f2", "friendship", "本音の衝突。", "choice 2-3。bond/trust 最良+6/+4。"),
    ("f3", "friendship", "対等な関係へ。", "choice 2-3。bond/trust 最良+5/+4。"),
    ("f4", "friendship", "将来の約束。最後に flag friend_pact。CG <cg>_f を使う。", "CG <cg>_f。最後に flag friend_pact。"),
    ("revise", "romance", "告白不成立後の友情見直し。12/31まで。受け入れる選択で flag revision_accepted。", "choice 2-3。受け入れる選択で flag revision_accepted。"),
    ("d1", "romance", "卒業前エピローグ。r4/f4後に一度だけ。CG <cg>_d を使う。", "CG <cg>_d。choice 2-3。"),
    ("end_r", "ending", "恋人として迎える年度末。", "CG <cg>_r を回想で使ってよい。"),
    ("end_f", "ending", "友情の約束で結ぶ年度末。", "CG <cg>_f を回想で使ってよい。"),
    ("end_open", "ending", "関係が成立しなかった時の再出発。救いのある結び。", "CGなしでもよい。"),
    ("end_true", "ending", "TRUE END。d1視聴＋bond82/trust78＋夏T2/T3。CG <cg>_d を回想で使う。", "CG <cg>_d を回想で使う。"),
]

# 各キャラの28枠の要約。キーはスロットID。
OUTLINES = {
    "mio": {
        "c1": ("4月2日　部室の推薦状", "clubroom", "一毅が学生コーチに就任した直後。澪は推薦者として、部の現状と自分の考えを短く伝える。主将としての冷静さの裏に、一人で抱えている気配。"),
        "c2": ("4月25日　誰もいない体育館", "gym_evening", "放課後、澪が一人でカウンターの反復をしている。腕の重さを隠していることに一毅が気づく。澪は「みんなには言わないで」と頼む。"),
        "c3": ("5月10日　部室のラインアップ", "clubroom", "夏の団体オーダーを話し合う。めぐみが自分の個人戦準備を優先したいと言い、澪は団体優先を譲らない。主将としての決断と、親友の望みの間で揺れる。"),
        "c4": ("5月24日　海沿いの帰り道", "road_sunset", "澪が一毅に、全国へ行きたい理由と、主将を続ける不安を話す。自分の望みを初めて言葉にする。"),
        "s1": ("6月20日　強打の壁", "gym_day", "県大会後、澪のカウンターが強打に押し返される場面を振り返る。守るだけでは流れを変えられないと気づき、踏み込むカウンターを試す。"),
        "s2": ("7月10日　凪の一歩", "gym_evening", "めぐみの強打を相手に、澪が一歩踏み込むカウンターを成功させる。奥義の手応え。最後に flag skill_mio。"),
        "c5": ("9月3日　入口から見る練習", "gym_evening", "引退後、澪は新体制の練習を入口から見る。手を出したい気持ちと任せる怖さを認め、これからは自分の競技を選ぶ番だと話す。"),
        "c6": ("10月20日　自分の一年を決める", "clubroom", "澪が卒業後の進路と競技の続け方を選ぶ。部のために決めるのではなく、自分の言葉で選ぶ。最後に flag g_mio。"),
        "msg1": ("4月8日　推薦のあとで", "black", "澪からの短い連絡。推薦した責任と、これからの練習への期待。"),
        "msg2": ("5月18日　オーダーの夜", "black", "澪からの短い連絡。ラインアップの悩みを少しだけ漏らす。"),
        "msg3": ("7月2日　夏の前", "black", "澪からの短い連絡。合宿の準備と、自分の調子について。"),
        "msg4": ("8月20日　夏の余韻", "black", "澪からの短い連絡。夏の結果を受け止め、次の代の話をする。"),
        "msg5": ("10月5日　秋の便り", "black", "澪からの短い連絡。進路の話と、部の様子。"),
        "msg6": ("12月20日　冬の約束", "black", "澪からの短い連絡。卒業までの残り時間をどう過ごすか。"),
        "r1": ("7月5日　並んで帰る", "road_sunset", "ルート選択後、澪が一毅を海沿いの帰り道に誘う。主将とコーチではない時間に、少しだけ互いを意識する。"),
        "r2": ("9月22日　凪の向こう", "community", "休日の海辺。澪が自分の不調を隠していたことを改めて謝り、一毅の怪我の話も聞く。互いの弱さを対等に話す。"),
        "r3": ("11月8日　想いを伝える", "road_sunset", "澪に想いを伝える。成功なら恋人としての一歩、失敗なら相手の意思を尊重する。"),
        "r4": ("1月12日　二人で選ぶ一年", "road_sunset", "恋人として、卒業後の進路とこれからの距離を話す。CG cg_mio_r。最後に flag couple_mio。"),
        "f1": ("7月8日　次の主将へ", "gym_day", "友情ルート。澪が一毅に、次期主将を育てる手伝いを頼む。二人で練習メニューを組み直す。"),
        "f2": ("9月25日　主将の育て方", "clubroom", "次期主将の育て方をめぐって、澪と一毅の意見がぶつかる。澪は自分が抱え込みがちだった癖を認める。"),
        "f3": ("11月10日　対等な相談相手", "gym_evening", "澪が一毅を主将でもコーチでもない相談相手として扱う。互いの役割を越えた友情。"),
        "f4": ("1月15日　部を渡す約束", "road_sunset", "卒業後も部を見守る約束をする。CG cg_mio_f。最後に flag friend_pact。"),
        "revise": ("12月10日　友達としての答え", "clubroom", "告白不成立後。澪が友達として向き合いたいと自分の言葉で話す。受け入れると flag revision_accepted。"),
        "d1": ("2月25日　卒業前の海", "road_sunset", "卒業前、澪と海沿いを歩く。一年を振り返り、次の場所でも競技を続ける決意を聞く。CG cg_mio_d。"),
        "end_r": ("3月26日　春の凪", "road_sunset", "恋人として年度末を迎える。卒業と新生活の先でも、二人で選んだ関係を続ける。"),
        "end_f": ("3月26日　主将だった友達", "road_sunset", "友情の約束で年度末を迎える。部を離れても、澪は一毅の相談相手であり続ける。"),
        "end_open": ("3月26日　それぞれの春", "road_sunset", "関係を決めきれなかった年度末。それでも澪は自分の進路を選び、一毅も次の一年へ進む。"),
        "end_true": ("3月26日　凪いだ海で", "road_sunset", "TRUE END。d1を経て、澪と一毅が互いの選択を認め合う。CG cg_mio_dを回想。"),
    },
    "megumi": {
        "c1": ("4月3日　エースの試し打ち", "gym_day", "就任翌日。めぐみが一毅の指導力を試すように、連続攻撃のメニューを求める。「感覚で言われても分からない。言葉にして」と釘を刺す。"),
        "c2": ("4月28日　残った二人", "gym_evening", "居残り練習。めぐみは反復の量でしか自分を説明できないもどかしさを漏らす。一毅に「努力を言葉にする」宿題を出す。"),
        "c3": ("5月12日　団体か、個人か", "clubroom", "夏の団体と個人戦の準備が衝突。めぐみは個人の挑戦を優先したいと言い、澪とぶつかる。一毅はどちらかを選ばせるのではなく、両立の材料を探す。"),
        "c4": ("5月26日　エースの望み", "road_sunset", "めぐみが全国で結果を残し、大学でも卓球を続けたいと話す。団体のためだけではない自分の望みを、初めて正面から言葉にする。"),
        "s1": ("6月21日　連打の途切れ", "gym_day", "県大会後、めぐみの連続攻撃が疲労で途切れる。原因を「気持ち」ではなく、足の準備と呼吸のリズムとして分解する。"),
        "s2": ("7月12日　積み重ねの一歩", "gym_evening", "めぐみが準備を整え、連続攻撃を成功させる。奥義の手応え。最後に flag skill_megumi。"),
        "c5": ("9月4日　エースの引退", "gym_evening", "引退後、めぐみは大学受験とクラブチームの話をする。競技を続ける理由を、誰かのためではなく自分の言葉で語る。"),
        "c6": ("10月22日　自分の練習計画", "classroom_evening", "めぐみが自分で練習計画を書き始める。一毅に添削を頼み、感覚ではなく言葉で組み立てる。最後に flag g_megumi。"),
        "msg1": ("4月9日　試し打ちのあと", "black", "めぐみからの短い連絡。指導の言葉を一つだけ試した報告。"),
        "msg2": ("5月19日　個人戦の申し込み", "black", "めぐみからの短い連絡。個人戦への意気込み。"),
        "msg3": ("7月3日　夏の準備", "black", "めぐみからの短い連絡。合宿で試したい連打の話。"),
        "msg4": ("8月21日　夏の手応え", "black", "めぐみからの短い連絡。夏を終えた感想と、次の目標。"),
        "msg5": ("10月6日　進路の話", "black", "めぐみからの短い連絡。大学卓球の資料を集めている。"),
        "msg6": ("12月21日　冬の練習", "black", "めぐみからの短い連絡。卒業までの練習予定。"),
        "r1": ("7月6日　居残りの理由", "road_sunset", "ルート選択後、めぐみが一毅を居残りに付き合わせる。練習の後に、少しだけ私的な話をする。"),
        "r2": ("9月24日　努力の言葉", "community", "休日のカフェ。めぐみが「努力でエースになった自分」への焦りを話す。一毅も自分の怪我と向き合う。"),
        "r3": ("11月9日　まっすぐに", "gym_evening", "めぐみに想いを伝える。成功なら恋人としての一歩、失敗なら相手の意思を尊重する。"),
        "r4": ("1月14日　競技と恋人", "road_sunset", "恋人として、試合の起用と関係を混ぜないことを確認する。CG cg_megumi_r。最後に flag couple_megumi。"),
        "f1": ("7月9日　桜の指導", "gym_day", "友情ルート。めぐみが桜の指導を一毅に任せ、自分は自分の練習に集中する。互いの役割を認める。"),
        "f2": ("9月26日　エースのわがまま", "clubroom", "引退後の進路をめぐり、めぐみと一毅が衝突。めぐみは「わがまま」と言われることを怖れている。"),
        "f3": ("11月12日　対等な競技者", "gym_evening", "めぐみが一毅を元天才ではなく、競技を語れる友人として扱う。"),
        "f4": ("1月16日　またコートで", "road_sunset", "大学でも卓球を続けるめぐみと、再会を約束する。CG cg_megumi_f。最後に flag friend_pact。"),
        "revise": ("12月11日　友達としての答え", "clubroom", "告白不成立後。めぐみが友達として向き合いたいと話す。受け入れると flag revision_accepted。"),
        "d1": ("2月26日　最後の居残り", "gym_evening", "卒業前、めぐみと最後の居残り練習。一年の積み重ねを振り返る。CG cg_megumi_d。"),
        "end_r": ("3月26日　春のコート", "road_sunset", "恋人として年度末を迎える。めぐみは新しい場所でも競技を続ける。"),
        "end_f": ("3月26日　競技者の友人", "road_sunset", "友情の約束で年度末を迎える。めぐみと一毅は、競技を通じた友人として続く。"),
        "end_open": ("3月26日　それぞれの試合", "road_sunset", "関係を決めきれなかった年度末。めぐみは自分の試合へ、一毅は次の一年へ進む。"),
        "end_true": ("3月26日　積み重ねの先", "road_sunset", "TRUE END。d1を経て、めぐみと一毅が互いの努力を認め合う。CG cg_megumi_dを回想。"),
    },
    "kotoko": {
        "c1": ("4月4日　スケッチブックの部員", "clubroom", "琴子が部室でラケットのスケッチをしている。一毅にラリーを申し込み、守備の間合いを見せる。"),
        "c2": ("4月29日　終わらないラリー", "gym_evening", "琴子は何十本も返すが、最後の一球を決めきれない。自分から決めることへの苦手意識が表に出る。"),
        "c3": ("5月14日　ひなたとのダブルス", "gym_day", "琴子とひなたのダブルス実験。琴子の慎重さとひなたの自由さが噛み合わず、琴子が指示しすぎる。"),
        "c4": ("5月28日　私の一球", "road_sunset", "琴子が、守るだけではなく自分の意思で決める一球が欲しいと話す。美術と卓球の両方を諦めないとも言う。"),
        "s1": ("6月22日　読まれたカット", "gym_day", "県大会後、琴子のカットが読まれ始めたことを振り返る。同じ守り方ではなく、変化をつける必要に気づく。"),
        "s2": ("7月14日　静画一閃", "gym_evening", "琴子がカットから攻撃へ転じる一球を成功させる。奥義の手応え。最後に flag skill_kotoko。"),
        "c5": ("9月5日　引退後のスケッチ", "clubroom", "引退後、琴子は美術の道と競技の続け方を考える。守備型としての自分の誇りを振り返る。"),
        "c6": ("10月24日　展示と試合の秋", "community", "琴子が小さな作品展示と秋季大会の両方を選ぶ。自分から決める一球を、生活の中でも選ぶ。最後に flag g_kotoko。"),
        "msg1": ("4月10日　ラリーのあと", "black", "琴子からの短い連絡。スケッチの話。"),
        "msg2": ("5月20日　ダブルスの夜", "black", "琴子からの短い連絡。ひなたとの練習の感想。"),
        "msg3": ("7月4日　夏のスケッチ", "black", "琴子からの短い連絡。合宿所の風景を描いた。"),
        "msg4": ("8月22日　夏の余白", "black", "琴子からの短い連絡。夏の結果と、次の作品の話。"),
        "msg5": ("10月7日　秋の展示", "black", "琴子からの短い連絡。展示の準備と試合の両立。"),
        "msg6": ("12月22日　冬の色", "black", "琴子からの短い連絡。卒業制作と最後の試合。"),
        "r1": ("7月7日　海辺のスケッチ", "road_sunset", "ルート選択後、琴子が一毅を海辺のスケッチに誘う。言葉少ない時間を共有する。"),
        "r2": ("9月27日　静かな望み", "community", "琴子が、自分の作品と選手としての目標を話す。一毅はどちらも選んでいいと言う。"),
        "r3": ("11月11日　一閃の想い", "road_sunset", "琴子に想いを伝える。成功なら恋人としての一歩、失敗なら相手の意思を尊重する。"),
        "r4": ("1月17日　二人の作品", "road_sunset", "恋人として、卒業後の美術と卓球の話をする。CG cg_kotoko_r。最後に flag couple_kotoko。"),
        "f1": ("7月10日　ひなたと三人", "gym_day", "友情ルート。琴子がひなたとのダブルスを一毅と一緒に組み直す。"),
        "f2": ("9月28日　守るだけの誇り", "clubroom", "琴子が「守備型のままでは勝てない」という周囲の声に揺れる。一毅と本音でぶつかる。"),
        "f3": ("11月14日　自分の間合い", "gym_evening", "琴子が守備の誇りを保ったまま、自分から決める一球を選ぶ。"),
        "f4": ("1月18日　展示の約束", "community", "卒業後の展示と試合を約束する。CG cg_kotoko_f。最後に flag friend_pact。"),
        "revise": ("12月12日　友達としての答え", "clubroom", "告白不成立後。琴子が友達として向き合いたいと話す。受け入れると flag revision_accepted。"),
        "d1": ("2月27日　卒業前の色", "community", "卒業前、琴子の小さな展示を訪ねる。一年のスケッチを振り返る。CG cg_kotoko_d。"),
        "end_r": ("3月26日　春のキャンバス", "road_sunset", "恋人として年度末を迎える。琴子は美術と競技の両方で次の場所へ進む。"),
        "end_f": ("3月26日　守備の友人", "road_sunset", "友情の約束で年度末を迎える。琴子は自分の間合いで次の作品へ進む。"),
        "end_open": ("3月26日　それぞれの色", "road_sunset", "関係を決めきれなかった年度末。琴子は自分の作品を、一毅は次の一年を選ぶ。"),
        "end_true": ("3月26日　静画の先", "road_sunset", "TRUE END。d1を経て、琴子と一毅が互いの選ぶ色を認め合う。CG cg_kotoko_dを回想。"),
    },
    "honoka": {
        "c1": ("4月5日　手帳と付箋", "clubroom", "ほのかが遠征準備と連絡を一人で回している。一毅に「手伝う人」としてだけでなく、自分の企画を聞いてほしいと話す。"),
        "c2": ("4月30日　昼食を忘れたマネージャー", "clubroom", "ほのかが仕事を抱えすぎて昼食を忘れる。一毅が気づき、仕事を分ける練習を提案する。"),
        "c3": ("5月15日　地域イベントの企画", "community", "ほのかが地域の卓球体験イベントを企画するが、楓子との段取りで衝突。全部一人でやろうとしてしまう。"),
        "c4": ("5月29日　わたしの企画", "road_sunset", "ほのかが、自分の企画を実現したいと明確に話す。マネージャーの仕事を軽く見られたくないという誇りもある。"),
        "s1": ("6月23日　準備の穴", "clubroom", "大会前、ほのかの準備表に穴が見つかる。彼女は隠して一人で直そうとする。"),
        "s2": ("7月15日　みんなの準備完了", "community", "ほのかが仕事を分担し、イベントを成功させる。奥義の手応え。最後に flag skill_honoka。"),
        "c5": ("9月6日　夏を運んだ人", "clubroom", "夏を支えたほのかが、自分の成果を振り返る。選手ではない立場での成長。"),
        "c6": ("10月25日　文化祭の企画", "community", "ほのかが文化祭で自分の企画を実現する。人に渡すことと、自分が前に出ることを両立する。最後に flag g_honoka。"),
        "msg1": ("4月11日　連絡網", "black", "ほのかからの短い連絡。遠征の連絡網を作った報告。"),
        "msg2": ("5月21日　企画書", "black", "ほのかからの短い連絡。地域イベントの企画書を書いた。"),
        "msg3": ("7月5日　夏の準備", "black", "ほのかからの短い連絡。合宿の持ち物リスト。"),
        "msg4": ("8月23日　夏の反省", "black", "ほのかからの短い連絡。夏の運営を振り返る。"),
        "msg5": ("10月8日　文化祭の準備", "black", "ほのかからの短い連絡。企画の協力者を募集している。"),
        "msg6": ("12月23日　冬のイベント", "black", "ほのかからの短い連絡。冬の地域イベントの相談。"),
        "r1": ("7月11日　祭りの下見", "community", "ルート選択後、ほのかが地域イベントの下見に一毅を誘う。仕事ではない時間を意識する。"),
        "r2": ("9月29日　必要とされたい", "community", "ほのかが「必要とされること」と「自分がしたいこと」の違いを話す。"),
        "r3": ("11月12日　わたしから", "community", "ほのかに想いを伝える。成功なら恋人としての一歩、失敗なら相手の意思を尊重する。"),
        "r4": ("1月19日　二人で企画する", "community", "恋人として、次のイベントを一緒に企画する。CG cg_honoka_r。最後に flag couple_honoka。"),
        "f1": ("7月12日　運営の分担", "clubroom", "友情ルート。ほのかが一毅に、イベントの仕事を分担する方法を相談する。"),
        "f2": ("9月30日　楓子との衝突", "clubroom", "ほのかと楓子の仕事の進め方がぶつかる。一毅はどちらの味方もしすぎない。"),
        "f3": ("11月15日　役割の外側", "community", "ほのかがマネージャーという役割を越えて、自分の夢を語る。"),
        "f4": ("1月20日　来年も続くイベント", "community", "来年度も続く地域イベントを一緒に立ち上げる約束をする。CG cg_honoka_f。最後に flag friend_pact。"),
        "revise": ("12月13日　友達としての答え", "clubroom", "告白不成立後。ほのかが友達として向き合いたいと話す。受け入れると flag revision_accepted。"),
        "d1": ("2月28日　一年目の企画書", "community", "年度末、ほのかの一年分の企画書を振り返る。失敗した企画も含め、彼女が自分の言葉で次年度の目標を書く。CG cg_honoka_d。"),
        "end_r": ("3月26日　春のイベント", "community", "恋人として年度末を迎える。ほのかは次の企画へ進む。"),
        "end_f": ("3月26日　運営の友人", "community", "友情の約束で年度末を迎える。ほのかは自分の企画を続ける。"),
        "end_open": ("3月26日　それぞれの企画", "community", "関係を決めきれなかった年度末。ほのかは次のイベントを、一毅は次の一年を選ぶ。"),
        "end_true": ("3月26日　みんなの場所", "community", "TRUE END。d1を経て、ほのかと一毅が人の輪を作る。CG cg_honoka_dを回想。"),
    },
}


def slot_map(char_id):
    out = {}
    for slot, kind, _role, _must in SLOTS:
        title, bg, summary = OUTLINES[char_id][slot]
        out[slot] = {"id": f"{char_id}_{slot}", "slot": slot, "kind": kind, "title": title, "bg": bg,
                     "summary": summary, "must": _must}
    return out


def previous_next(char_id, slot):
    ids = [s[0] for s in SLOTS]
    i = ids.index(slot)
    prev = ""
    nxt = ""
    if i > 0:
        p = ids[i - 1]
        prev = f"{char_id}_{p}: {OUTLINES[char_id][p][2]}"
    if i + 1 < len(ids):
        n = ids[i + 1]
        nxt = f"{char_id}_{n}: {OUTLINES[char_id][n][2]}"
    return prev, nxt


def build_prompt(char_id, slot, history="", tail=""):
    ch = CHARACTERS[char_id]
    ev = slot_map(char_id)[slot]
    prev, nxt = previous_next(char_id, slot)
    must = ev["must"].replace("<id>", char_id).replace("<cg>", ch["cg"])
    kind = ev["kind"]
    if kind == "message":
        length = "10〜16行（280〜420字）"
    elif kind == "ending":
        length = "30〜45行（1200〜1700字）"
    elif kind in ("romance", "friendship"):
        length = "30〜42行（1100〜1400字）"
    else:
        length = "26〜36行（900〜1200字）"
    extra = ""
    if slot in ("c1", "c2", "c3", "c4", "c5", "c6", "s1", "s2", "r1", "r2", "r4", "f1", "f2", "f3", "f4", "revise", "d1"):
        extra = "必ず choice を1回入れ、2〜3個の選択肢を作る。選択肢の効果は必ずこのキャラの bond/trust にする。各選択肢は別ラベルへ分岐し、直後の反応を変えてから合流する。goto先のラベルは必ず本文中に `:ラベル` として書き、分岐の最後は `goto MERGE`、最後に `:MERGE` を置く。"
    if slot == "r3":
        extra = "必ず `if flag confess_ok goto YES` を入れる。YES側の最後に `flag dating`、失敗側の最後に `flag confession_failed`。choice は告白の言葉を選ぶ2〜3個。"
    if slot == "r4":
        extra = f"必ず `cg {ch['cg']}_r` を使い、最後に `flag couple_{char_id}`。"
    if slot == "f4":
        extra = f"必ず `cg {ch['cg']}_f` を使い、最後に `flag friend_pact`。"
    if slot == "d1":
        extra = f"必ず `cg {ch['cg']}_d` を使う。"
    if slot == "end_true":
        extra = f"`cg {ch['cg']}_d` を回想として使う。"
    if slot == "s2":
        extra = f"最後に `flag skill_{char_id}`。"
    if slot == "c6":
        extra = f"最後に `flag g_{char_id}`。"
    if slot in ("end_r", "end_f", "end_open", "end_true"):
        extra = "結末イベントなので choice を入れない。静かな余韻と、次の季節への一歩で終える。"
    req, allowed = event_flags(char_id, slot)
    flag_note = "なし（フラグを追加しない）" if not allowed else "、".join(sorted(allowed))
    style = """## 文体と品質の絶対条件
- 1行は全角45字以内。長い文は意味の切れ目で改行し、1行1文にする。行の途中で折り返さない。
- 地の文（narr）は短い現在形。主人公は「一毅」と書く。一毅の一人称は「俺」。説明より、手・目・息・音・間などの具体で描く。
- 台詞の外側に「」を付けない（画面が話者名と本文を分けて表示するため）。
- 台詞はその人物の語彙とリズムで書く。汎用的な励まし・説教・「頑張って」「大丈夫」の連発を避ける。
- このイベントで関係が変わる小さなきっかけを一つだけ描く。大きな事件を詰め込まない。
- 夏の大会の勝敗・順位・対戦相手を断定しない（ゲームの結果と矛盾するため）。「夏が終わった」「最後の夏だった」程度にする。
- 3年生（澪・めぐみ・琴子）は9月以降、現役部員ではない。練習を仕切らない。
- 衣装は背景に合わせる。部室・教室・通学路・地域＝制服（uniform）、体育館・合宿・大会＝ジャージ／ユニフォーム（sport）、black＝衣装指定なし。
- 身体接触は手をつなぐ・握手・ハイタッチ・肩を軽く叩くまで。キス・抱擁・性的描写は禁止。
- 語尾と比喩の重複を避ける。同じ「〜みたいだ」を3回以上使わない。
- bgmは title / daily / practice / intimate / match / match_close / none のいずれかだけを使う。
"""
    return f"""{WORLD}

{style}

{DSL}

{ch['section']}

## 今回のイベント
- ID: {ev['id']}
- 種類: {kind}
- タイトル: {ev['title']}
- 背景: {ev['bg']}
- 要約: {ev['summary']}
- 必須: {must}
- 分量: {length}
- 前のイベント: {prev if prev else 'なし（この人物の最初のイベント）'}
- 次のイベント: {nxt if nxt else 'なし'}
- 一毅からこの人物への呼称: {ch['call']}
- 話し方の禁則: {ch['voice']}
- 使用禁止の語尾・呼称: {ch['voice_ban']}
- 使用してよいフラグ: {flag_note}
- 追加指示: {extra}

## これまでの流れ（矛盾しない）
{history if history else 'なし（この人物の最初のイベント）'}

## 直前の会話（声と間を合わせる。内容をそのまま繰り返さない）
{tail if tail else 'なし'}

## 出力
`@event {ev['id']}` から始め、`title:`、`bgm`、`bg`、`outfit`、`show` を必要に応じて使い、自然な会話と地の文で1イベントを完結させてください。
本文は必ず1100字以上（メッセージは300字以上、結末は1200字以上）。要約やあらすじで終わらせず、具体的な動作・視線・間・音を入れ、場面の始まりから終わりまでを描いてください。
出力はDSLのみ。コードフェンス、説明、見出し、空の選択肢、未定義ラベルを禁止します。
"""


def lint_text(text, tmp_path):
    tmp_path.write_text(text, encoding="utf-8")
    r = subprocess.run([sys.executable, str(ROOT / "tools/lint_story.py"), str(tmp_path)],
                       capture_output=True, text=True)
    return r.returncode == 0, (r.stdout + r.stderr).strip()


def clean(text):
    text = text.strip()
    text = re.sub(r"^```[a-zA-Z]*\s*", "", text)
    text = re.sub(r"\s*```$", "", text)
    # 最初の @event より前を落とす
    m = re.search(r"^@event\s+\S+", text, re.M)
    if m:
        text = text[m.start():]
    return text.strip() + "\n"


def event_flags(char_id, slot):
    req = []
    allowed = set()
    if slot == "s2":
        req = ["skill_" + char_id]
    elif slot == "c6":
        req = ["g_" + char_id]
    elif slot == "r4":
        req = ["couple_" + char_id]
    elif slot == "f4":
        req = ["friend_pact"]
    elif slot == "r3":
        allowed = {"dating", "confession_failed"}
    elif slot == "revise":
        allowed = {"revision_accepted"}
    allowed |= set(req)
    return req, allowed


PREFIX_RE = re.compile(
    r"^(@event\b|title:|bgm\b|bg\b|outfit\b|show\b|hide\b|hideall\b|cg\b|cgoff\b|"
    r"choice\b|>|:|goto\b|if\b|flag\b|bond\b|trust\b|stat\b|team\b|sfx\b|wait\b|"
    r"shake\b|flash\b|expr\b|narr:|you:|[a-z_]+(?:\([a-z_]+\))?:)"
)
DIALOG_RE = re.compile(r"^([a-z_]+(?:\([a-z_]+\))?:\s*)(.*)$")


def _split_long(line, limit=54):
    if line.startswith(">") or line.startswith(":") or line.startswith("@"):
        return [line]
    m = DIALOG_RE.match(line)
    if not m:
        return [line]
    prefix, body = m.group(1), m.group(2)
    if prefix.split(":")[0] in {"title", "bgm", "bg", "outfit", "show", "hide", "hideall", "cg", "cgoff", "choice", "goto", "if", "flag", "bond", "trust", "stat", "team", "sfx", "wait", "shake", "flash", "expr"}:
        return [line]
    out = []
    while len(body) > limit:
        cut = -1
        for i, ch in enumerate(body[:limit + 1]):
            if ch in "、。！？":
                cut = i + 1
        if cut < 18:
            cut = limit
        out.append(prefix + body[:cut].strip())
        body = body[cut:].strip()
    if body:
        out.append(prefix + body)
    return out


def normalize_text(text, char_id, slot):
    text = clean(text)
    req, allowed = event_flags(char_id, slot)
    lines = []
    for raw in text.splitlines():
        line = raw.rstrip().replace("\u3000", " ").strip()
        if not line:
            continue
        if line.startswith("```"):
            continue
        if not PREFIX_RE.match(line) and lines:
            # 折り返された地の文・台詞は前の行へ戻す
            lines[-1] = lines[-1] + line
            continue
        line = re.sub(r"^(bgm|bg|outfit|show|hide|cg|sfx|wait):\s*", r"\1 ", line)
        if line.startswith("bgm "):
            name = line.split(None, 1)[1].strip()
            if name not in {"title", "daily", "practice", "intimate", "match", "match_close", "none"}:
                line = "bgm intimate" if slot in ("end_r", "end_f", "end_open", "end_true") else "bgm daily"
        if line.startswith("flag "):
            name = line.split(None, 1)[1].strip()
            if name not in allowed:
                continue
        if re.match(r"^trust\s+\+\d+", line):
            line = re.sub(r"^trust\s+", f"trust {char_id} ", line, count=1)
        m = DIALOG_RE.match(line)
        if m:
            prefix, body = m.group(1), m.group(2)
            if body.startswith("「") and body.endswith("」"):
                body = body[1:-1]
            if prefix.startswith("you:"):
                body = body.replace("僕", "俺")
            for bad, good in (("高瀬コーチ", "高瀬さん"), ("あんた", "あなた"), ("かしら", "かな"), ("のよ", "の"), ("わよ", "よ"), ("わね", "ね")):
                body = body.replace(bad, good)
            line = prefix + body
        lines.append(line)
    # 長い行を画面幅に合わせて分割
    split = []
    for line in lines:
        split.extend(_split_long(line))
    # 必須フラグが末尾に無ければ補う（r3は構造検査で別扱い）
    if slot != "r3":
        for f in req:
            if not any(l.strip() == "flag " + f for l in split):
                split.append("flag " + f)
    return "\n".join(split).strip() + "\n"


SPEAKER_IDS = {"narr", "you", "sakura", "akane", "fuko", "yui", "mio", "megumi", "kotoko", "honoka", "suzu", "tsumugi", "makoto", "rio", "hiyori", "chikane", "koharu", "hinata", "nagisa", "takumi", "yoshino", "shiho", "renka", "announcer", "all", "unknown"}


def body_chars(text):
    total = 0
    for line in text.splitlines():
        m = re.match(r"^([a-z_]+)(?:\([a-z_]+\))?:\s*(.*)$", line)
        if m and m.group(1) in SPEAKER_IDS:
            total += len(m.group(2))
    return total


CHOICE_SLOTS = {"c1", "c2", "c3", "c4", "c5", "c6", "s1", "s2", "r1", "r2", "r3", "r4", "f1", "f2", "f3", "f4", "revise", "d1"}


def validate_event(text, char_id, slot):
    tmp = ROOT / "data_src" / f".tmp_{char_id}_{slot}.txt"
    ok, report = lint_text(text, tmp)
    if tmp.exists():
        tmp.unlink()
    problems = []
    if not ok:
        problems.append(report)
    req, _ = event_flags(char_id, slot)
    for f in req:
        if not re.search(r"^flag\s+%s\s*$" % re.escape(f), text, re.M):
            problems.append(f"missing required flag: {f}")
    if slot == "r3":
        if "if flag confess_ok goto" not in text:
            problems.append("r3 missing `if flag confess_ok goto`")
        for f in ("dating", "confession_failed"):
            if not re.search(r"^flag\s+%s\s*$" % f, text, re.M):
                problems.append(f"r3 missing branch flag: {f}")
    if slot in ("r4", "f4", "d1", "end_true"):
        cg = CHARACTERS[char_id]["cg"] + {"r4": "_r", "f4": "_f", "d1": "_d", "end_true": "_d"}[slot]
        if ("cg " + cg) not in text:
            problems.append(f"missing CG: {cg}")
    nchars = body_chars(text)
    if slot in ("msg1", "msg2", "msg3", "msg4", "msg5", "msg6"):
        if nchars < 260:
            problems.append(f"too short: {nchars} body chars (need 260+)")
    elif slot in ("end_r", "end_f", "end_open", "end_true"):
        if nchars < 900:
            problems.append(f"too short: {nchars} body chars (need 900+)")
    elif slot in ("r1", "r2", "r3", "r4", "f1", "f2", "f3", "f4", "revise", "d1"):
        if nchars < 850:
            problems.append(f"too short: {nchars} body chars (need 850+)")
    elif nchars < 700:
        problems.append(f"too short: {nchars} body chars (need 700+)")
    if slot in CHOICE_SLOTS and not re.search(r"^choice\s*$", text, re.M):
        problems.append("missing choice block")
    if slot not in CHOICE_SLOTS and re.search(r"^choice\s*$", text, re.M):
        problems.append("choice is not allowed in this slot")
    bad = re.search(r"(キス|抱きしめ|抱擁|裸|下着|胸を触|胸元を触|身体を触|ベッド)", text)
    if bad:
        problems.append("forbidden expression: " + bad.group(1))
    for w in CHARACTERS[char_id].get("voice_ban", "").split("／"):
        if w and w in text:
            problems.append("voice ban: " + w)
    if problems:
        return False, "\n".join(problems)
    return True, ""


def history_for(char_id, group, done):
    order = []
    common = [s[0] for s in SLOTS if s[1] == "common"]
    if group in ("romance", "friendship", "end"):
        order.extend(common)
    if group == "romance":
        order.extend(["r1", "r2", "r3", "r4", "revise", "d1", "end_r"])
    elif group == "friendship":
        order.extend(["f1", "f2", "f3", "f4", "end_f"])
    elif group == "end":
        # 結末は選択ルートの出来事だけを参照する
        order.extend(["r1", "r2", "r3", "r4", "d1", "end_r", "f1", "f2", "f3", "f4", "end_f"])
    else:
        order = common
    rows = []
    for s in order:
        if s in done:
            title, _bg, summary = OUTLINES[char_id][s]
            rows.append(f"- {char_id}_{s} {title}: {summary}")
    return "\n".join(rows[-18:])


def prev_tail(done, group):
    ids = {"common": [s[0] for s in SLOTS if s[1] == "common"],
           "romance": ["r1", "r2", "r3", "r4", "revise", "d1", "end_r"],
           "friendship": ["f1", "f2", "f3", "f4", "end_f"],
           "end": ["end_open", "end_true"]}[group]
    for s in reversed(ids):
        if s in done:
            return "\n".join(done[s].strip().splitlines()[-6:])
    return ""


def generate_one(char_id, slot, history="", tail="", max_tries=6):
    prompt = build_prompt(char_id, slot, history, tail)
    last = ""
    for attempt in range(1, max_tries + 1):
        try:
            kwargs = {"model": MODEL, "messages": [{"role": "system", "content": SYSTEM}, {"role": "user", "content": prompt}], "max_completion_tokens": 6144}
            if MODEL.startswith("gpt-5") or MODEL.startswith("gpt-6"):
                kwargs["extra_body"] = {"reasoning": {"effort": "low"}}
            resp = client.chat.completions.create(**kwargs)
            raw = resp.choices[0].message.content or ""
        except Exception as e:
            last = f"API error: {e}"
            print(f"  retry {attempt}: {last}", flush=True)
            time.sleep(5)
            continue
        text = normalize_text(raw, char_id, slot)
        if not text.strip():
            last = "empty output"
            continue
        ok, report = validate_event(text, char_id, slot)
        if ok:
            return text, ""
        last = report
        print(f"  retry {attempt}: validation failed\n{report[:1400]}", flush=True)
        prompt = build_prompt(char_id, slot, history, tail) + f"\n\n## 前回のエラー（必ず直す）\n{report[:3000]}\n"
    return "", last


def write_char(char_id, force=False):
    groups = {
        "common": ["c1", "c2", "c3", "c4", "s1", "s2", "c5", "c6", "msg1", "msg2", "msg3", "msg4", "msg5", "msg6"],
        "romance": ["r1", "r2", "r3", "r4", "revise", "d1", "end_r"],
        "friendship": ["f1", "f2", "f3", "f4", "end_f"],
        "end": ["end_open", "end_true"],
    }
    ckpt = DATA / f".{WAVE_TAG}_{char_id}.json"
    done = {}
    if ckpt.exists() and not force:
        try:
            done = json.loads(ckpt.read_text(encoding="utf-8"))
        except Exception:
            done = {}
    for group, slot_ids in groups.items():
        for slot in slot_ids:
            if slot in done:
                ok, _ = validate_event(done[slot], char_id, slot)
                if ok:
                    print(f"[{char_id}] {slot} skip (checkpoint)", flush=True)
                    continue
                print(f"[{char_id}] {slot} checkpoint invalid, regenerating", flush=True)
            print(f"[{char_id}] {slot} ...", flush=True)
            text, err = generate_one(char_id, slot, history_for(char_id, group, done), prev_tail(done, group))
            if not text:
                print(f"[{char_id}] FAILED {slot}: {err}", flush=True)
                raise SystemExit(1)
            done[slot] = text
            ckpt.write_text(json.dumps(done, ensure_ascii=False, indent=1), encoding="utf-8")
            print(f"[{char_id}] {slot} ok ({len(text)} chars)", flush=True)
        if all(s in done for s in slot_ids):
            path = DATA / f"story_{char_id}_{group}.txt"
            path.write_text("\n\n".join(done[s].strip() for s in slot_ids) + "\n", encoding="utf-8")
            print(f"wrote {path} ({path.stat().st_size} bytes)", flush=True)
        else:
            print(f"[{char_id}] group {group} incomplete; file not written", flush=True)
    missing = [s for ids in groups.values() for s in ids if s not in done]
    if missing:
        print(f"[{char_id}] missing: {', '.join(missing)}", flush=True)
        raise SystemExit(1)
    print(f"[{char_id}] ALL 28 EVENTS COMPLETE", flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--char", choices=list(CHARACTERS.keys()))
    ap.add_argument("--event")
    ap.add_argument("--all", action="store_true")
    args = ap.parse_args()
    if args.event:
        if not args.char:
            raise SystemExit("--event requires --char")
        slot = args.event.split("_", 1)[1]
        text, err = generate_one(args.char, slot)
        if text:
            print(text)
        else:
            print("FAILED", err)
            raise SystemExit(1)
        return
    chars = list(CHARACTERS.keys()) if args.all else ([args.char] if args.char else [])
    if not chars:
        raise SystemExit("specify --char or --all")
    for c in chars:
        write_char(c)


if __name__ == "__main__":
    main()
