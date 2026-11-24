# E（雨宮結衣 4人目ヒロイン化）完了

更新: 2026-11-24 09:05 JST

## 完了

- `docs/PLAN_E.md` の内容を実装。結衣を4人目のヒロインとして追加した。
- `scripts/data/cast.gd`: `HEROINES` に `yui`。名前・読み・プロフィール・役割・奥義・雑談8本を登録。`SUPPORT_SPRITES` から `yui` を削除。
- `autoload/game_state.gd`: 結衣の初期値（bond 4 / trust 6）、開始 4/20、平日は夜連絡のみ、休日・合同練習で交流可能。旧3人版セーブへの結衣追加、`has_met("yui")` は `com_02`（4/19合同練習）以降 true。
- `next_event`: 結衣c6は秋季新人戦（11/14〜15）後の 11/15 以降に解放。
- 台本28本を4ファイルで完成。`config/story.json` は全122イベント・6,483 ops・102,526字。
- UI: タイトル4人、ホームの関係カード4人（縦画面は1行4枚）、プロフィール「4人との関係」、ギャラリーCG12枚・ENDINGS17種、結果画面の結衣TRUE END表示。
- `scripts/data/asset_manifest.gd`: 結衣12立ち絵＋face＋3CGを登録。
- `tools/lint_story.py`: 結衣とCG3枚を検証対象に追加。`show yui smile` 等のヒロイン表情を許可。
- `tools/test_e.gd`: 結衣のc1〜c6/s1/s2/r1〜r4/f1〜f4/revise/D1/TRUE END/フォールバックを検証（26項目PASS、`E TEST OK`）。
- `tests/bot_year.gd`: 結衣の恋愛r（seed52345）・友情f（seed62345）を追加。通年6構成すべて day358・29イベント・guard0で、sakura/akane/fuko/yuiの各TRUE ENDに到達。

## 素材

- 立ち絵12枚（制服6表情・体操服6表情）＋ `yui_face.webp`。
- CG3枚: `cg_yui_r`（夕暮れの夕凪体育館でノートを差し出す恋愛CG）、`cg_yui_f`（海辺の公園でハイタッチする友情CG）、`cg_yui_d`（春の夕凪体育館でノートを前に並ぶD1/TRUE END CG）。
- WebP: 立ち絵は高さ1400px・quality 90、CGは1600×900・quality 86。`.import` は `compress/mode=1`、`lossy_quality=0.86`。
- コンタクトシート: `/home/ubuntu/art_src/yui_contact_sheet.jpg`（12立ち絵＋3CG）。

## 台本

| ファイル | イベント | 字数 |
|---|---|---:|
| `data_src/story_yui_common.txt` | yui_c1〜c6, s1〜s2, msg1〜msg6 の14本 | 10,240 |
| `data_src/story_yui_romance.txt` | r1〜r4, revise, end_r, end_open の7本 | 7,958 |
| `data_src/story_yui_friendship.txt` | f1〜f4, end_f の5本 | 6,072 |
| `data_src/story_yui_end.txt` | d1, end_true の2本 | 3,823 |

`python3 tools/lint_story.py data_src/story_*.txt` は全ファイル **エラー0・警告0**。`python3 tools/build_story.py` で `config/story.json` を再生成。

## UI・検証

- Xvfb 390×844 / 390×763 / 1280×720 でタイトル・ホーム・結衣プロフィール・ルート選択・ギャラリー・結果画面を撮影。
- 390×763 のホームは5項目の行動リストが収まるよう、短画面時のみボタン高さ・文字サイズ・シート下端を調整。
- 1280×720 のタイトルは4人がロゴと重ならないよう、横画面の立ち絵を右側へ配置（0.45/0.58/0.71/0.84、高さ1.18）。
- `npm run check` / `npm run check -- --pack` は `ok:true`。GDScriptエラー0、フォント欠落0。
- `npm run build`: PCK **31,136,092 bytes**、WASM **39,514,754 bytes**、PCK snapshot `sha256:77fcc405b47a4f1d3bb4a86c32aee7236888bf21df03ad562a6c04ea598dfef9`、PCK sha256 `sha256:35f50cbd420f5308bf2b72c9fbf1a4de2ffa404636106d8e8f31be260678cf1b`。
- Webプレビュー: generation `c93a5e735a3b9b2650580d187e925091671585adfc6ce7afd012f9f729170bd6`、buildId `313f83840b7f0ffcb7f32105d7a866b9`。ブラウザでタイトル→はじめから→プロローグ選択肢→ホーム（4人関係カード、結衣は未遭遇表示）まで確認。
- 成果コンタクトシート: `/home/ubuntu/output/shiorally_e_contact_sheet.png`。

## 公開

- ②-B / ②-C / ②-D / ②-E はプレビュー反映済み・**未公開**。
- 公開版は ②-A `https://shiorally-9snkor25.manus.game` のまま。公開は明示指示があるまで行わない。
- 2026-11-24 13:02 ユーザー判断: 「プレビューのままにする」。B+C+D+Eは未公開を維持し、公開版は②-Aのまま。
