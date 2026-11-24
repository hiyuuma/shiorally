# スマッシュ・ガールズ シナリオ記法（Story DSL）

イベント台本は1行1命令のテキスト（UTF-8、日本語）。1ファイルに複数イベントを書く。設定は `docs/story_bible.md` が正本。

## 基本

```
# コメント（空行も無視）
@event sakura_c1
title: 4月2日　放課後の体育館
bgm daily
bg gym_evening
outfit sakura sport
show sakura normal center
sakura: 一毅、本当にコーチやるんだ。
narr: 桜はラケットを左手に持ち替え、一毅をまっすぐ見る。
sakura(smile): ……じゃあ、最初の一本。ちゃんと見ててよ。
```

- `@event ID` から次の `@event` までが1イベント。IDは担当表の通り（小文字英数字と `_`）。
- セリフは `話者ID: 本文`。ヒロイン16名（sakura/akane/fuko/yui/mio/megumi/kotoko/honoka/tsumugi/rio/hiyori/chikane/suzu/koharu/hinata/nagisa）だけ、話者の直後に `(表情)` を付けてその場で表情を変えられる。
- 1行＝画面1クリック。全角45字程度まで（60字超は警告）。長い時は複数行に分ける。
- 本文中に `=>` `;` `|` を書かない。絵文字・半角カナ・丸数字（①など）・HTML・Markdown記法は禁止。
- 地の文は `narr:`。主人公の台詞と心の声は `you:`（画面には「一毅」と表示）。心の声は `you: （……桜は、もう昔の桜じゃない）` のように（ ）で囲む。

## 話者ID

| ID | 表示名 | 立ち絵 |
|---|---|---|
| narr | なし | — |
| you | 一毅 | — |
| sakura / akane / fuko / yui / mio / megumi / kotoko / honoka / tsumugi / rio / hiyori / chikane / suzu / koharu / hinata / nagisa | 桜 / 茜 / 楓子 / 結衣 / 澪 / めぐみ / 琴子 / ほのか / つむぎ / 莉緒 / ひより / 千歌音 / すず / こはる / ひなた / なぎさ | あり（表情6種・衣装2種） |
| makoto | 真琴先生 | あり（normal のみ） |
| takumi yoshino shiho renka | 拓海 / 母さん / 志帆さん / 蓮花 | なし |
| announcer / all / unknown | アナウンス / みんな / ??? | なし |

## 表情・衣装

表情: `normal`（通常）`smile`（笑顔）`sad`（悔しさ・悲しみ）`worried`（迷い・不安）`shy`（照れ）`focus`（集中・決意・真剣）。
衣装: `uniform`（制服）`sport`（部活。汐風の選手は紺×ミントのユニフォーム、ほのかは部活ジャージ）。`outfit sakura sport` で以後その衣装。イベント開始時は制服。体育館・合宿・大会の場面では `show` の前に `outfit X sport` を書くこと。

## 演出コマンド

| コマンド | 意味 |
|---|---|
| `title: 文字列` | 冒頭のチャプター表示（例 `title: 5月14日　分析室の灯り`） |
| `bgm ID` | BGM切替。`daily` 日常 / `practice` 練習・分析 / `intimate` 親密な対話・告白 / `match` 試合 / `match_close` 接戦 / `title` 振り返り / `none` 無音 |
| `se ID` | 効果音 `confirm notify hit point game team skill day`（ボールを打つ=hit、通知=notify） |
| `bg ID` | 背景（クロスフェード） |
| `cg ID` | イベントCG全画面（立ち絵は自動で隠れる）。`cgoff` で戻る |
| `show 話者ID 表情 位置` | 立ち絵表示。位置 `left` `center` `right`（省略時 center）。同時最大3人 |
| `expr 話者ID 表情` | 表情だけ変更（ヒロインのみ） |
| `outfit 話者ID 衣装` | 衣装変更（ヒロインのみ） |
| `hide 話者ID` / `hideall` | 立ち絵を消す |
| `wait 秒` | 間（0.3〜2.0） |
| `shake` / `flash` | 画面揺れ／白フラッシュ（多用しない。1イベント1回まで） |
| `end` | 即終了（ファイル末尾・次の@eventで自動終了するので通常不要） |

