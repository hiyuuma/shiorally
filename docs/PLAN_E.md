# E：雨宮結衣 4人目ヒロイン化 実装計画

## 目的
3人版の共通基盤を壊さず、夕凪高校1年の雨宮結衣を4人目の攻略対象として追加する。恋愛・友情・TRUE ENDの3系統を、既存ヒロインと同じ密度で遊べるようにする。

## 結衣の人物
- 夕凪高校1年。左利き・回転重視のドライブ型。茜のダブルス相棒。
- 観戦と選手研究が好き。黒い三つ編み、落ち着いた口調。既存の支援立ち絵ではオレンジの夕凪ジャージと黒いノート。
- 強み：相手の配球・癖を観察し、言葉にする力。
- 課題：憧れの相手の弱点を突くことに遠慮する。観察する側に留まり、自分が勝ちにいく選択を避ける。
- 恋愛：研究対象として見ていた一毅を、一人の同世代として知り、自分から選ぶ。
- 友情：対等な研究仲間。支えるだけではなく、自分の目標を先に言える関係。
- 呼び方：序盤は「高瀬さん」、関係が深まると「一毅さん」。茜は「茜先輩」。

## 追加イベント（28本）
- 共通：`yui_c1`〜`yui_c6`、`yui_s1`、`yui_s2`
- 恋愛：`yui_r1`〜`yui_r4`、`yui_revise`、`yui_end_r`、`yui_end_open`
- 友情：`yui_f1`〜`yui_f4`、`yui_end_f`
- 夜連絡：`yui_msg1`〜`yui_msg6`
- D1：`yui_d1`（2/20〜3/19、r4/f4後）
- TRUE END：`yui_end_true`（D1視聴、bond82、trust78、T=t2/t3）

## 条件の目安
- `yui_c1` 4/20以降。合同練習で茜の相棒として出会う。
- `yui_c2` 4/15以降、bond+trust 24以上。
- `yui_c3` 5/1以降、bond+trust 38以上。
- `yui_c4` 5/20以降、bond+trust 52以上。ここまで見ると9/30までルート選択可能。
- `yui_s1` 6/15以降、bond40・trust35以上。
- `yui_s2` 7/1以降、bond55・trust48以上。`flag skill_yui`。
- `yui_c5` 9/3以降。
- `yui_c6` 10/1以降、bond+trust 90以上。
- 恋愛：r1 7/1以降、r2 9/20以降 bond48、r3 11/1〜12/24、r4 1/10〜3/19 bond78。
- 友情：f1 7/1以降、f2 9/20以降 trust48、f3 11/1以降 trust62、f4 1/10〜3/19 trust76。
- 告白失敗後：`yui_revise` 12/31まで。`flag revision_accepted`。
- D1：r4/f4後、2/20〜3/19、前回交流から2日以上。
- TRUE END：D1視聴、bond82、trust78、`results.T` が t2/t3。

## フラグ
- ルート：`route_yui_r` / `route_yui_f`
- 恋人：`couple_yui`
- 友情：`friend_pact`（共通）
- 告白失敗：`confession_failed`、再挑戦：`revision_accepted`
- 奥義：`skill_yui`

## トーン
- 全年齢向け。恋愛は言葉と手をつなぐ・ハイタッチまで。性的描写なし。
- 地の文は短い現在形。説教臭くしない。
- 結衣は「観察」と「選択」の言葉で成長する。一毅のリハビリやコーチとしての立場も忘れない。
- 茜・楓子・桜の既存関係を壊さない。茜の主将としての成長、結衣のダブルス相棒としての自立を両立させる。

## 素材
- `yui_uniform_{normal,smile,worried,focus,shy,sad}.webp`
- `yui_sport_{normal,smile,worried,focus,shy,sad}.webp`
- `yui_face.webp`
- `cg_yui_r.webp` / `cg_yui_f.webp` / `cg_yui_d.webp`（1600×900）

## 完了条件
- `python3 tools/lint_story.py data_src/story_*.txt` エラー0。
- `tools/test_e.gd` で結衣の恋愛・友情・TRUE END・フォールバックを確認。
- `tests/bot_year.tscn` に結衣の恋愛/友情を追加し、通年でD1→TRUE ENDへ到達。
- 390×844 / 390×763 / 1280×720でプロフィール、ルート選択、CG、結果画面、ギャラリーを確認。
- `npm run check` と `npm run check -- --pack` が `ok:true`。