背景ID: `gym_day`（汐風体育館・昼）`gym_evening`（同・夕）`clubroom`（分析室兼部室）`classroom`（教室・昼）`classroom_evening`（教室・放課後）`road`（海沿いの通学路・昼）`road_sunset`（同・夕焼け）`community`（海辺の公園と商店街の広場）`yunagi_gym`（夕凪高校の体育館）`camp`（夏合宿所・昼）`camp_night`（合宿所・夜、遠くに花火）`arena`（大会会場）`black`（暗転）。

CG ID: `cg_sakura_r`（夕焼けの通学路で桜が手を差し出す）`cg_sakura_f`（夜の体育館で桜と拳を合わせる）`cg_akane_r`（夕方の防波堤に私服の茜と並んで座る）`cg_akane_f`（大会会場の通路で茜とハイタッチ）`cg_fuko_r`（夕暮れの分析室、眼鏡を外した楓子が微笑む）`cg_fuko_f`（大会ベンチ裏で楓子・つむぎと作戦会議）。②-Dで各ヒロインの卒業前エピローグ用に `cg_sakura_d`（桜並木で卒業後の約束）`cg_akane_d`（夕日の防波堤で二駅の距離を越える約束）`cg_fuko_d`（春の分析室で新しい観測ノートを開く）を追加した。Eで結衣用に `cg_yui_r`（夕凪の体育館で結衣とノートを交わす）`cg_yui_f`（海辺の公園で結衣とハイタッチ）`cg_yui_d`（春の夕凪体育館で次の一年を約束する）を追加。第1〜3波の各ヒロインにも `cg_<ID>_r` / `_f` / `_d` を用意している。`_r4` / `_f4` は従来CG、`_d1` はD新CG、TRUE ENDは`_d1`のCGを回想として再利用する。

## 選択肢と分岐

```
choice
> 「その一本、もう一回見せて」 => bond sakura +6; goto AGAIN
> 「今のはめぐみ先輩の形だな」 => trust sakura +4; goto MEGUMI
> 「悪くない。続けよう」 => bond sakura +2

:AGAIN
sakura(smile): 言われなくても。
goto JOIN
:MEGUMI
sakura(worried): ……やっぱり、そう見える？
goto JOIN
:JOIN
narr: 夕日が床の白線を長く伸ばしていた。
```

- `choice` の直後に連続する `> ` 行が1つのメニュー（2〜3個）。`> 表示文 => 効果; 効果; goto ラベル`。`goto` が無ければ選択肢の次の行へ進む。
- 表示文は一毅が実際に言う台詞を「」付きで（全角30字以内）。行動の場合は「」なしで短く（例 `> 黙って隣に座る => ...`）。
- ラベル `:NAME`（英大文字・数字・_、イベント内で一意）。`goto NAME` で無条件ジャンプ。
- `if 条件 goto NAME` で条件ジャンプ。条件は
  - `bond ID>=数値` / `trust ID>=数値`（ID は実装済みヒロイン16名、0〜100）
  - `team>=数値`
  - `flag 名前` / `!flag 名前`
- 分岐は必ず合流させ、どの経路でもイベントが最後まで到達できるようにする。

## 効果命令（選択肢の `=>` 内でも単独行でも可）

| 命令 | 意味 | 目安 |
|---|---|---|
| `bond ID +N` | 好意・親しさ | 最良 +5〜7 / 中 +3〜4 / 控えめ +1〜2。マイナスにしない |
| `trust ID +N` | 信頼・対等さ | 同上 |
| `stat 選手ID 能力 +N` | 能力値 | イベント末尾に最大2個、+1〜+3 |
| `team +N` | 部の雰囲気 | 共通イベントで +2〜4 |
| `fatigue 選手ID -N` | 疲労回復 | 休息の場面で -5〜-15 |
| `flag 名前` | フラグ | bible §7・§8 の規約 |

選手ID（statに使える）: `sakura megumi suzu tsumugi mio kotoko rio hiyori chikane koharu hinata nagisa`。能力キー: `serve receive drive block cut finish footwork stamina tactics adapt focus calm`。茜・楓子には stat を付けない。
イベントを最後まで見ると、主対象ヒロインに bond +3・trust +3 が自動で入る。台本で二重に与えない。

## 検証

```
python3 /home/ubuntu/shiorally/tools/lint_story.py /home/ubuntu/shiorally/data_src/story_担当.txt
```

エラー0になるまで直す。警告は読んで妥当なら残してよい。各イベントの字数も表示される。
