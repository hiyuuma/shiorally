# STATE（開発継続メモ）— スマッシュ・ガールズ 完全版F0（24人共通基盤）

更新: 2026-11-24 13:40 JST

## プロジェクト
- 場所 /home/ubuntu/shiorally（Godot 4.7.2、generic starter, Cloud）。Blueprint gbp_57eaf68b36b2aba9ae6a79a5 approvedRevision 3（nextAction implement）。
- Runtime: /home/ubuntu/.manus-addons/manus-webdev-sha-0dba555765e4f52b/runtime/game-dev。Preview: HOST=0.0.0.0 PORT=3000 node <runtime>/server.mjs（service）。build: node <runtime>/preview-build.mjs
- 承認計画 /home/ubuntu/output/table_tennis_3_character_development_plan.md。添付正本 /home/ubuntu/estimate_review/table_tennis_ai_handoff/（validate_inputs passed）。
- 抜粋 docs/source/cast_extract.json, docs/source/balance_defaults.json。設定資料 docs/story_bible.md。
- 参照スキル /home/ubuntu/skills/anime-training-sim-godot（templates/godot_core に参照実装、scripts に lint/build/glyph/capture）。

## 素材（背景ジョブ）
- 基本立ち絵 3枚生成済 /home/ubuntu/art_src/chars/{sakura,akane,fuko}_uniform_normal.png（全身・透過）
- 背景12（job_iuvV96F8）→ assets/backgrounds/{gym_day,gym_evening,clubroom,classroom,classroom_evening,road,road_sunset,community,yunagi_gym,camp,camp_night,arena}.webp
- BGM6/SE10（job_nfb0K2lN）→ assets/audio/{title,daily,practice,intimate,match,match_close}.ogg, se_{confirm,cancel,notify,invalid,hit,point,game,team,skill,day}.ogg
- 桜（job_M84OY2Nh）/茜（job_g1z0XATZ）/楓子（job_buOhxlWG）→ assets/chars/<id>_<uniform|sport>_<normal|smile|sad|worried|shy|focus>.webp, <id>_face.webp, assets/cg/cg_<id>_<r|f>.webp
- 補助6（job_O85pKsUt）→ assets/chars/{megumi,suzu,tsumugi,yui,honoka,makoto}_normal.webp, _face.webp

## 設計の決定
- 日単位 4/1〜翌3/31。平日 主要1＋夜1、休日 主要2＋夜1。チーム練習は別入力（主/補助メニュー・負荷・個別休養・週間予約）。
- 主人公行動：交流(桜/茜/楓子/部員)・個別指導・分析(楓子)・自主研究・休む。夜：連絡・自習・休む。茜の対面交流は休日・合同練習日のみ、平日は夜の連絡。
- 大会：4/19合同練習(練習試合)、6/6-7県団体(32校)、6/13-14県個人、7/27-30合宿、8/7-9全国団体(代表時)・全国個人(県上位2)、11/14-15秋季県団体、1/24冬季交流大会。
- 試合：11点・デュース・5G3先取、団体 S1 S2 D S3 S4 3勝。CP 3/5、通常1・奥義2・クールダウン2点・タイムアウト1。決定論RNG（試合ID+seed）。
- フラグ規約は story_bible.md §8。イベントIDは §7。

## 進捗 15:08
- 完了: 背景12, BGM6/SE10, 補助立ち絵6, シナリオ全88本（common10, sakura26, akane26, fuko26, lint 0）→ config/story.json
- 実装済み: tools/lint_story.py, build_story.py, docs/story_dsl.md, writer_brief.md, assets/fonts(NotoSansJP VF + ZenMaru Bold, jp_*.tres, display.tres)
  scripts/data/cast.gd, calendar.gd(day0=4/1水), autoload/game_state.gd, scripts/sim/match_sim.gd, tournament.gd, config/roster.json
- 削除: テンプレの game/entities/effects/score/ui/main.gd/audio_director/save_store/test_suite/shaders
- 残: ui_kit, story_screen, hub, plan/roster, match_screen, tournament flow, title, save/settings/gallery, main+flow, project.godot, tuning.json+ja.json, tests, capture, bot, share
- ヒロイン差分担当ジョブ: sakura job_M84OY2Nh / akane job_g1z0XATZ / fuko job_buOhxlWG（未完）

## 進捗 15:21
- 全素材完了（ヒロイン3×12差分+顔+CG2、WebP高さ1400・余白トリム済み）。
- 実装済み追加: scripts/ui/ui_kit.gd, story_screen.gd, hub_screen.gd, match_screen.gd, confirm_dialog.gd, scripts/main.gd, scripts/flow/flow.gd, story_runner.gd, scripts/sim/competition.gd, autoload/audio_director.gd(se.*/music.*), save_store.gd(auto+6)
- host API: game, save, music(id), sfx(id), toast, set_screen, open_screen(path,args)->overlay (signals chosen/closed), play_event, autosave, load_game, return_to_title, new_game
- 残: bracket_screen(done signal, args comp,t,intro), plan_screen, roster_screen, calendar_screen, profile_screen, save_screen(mode save/load), settings_screen, title_screen, result_screen（全てsignal closed / done）, project.godot(autoload Game=game_state, main scene), tuning.json(ja), glyphチェック, test bot(agent: choose/pick/lineup/withdraw), capture
- 注意: heredocでgdを書かない（タブ消失）

## 現状 2026-11-21（①3名版 完成・調整済み）
- 全ロジック・全画面・Web書き出し・ブラウザ操作確認まで完了。ストーリー全91イベント。
- 通し自動プレイ `tests/bot_year.tscn` で4構成（桜恋愛/桜友情/茜恋愛/楓子友情）が day 358 まで完走し、正しいエンディングへ到達。
- 最終バランス（上位県校を中程度底上げ: p00+4, p01+3, p02+2, p03+2, p18+2, p28+2）:
  - 桜友情: 県5勝（決勝 p00 3-1）→全国2勝、score 86 / rank S / T t2 / team 80
  - 桜恋愛: 県5勝（決勝 p00 3-2）→全国4勝、score 86 / rank S / T t2 / team 75
  - 茜恋愛: 県5勝（決勝 yunagi 3-0）→全国1勝、score 85 / rank S / T t2 / team 71
  - 楓子友情: 県5勝（決勝 p00 3-2）→全国1勝、score 87 / rank S / T t2 / team 88
  - 県大会は上位シードの序盤3-0が残るが、準決勝以降は 3-1/3-2 で緊張感あり。全国は1〜4勝とばらつく。
- 観戦しない団体戦は `quick_team` で `auto_cheer=false`（実力勝負）。観戦して声援を送ると有利。

### 修正済みの主な不具合
- `_chat` が `last_day` を更新していた → `chat_day` に分離。
- 県大会の学校数不足（p29欠落）、全国組み合わせの要素数不足（n26欠落）→ roster.json に追加。
- 団体戦 lineup キー欠落 → `valid_lineup`/`sub_ids` を `get()` 化、`quick_team` で不正 lineup を自動編成にフォールバック。
- 型推論エラー（`var b := game.bond(hid)` 等）→ 明示型に修正。
- テンプレ専用 `ManusFontTheme`・`I18n` の自動読み込みを削除。`main.gd` で Theme に Noto Sans JP を設定。
- **重大**: `fade_rect` が透明度0でも `MOUSE_FILTER_STOP` のまま残り、ホームのマウス/タッチ操作を全ブロック。`unfade()` 冒頭で `IGNORE` に変更。
- 雑談オーバーレイに「閉じる」ボタン追加。Enter/Space/Escape でも閉じられる。
- `has_met(h)` を追加し、ホームの関係カードが「桜／茜／楓子」と表示されることを確認。
- `web/loading.html` の `#loading` が `display:grid` で `hidden` を上書き → `#loading[hidden]{display:none!important}` 追加。重複 `</body></html>` 削除。
- `project.godot` の `boot_splash/show_image=false`、`bg_color=Color(0.027,0.043,0.086,1)`。
- フォント: `check_glyphs.py` が全1115非ASCII文字をカバー。`✓`→`済`、`⚠`→`注意` 等に置換。

### 確認済み
- ヘッドレス通し自動プレイ4構成、Xvfb実描画（横11＋追加5、縦16画面）、ブラウザ起動、タイトル→はじめから→プロローグ→ホーム→交流→雑談、マウス操作、雑談閉じる。

### 未確認
- 実機スマホ（iOS/Android）でのタッチ操作・音声・縦横切替の実挙動。
- ブラウザでの全画面・全選択肢の通し操作（自動プレイと画面撮影で代替）。

### 次工程
- `npm run check` → リリース保存 → `npm run check -- --pack` → canonical main へ push → checkpoint readback。
- auto_publish=false のため、公開はユーザー確認後。

## 2026-11-21 段階②-A モバイル/タッチ・読み込み改善（作業中）
- 公開URLの読み込みシム修正は完了済み（version 53f89ea37628efd3dc9d94f176136a12a0b5d05a、公開URL https://shiorally-9snkor25.manus.game）。
- 読み込み画面 `web/loading.html`:
  - `#canvas` に `touch-action:none`、`user-select:none`、`-webkit-tap-highlight-color:transparent`。
  - `body` に `overscroll-behavior:none`、`box-sizing:border-box`、`padding:env(safe-area-inset-*)` を追加し、iPhoneのノッチ/セーフエリア内にキャンバスを収める。
  - 初回読み込み案内「初回は約60MB（ゲームデータ約30MB）を読み込みます。Wi-Fi環境を推奨します。」を追加。
  - `#loading-hint` 12px、`#loading` のボタンは min-height 44px。
- タッチ操作:
  - `ui_kit.gd` に `touch_mode()`（`DisplayServer.is_touchscreen_available()` または `OS.has_feature("mobile")`）を追加。
  - `ghost_button` はタッチ時に最小高さ44px・フォント17pxへ自動拡大。会話のログ/オート/スキップ/非表示、試合の速度/結果まで進めるが対象。
  - タイトルに「♪ タップで音声ON」を表示。`AudioDirector.is_unlocked()` で最初のタップ後に消える。`main.gd` の `_input` が `unlock_audio()`→`play_music()` を再実行。
- 縦持ちの基準解像度を 720x1280 → **480x854** に変更（`main.gd`）。iPhone CSS幅390pxで文字が約55%に縮む問題を緩和。
  - 480x854で全16画面をXvfb撮影し、タイトル/ホーム/会話/試合/設定/部員/予定表/ギャラリー/セーブ/確認を確認。
  - タイトルのフッターは縦画面で短縮し、はみ出しを解消。
  - ホームの吹き出しと行動パネルの重なりを解消（パネル高さ 0.36、吹き出し 0.34、カード50px、間隔6px）。4項目が見える。
  - 会話文は縦23px、ウィンドウ余白30pxに調整し、「」だけの折り返しを解消。
  - 練習計画の縦タブを「練習/強度/オーダー」に短縮し、`overlay_base.tabs()` を縦画面で均等幅・15pxに。← 次のビルドで要確認。
- 読み込み容量:
  - 背景12・CG6・立ち絵51の `.import` を `compress/mode=1`（Lossy WebP）へ変更。品質は背景0.82、CG0.84、立ち絵0.86。
  - `.godot/imported` は約60MB→約30MB。PCKは **60,013,584 → 28,285,248 bytes**（約53%削減）。
  - 解像度は変更せず、画質はタイトル/会話/試合のXvfb描画で目視確認済み。
- テンプレート素材:
  - `manus_font_theme.gd` を `assets/template/fonts/ui_*.tres` から `assets/fonts/jp_regular/medium/bold.tres` へ変更。
  - `export_presets.cfg` の include_filter を `assets/fonts/*-OFL.txt` に更新。
  - `assets/template` を一度退避したが、プラットフォームがバイナリを復元したため削除は未完了。PCKへの影響は約16KBのみで、優先度低。
- 視覚証跡:
  - `docs/evidence/hub.png` と `story.png` を最新横画面に更新。
  - `asset-provenance.mjs record` で6役割を再記録し、8役割すべて `evidence_recorded` に復帰。
  - `asset-provenance.json` は preview ビルドで profile=preview / pckSha が更新される。リリース保存時に再生成する。
- 次の手順:
  1. `npm run preview:build` → 480x854で `06_plan.png` を再確認（タブはみ出し解消）。
  2. `npm run check` / `npm run check -- --pack`。
  3. 1280x720 と 480x854 の主要画面を最終確認。
  4. `save-release`（platform dev-command）→ canonical main へ push → `webdev.config POST publish` → 公開URLでタイトル/プロローグ/選択肢/ホームを確認。
  5. 実機iPhoneのタッチ・音声・セーフエリアは未確認として報告。
- 追記（縦画面の黒帯解消）:
  - `main.gd` の縦持ち基準を「幅480固定・高さはウィンドウ比率から算出（854〜1120にクランプ）」へ変更。iPhone 19.5:9（390x844）でも黒帯なしで全画面表示。
  - 実機セーフエリア相当の 390x763 でもタイトル/ホーム/会話/練習計画/試合/設定を撮影し、崩れがないことを確認。ホームは4項目＋「部員を休ませる」の5項目、練習計画はタブが収まる。
  - `hub_screen.gd` の縦パネル高さを 0.36 固定にし、端末高さが変わっても吹き出しと重ならないようにした。
  - 読み込み案内を実測値「初回は約37MB（ゲームデータ約28MB）」へ更新（WASM 8.3MB + PCK 28.3MB）。

## 2026-11-22 段階②-B 会話演出強化（完了）
- 対象: `scripts/ui/story_screen.gd`。台本は変更せず、既存88イベントの見せ方だけを強化。
- 実装:
  - 句読点（、。！？…」）で0.05〜0.13秒の間を入れるタイピング。text_speed設定に反比例。スキップ時は即時表示。
  - 表情切替を0.16秒のクロスフェードに変更（`_expr_overlays`/`_expr_tweens`、失敗時はベーステクスチャへフォールバック）。
  - 話者色をウィンドウ枠に反映（`_style_window`）。話者が変わったときだけ名前欄とウィンドウを小さくポップ（`_pop`）。
  - CG表示に上下レターボックス（`cg_top`/`cg_bottom`）、5.5秒の緩いズーム、柔らかいフラッシュを追加（`_soft_flash`）。`_hide_cg`でバーとズームを戻す。
  - タイトルカードを「日付＋章題」の二段組みに分割（全角スペース区切り）。長い章題はフォント縮小＋折返し。表示中は「▼」を消す。
  - 画面端のビネット（インラインShader、strength 0.24）を追加。
  - 選択肢に「SELECT / どうする？」見出し、番号バッジ、スライドインを追加。数字キー1〜9で選択可能。選択肢表示中は他のキーで物語が進まない。
  - 選択肢突入時にスキップ/オートを `set_pressed_no_signal` + `_on_skip(false)`/`_on_auto(false)` で確実に解除（プレビューで「スキップ中」が残る不具合を修正）。
  - バックログに件数、話者色ドット、行間、閉じるヒント、画面外タップ/Esc/Enter/Spaceで閉じる処理を追加。
  - オート/スキップ中はボタン表示を「オート中」「スキップ中」に変更。
  - `ui.reduced_motion` 時はポップ・シェイク・CGズーム・表情クロスフェードを抑制（フラッシュは0.08）。
- 検証:
  - `godot --headless --check-only --script scripts/ui/story_screen.gd` 通過。
  - Xvfb 390x844 / 390x763 / 1280x720 で会話・選択肢・CG・タイトル・バックログを撮影。黒帯・はみ出し・重なりなし。
  - Webプレビューでタイトル→プロローグ→スキップ→選択肢→数字キー選択→バックログ→Esc閉じるまで実操作確認。
  - `npm run check` は `ok:true`、視覚証跡8役割 `evidence_recorded`。証跡は `docs/evidence/story.png` / `story_akane.png` / `story_fuko.png` / `story_cg.png` に役割別で保存。
  - プレビュー generation `08b46672ac5d88eb03649c0179f4e6c9f8f24e7bfad8cdca6b6d8ce95da09353`、buildId `33a36827466b0bd79512ee7bbd7864c4`。PCK 28,277,824 bytes。
- 次: プレビュー確認後に公開許可を得る。公開版はまだ a1d66f0（②-A）。

## 2026-11-22 段階②-C 試合・ホームUI（着手）
- ユーザー指示: 「C案いきましょう。」（A→B→CのC）
- Cの範囲（前回提示）: ラリーアニメ、得点演出、奥義カットイン、関係カード、日次フィードバック。目安40–60クレジット。
- Bはプレビュー反映済み・未公開のまま。C完了後にB+Cをまとめてプレビュー確認し、公開可否を確認する。
- 対象候補: `scripts/ui/match_screen.gd`, `scripts/ui/hub_screen.gd`, `scripts/sim/match_sim.gd`, `scripts/ui/ui_kit.gd`, `scripts/main.gd`。
- 方針: 既存の試合ロジック・セーブ・台本は壊さず、描画とテンポ、情報の見せ方だけを強化する。縦横・タッチ・reduced_motionを維持。

### ②-C 実装内容（2026-11-22）
- 試合: TableViewにボールの高さ・影・着弾波紋・軌跡の高さを追加。`_animate_point`を山なりの軌道（2〜6球）に変更し、打球点ごとに白い着弾リング。ラリー数を台の左上に`RALLY n`で表示（得点後も次の点まで保持）。
- 得点: 得点側のポイント数字をポップ（scale/色）し、台の上に`+1`を浮遊表示。`GAME POINT` / `MATCH POINT` / `DEUCE` / `第nゲーム`をスコア下に表示。ゲーム終了は`GAME 汐風`バナー。
- 開始/終了: 試合開始時に`MATCH START`バナー。結果ダイアログに最大ラリー・奥義回数・声援回数・獲得ポイントを追加。
- 奥義: 斜めの色帯＋集中線＋大型立ち絵＋`SIGNATURE PLAY`＋技名のカットインに刷新。背景は暗幕0.82で下部の指示バーを抑え、フラッシュ、スライド、スケールを追加。カットイン中は`_cutin_active`で試合進行を止め、入力もブロック。`ui.reduced_motion`ではフラッシュとスケールを抑制。
- ホーム: 関係カードを刷新。頭頂のアクセント線、顔、好感度ハート＋数値、信頼バー＋数値、ルート/イベント表示、関係段階（顔見知り〜かけがえのない存在）。縦画面は3枚横並びのコンパクト版。相手役の表情を関係/イベントで切替、待機の上下ゆれ、吹き出しの文字表示アニメ。
- 日次: `show_day_transition(snapshot)`をレポートカード化。日付、部の雰囲気、練習メニュー/強度、成長上位3名（顔・伸び・上位ステータス・相対バー）、今日の記録、平均疲労、次へ。`ui.reduced_motion`ではスケールを抑制。
- 日次保留: `flow._end_day()`で`game.meta["pending_report"]`に日付・練習・成長・記録・部状態を保存。イベント等でhubが無い日も、次にhubを開いたとき`_maybe_show_pending_report()`で表示。`_show_day_report()`はhubがあれば即表示。
- 試合画面の縦レイアウト: 端末高に応じて実況欄（175〜220px）、指示ボタン（44〜50px）、得点板余白を圧縮し、390×763/390×844で下部ボタンが画面内に収まることを確認。
- 検証: GDScript構文チェック（match/hub/story/flow）通過。Xvfb 390×844 / 390×763 / 1280×720でホーム・日次・試合・カットイン・マッチポイントを撮影し、下部UIのはみ出しなし。`flow._end_day()`→翌朝hubの保留レポート表示を実フローで確認。Webプレビュー generation `0de1baec6a7e6d2bff2794a38ddf042fe020195a3f7584a28b72cb09d8ad8d71`、buildId `a334c12036bc009fd3637f5331b97ce5` で最新ビルドの起動とタイトル→プロローグの操作を確認。
- 証跡: `docs/evidence/hub.png`（関係カード）、`docs/evidence/match.png`（試合）、`docs/evidence/cutin.png`（奥義）。`asset-provenance.json` は8役割すべて `evidence_recorded`、`staleRenderedEvidence:[]`、`unresolvedRoles:[]`。`npm run check` と `npm run check -- --pack` は `ok:true`。
- ビルド: PCK 28,294,256 bytes、WASM 39,514,754 bytes、PCK snapshot `sha256:a7f87ce7074a18287b66d87791026c029c5aeb094313ba911db57b7a3675ac4f`、PCK sha256 `sha256:7d913befb01dc754b02b79f2f728cc511027e04e44c9c1eadca26c14fe4e56c3`。
- 公開: ②-Bと②-Cはプレビュー反映済み・未公開。公開版は②-Aのまま。次にユーザーへB+Cの公開可否を確認する。

## 2026-11-22 段階②-D 3人版の内容拡張（実装）
- ユーザー指示: 「Dもやろう。」。Dの範囲は新イベント、CG、エンディング分岐（目安80–120クレジット）。
- 新CG3枚: `cg_sakura_d`（桜並木と海の夕景、桜がノートを抱える）、`cg_akane_d`（夕日の防波堤、私服の茜と一毅）、`cg_fuko_d`（春の分析室、眼鏡の楓子と観測ノート）。2560×1440 PNGから1600×900 WebP（quality 0.84）へ変換し、PNG原本は `/home/ubuntu/art_src/d_cgs` へ退避。`.import` は `compress/mode=1`、`lossy_quality=0.84`。
- 新イベント6本: 各ヒロインの卒業前エピローグ `sakura_d1` / `akane_d1` / `fuko_d1` と、TRUE END `sakura_end_true` / `akane_end_true` / `fuko_end_true`。台本は `data_src/story_*.txt` に追記し、`config/story.json` を再生成。イベント数88→94。
- D1の内容: 桜は主将就任前夜の桜並木、茜は二駅先の大学進学と主将交代、楓子は観測ノートの継承。いずれも選択肢2つで、恋愛ルートは `route_*_r`、友情ルートは `route_*_f` のフラグで会話が分岐する。D新CGはD1の山場で1回使用。
- D1発生: `_route_event()` の先頭で、`r4` または `f4` 視聴済み・`d1` 未視聴・2月20日〜3月19日・前回交流から2日以上を条件に `h_d1` を返す。r4/f4の早期returnより前に判定するため、恋愛・友情の両ルートで発生する。
- TRUE END: `ending_event()` で `d1` 視聴済み、bond 82以上、trust 78以上、夏の結果 `T` が `t2`/`t3` のとき `h_end_true` を返す。通常の恋愛/友情/未完エンドより優先。TRUE END内でも `route_*_r` / `route_*_f` により会話が分岐する。
- UI: ギャラリーのCGを9枚（従来6＋D3）に拡張。エンディング一覧にTRUE END3件を追加。結果画面に `TRUE END` ラベル、結末名（例「桜・TRUE END」）、TRUE END時は金色の結末表示を追加。
- 来歴: `scripts/data/asset_manifest.gd` にD新CG3枚を追加。`docs/story_dsl.md` のCG一覧を更新。`asset-provenance.json` の `route_event_cgs` を9アセットに拡張し、D証跡を追加。
- 検証: `python3 tools/lint_story.py data_src/story_*.txt` エラー0。`tools/test_d.gd` で3名×恋愛/友情のD1発生、TRUE END、D1未視聴・低bond・低成績のフォールバックを確認（D TEST OK）。`tests/bot_year.tscn` の4構成（桜f/r、茜r、楓子f）すべてで `sakura_d1` / `akane_d1` / `fuko_d1` を経由し、対応するTRUE ENDへ到達（rank S、T=t2）。
- 視覚証跡: `docs/evidence/story_cg_d_sakura.png` / `story_cg_d_akane.png` / `story_cg_d_fuko.png` / `gallery_d.png` / `true_end.png`。8役割すべて `evidence_recorded`、`staleRenderedEvidence:[]`、`unresolvedRoles:[]`。
- CG演出: CG表示中は背景を隠し、同じCGを9pxブラー＋暗色で全画面に敷く`cg_bg`レイヤーを追加。縦画面で16:9 CGの上下に背景が透ける問題を解消し、レターボックスをぼかし背景で埋めた。横画面は従来どおり16:9で表示。
- 検証: `npm run check` と `npm run check -- --pack` は `ok:true`、8役割すべて `evidence_recorded`、`staleRenderedEvidence:[]`、`unresolvedRoles:[]`。Xvfb 1280×720 / 390×844 / 390×763でD新CG・TRUE END結果・9枚ギャラリー・エンディング一覧を撮影し、結果画面と一覧が画面内に収まることを確認。Webプレビュー generation `fbca1e099a0e2ac6973d028f9509165bbb293d4cb03d6a22b61488c6a44ad0cc`、buildId `358277de0f67ee077bf11111cacecb3a` でタイトル→はじめから→プロローグを確認。
- ビルド: PCK 28,888,616 bytes、WASM 39,514,754 bytes、PCK snapshot `sha256:04f4482c6d66c3d1fde8f3d75878b01689664cdd605ed675160c9b0db92b372b`、PCK sha256 `sha256:6c6b5ff0bb1a6154fcd964856a88d91c84354135b330b2c493f879aeb463dbb2`。
- 公開: ②-B/②-C/②-Dはプレビュー反映済み・未公開。公開版は②-Aのまま。次に3段階をまとめて公開してよいか確認する。公開は明示指示があるまで行わない。
## 2026-11-24 段階②-E 雨宮結衣の4人目ヒロイン化（完了）
- ユーザー指示: 「Eでお願いします。」。結衣を4人目のヒロインとして追加し、3人版の関係・テンポを壊さずに完全版へ一歩進めた。
- 人物: 夕凪高校1年、左利きの回転重視ドライブ型、茜のダブルス相棒。黒い三つ編み、黒いリングノート、丁寧語。一毅を「高瀬さん」→関係深化後「一毅さん」、茜を「茜先輩」、莉緒を「姫島さん」と呼ぶ。
- 台本: `data_src/story_yui_common.txt`（14本・10,240字）、`story_yui_romance.txt`（7本・7,958字）、`story_yui_friendship.txt`（5本・6,072字）、`story_yui_end.txt`（2本・3,823字）の計28本。`config/story.json` は全122イベント・6,483 ops・102,526字。lintは全ファイルエラー0・警告0。
- 解放: 4/19合同練習の `com_02` で自己紹介し、`has_met("yui")` が true。`yui_c1` は4/19後に初めて二人で話す内容。平日は夜連絡のみ、休日・合同練習で交流。`yui_c6` は秋季新人戦（11/14〜15）後の11/15以降に解放。
- ルート: `route_yui_r` / `route_yui_f`、恋人 `couple_yui`、友情 `friend_pact`、告白失敗 `confession_failed`、再挑戦 `revision_accepted`、奥義 `skill_yui`、年間課題 `g_yui`、観察ノート `yui_note`。TRUE ENDは `yui_d1` 視聴＋bond82＋trust78＋`results.T` が `t2`/`t3`。
- 素材: 立ち絵12枚（制服6・体操服6）＋face、CG3枚（`cg_yui_r` / `cg_yui_f` / `cg_yui_d`）。`asset_manifest.gd` に登録し、`.import` は `compress/mode=1`、`lossy_quality=0.86`。コンタクトシートは `/home/ubuntu/art_src/yui_contact_sheet.jpg`。
- UI: タイトルは4人（yui/akane/sakura/fuko）。ホームの関係カードは縦画面1行4枚（顔を隠さない高さ）、横画面は縦積み。390×763では行動リスト5項目が収まるよう短画面用のボタン高さ・文字サイズ・シート下端を調整。1280×720のタイトルは4人がロゴと重ならないよう横画面の立ち絵を右へ配置。プロフィールは「4人との関係」、ギャラリーはCG12枚・ENDINGS17種、結果画面は結衣TRUE ENDを表示。
- 検証: `tools/test_e.gd` は結衣のc1〜c6/s1/s2/r1〜r4/f1〜f4/revise/D1/TRUE END/フォールバックの26項目PASS（`E TEST OK`）。`tests/bot_year.tscn` は桜f/r・茜r・楓子f・結衣r/fの6構成すべて day358・29イベント・guard0で対応TRUE ENDに到達。Xvfb 390×844 / 390×763 / 1280×720でタイトル・ホーム・プロフィール・ルート・ギャラリー・結果を撮影し、崩れなし。
- ビルド: `npm run check` と `npm run check -- --pack` は `ok:true`（GDScriptエラー0、フォント欠落0）。`npm run build` は PCK **31,136,092 bytes**、WASM **39,514,754 bytes**、PCK snapshot `sha256:77fcc405b47a4f1d3bb4a86c32aee7236888bf21df03ad562a6c04ea598dfef9`、PCK sha256 `sha256:35f50cbd420f5308bf2b72c9fbf1a4de2ffa404636106d8e8f31be260678cf1b`。
- プレビュー: generation `c93a5e735a3b9b2650580d187e925091671585adfc6ce7afd012f9f729170bd6`、buildId `313f83840b7f0ffcb7f32105d7a866b9`。ブラウザでタイトル→はじめから→プロローグ選択肢→ホーム（4人関係カード、結衣は未遭遇表示）まで確認。
- 補足: `npm run check` の `visualCoverage` は、Eで `asset_manifest.gd` が変わったことで既存の描画証跡入力がstale表示となり `incomplete`。実行時エラーではなく、既存8役割の証跡再記録は次回のリリース保存時にまとめる。
- 公開: ②-B/②-C/②-D/②-Eはプレビュー反映済み・未公開。公開版は②-A `https://shiorally-9snkor25.manus.game` のまま。公開は明示指示があるまで行わない。
- 2026-11-24 13:02 ユーザー判断: 「プレビューのままにする」。②-B/②-C/②-D/②-Eは未公開を維持し、公開版は②-Aのまま。
## 2026-11-24 段階F キャラクター完全版の計画作成（承認待ち）
- ユーザー指示: 「次の拡張はキャラクターを完全版にすることです。」。
- 正本との突合: 完全版は30人物・24対象・48系統（恋愛24＋友情24）・53関係。現在は4対象・8系統・122イベント。残りは20対象・40系統・560イベント。
- 計画: `docs/PLAN_FULL_CAST.md`。F0（共通UI/データ基盤）→第1波（澪・めぐみ・琴子・ほのか）→第2波（つむぎ・莉緒・ひより・千歌音）→第3波（すず・こはる・ひなた・なぎさ）→第4波（九葉・まひる・伊織・芽依）→第5波（柚羽・奈穂・碧・蓮花）→最終QA。
- 概算: 2,000〜3,000クレジット / 53〜71日（E基準・1人28イベント）。第1波までなら460〜670クレジット / 13〜17日。予算優先の標準密度（1人18イベント）は1,300〜1,800クレジット / 5〜7週間。
- ロードマップ: `/home/ubuntu/output/shiorally_full_cast_roadmap.png`。
- 状態: スコープ・密度・着手単位の承認待ち。コード・素材・台本には未着手。公開は明示指示があるまで行わない。

## 2026-11-24 段階F0 24人共通基盤（完了）
- 目的: 4人版を動かしたまま、24対象・6校を扱えるデータ/UI/セーブ基盤へ移行する。新規ヒロインの物語・素材は第1波以降。
- データ: `config/cast_full.json`（24対象＋支援5名）、`config/relationships_full.json`（53関係）。`scripts/data/cast.gd` に `ALL_TARGETS` / `RIVAL_TARGETS` / `SCHOOL_ORDER` / `target()` / `support()` / `school_id_of()` / `targets_for_school()` / `relationships_for()` / `id_for_cid()` と、表示用の `display_name()` / `full_name()` / `reading()` / `profile()` / `role_label()` / `role_text()` / `skill_name()` / `skill_desc()` / `color_of()` / `chat_lines()` を追加。既存4人は定数、新規はJSONフォールバック。
- セーブ: `v=2`。`new_game()` は `Cast.HEROINES` と `Cast.initial_bond/trust` から初期化し、`rivals` は全他校10名を保持。`from_dict()` は3人版・4人版セーブに不足対象とライバルを追加し、既存値を上書きしない。
- イベント: `next_event()` の開始日を `Cast.is_rival()` で分岐（汐風4/2、他校4/20）。`availability()` は全他校対象を合同日・休日のみに一般化。`has_met()` は汐風=com_01、他校=com_02。`apply_practice()` は全ライバルを関係値に応じて成長。
- UI: ホーム関係カードは学校タブ＋（縦）横スクロール／（横）縦スクロール。学校タブ選択で相手役も同校へ切替。交流メニューは学校別。プロフィールは学校別カード一覧→個別詳細（関係データ表示）。ギャラリーは `Cast.HEROINES` からCG・エンディングを動的生成し学校フィルタ。タイトルは実装4人までは従来配置、5人以上で6グループをローテーション。
- 検証: `tools/test_f0.gd` 全項目PASS（`F0 TEST OK`）。`tests/bot_year.tscn` は既存6構成すべて day358・guard0・対応TRUE ENDを維持。`npm run check` / `npm run check -- --pack` は `ok:true`。`npm run build` 成功。
- 撮影: 390×844 / 390×763 / 1280×720 でタイトル・汐風ホーム・夕凪ホーム・プロフィール一覧・結衣詳細・ギャラリーCG・エンディングを確認。縦画面の学校タブと横スクロール、横画面の関係カード縦スクロール、プロフィール一覧の学校別グリッドが崩れないことを確認。
- 注意: `visualCoverage` は既存8役割の描画証跡がstaleのため `incomplete` のまま。実行時エラーではない。公開は明示指示があるまで行わない。
## 2026-11-24 第1波 台本生成（進行中）
- `tools/gen_wave1.py` を改修。既定モデル `gemini-3.8-flash`、1イベント1コール、`max_completion_tokens=6144`。DSL正規化（bgm:/bg:/outfit:のコロン除去、外側の「」除去、長行分割、BGM名補正、余計なflag除去）、本文文字数検査（common 700+/romance・friendship 850+/end 900+/message 260+）、必須flag・CG・choice・禁止語・キャラ別語尾banを検査。チェックポイント `data_src/.wave1_<id>.json` で再開可能。
- 澪 `mio` 28本完成（common14/romance7/friendship5/end2）。`python3 tools/lint_story.py data_src/story_mio_*.txt` は 0 errors / 0 warnings。本文量は概ね700〜1200字。r3は `confess_ok` 分岐、r4/f4/d1/end_trueにCG、couple_mio/friend_pact付与を確認。
- めぐみ `megumi` は再生成中。c1〜r4/reviseまで生成済み、f1以降が残り。語尾ban（あんた/わね/わよ/のよ/かしら/高瀬コーチ）を追加してから再生成したため、c1/r3は設定に沿う。
- 琴子 `kotoko`、ほのか `honoka` は未生成。同じスクリプトで順次生成する。
- `scripts/data/cast.gd` に4名の FULL_NAMES/READINGS/PROFILE/ROLE_LABEL/SKILL_NAMES/SKILL_DESC/COLORS/CHAT を追加済み。`HEROINES` は画像生成まで4名のまま。
- `docs/story_dsl.md` の話者表を8名版へ更新済み。
- 次の作業: megumi完了→lint、kotoko→lint、honoka→lint、`build_story.py`、`Cast.HEROINES` 8名化、立ち絵48枚＋face4枚＋CG12枚の生成とWebP書き出し、`asset_manifest.gd` 更新、8人版UI/通年bot/画面撮影、`npm run check` / `build`。
## 2026-11-24 第1波 台本・画像 進捗2
- めぐみ28本完成。lint 0 errors / 0 warnings。r3は告白分岐、r4に `cg_megumi_r`/`couple_megumi`、f4に `cg_megumi_f`/`friend_pact`、d1/end_trueに `cg_megumi_d` を確認。
- 琴子の生成を開始（c1〜c6/msg1〜msg6完了、r3以降を生成中）。ほのかは未着手。
- `tools/gen_wave1.py` に語尾の自動言い換え（あんた→あなた、わね→ね、わよ→よ、のよ→の、かしら→かな、高瀬コーチ→高瀬さん）と `trust +N`→`trust <id> +N` の修復、本文1100字以上の明示を追加。
- `tests/bot_year.gd` を16構成へ拡張（既存8＋第1波8）。第1波の実装後に実行する。
- 立ち絵: 第1波4名の制服/ユニフォーム通常＋表情差分を生成中。澪・めぐみは12枚ずつ完成、琴子は制服6枚＋ユニフォーム5枚を生成中、ほのかは制服6枚を生成中。
- CG: 澪 `cg_mio_r/f/d`、めぐみ `cg_megumi_r/f/d` を生成・確認済み。琴子・ほのかは台本完成後に生成。
- `art_src/wave1_export.py` を作成（4名の立ち絵・face・CGをWebP化、コンタクトシート生成）。
## 2026-11-24 第1波 最新状態（コンパクション前）
- 台本: mio 28本、megumi 28本、kotoko 28本 完成・lint 0/0。honoka は common 14本完成、romance を生成中（r4以降）。`config/story.json` は現時点220イベント（honoka common 14含む）。
- 画像: 第1波4名の立ち絵 48枚＋face 4枚完成。`assets/chars/` に WebP 高さ1400、`mio_face` 等256px。CG は mio/megumi/kotoko の9枚完成、honoka 3枚は未生成。`art_src/wave1_export.py` で書き出し済み（61件、honoka CG 3件待ち）。`asset_manifest.gd` に64パスを追記済み。
- `Cast.HEROINES` を8名へ更新済み。`tools/test_f0.gd` を8名期待値へ更新し、`F0 TEST OK` を確認。
- `godot --headless --path . --import` で新規画像をインポート済み。タイトルは mio/megumi/kotoko/sakura の4人表示、プロフィールは汐風6名（桜・楓子・澪・めぐみ・琴子・ほのか）＋夕凪2名を確認。
- ホームの汐風カードで澪だけ「M」プレースホルダ表示に見える（プロフィールでは澪のface表示あり）。要調査: `UI.face` の `mio_face.webp` 読み込み/カード描画。
- 次: honoka 28本完成→lint→`build_story.py`→honoka CG 3枚→`wave1_export.py --export`再実行→`asset_manifest`確認→8人版通年bot16構成→`npm run check`/`build`→画面撮影→STATE更新→プレビュー更新（公開しない）。
## 2026-11-24 第1波 完了
- 台本: 澪・めぐみ・琴子・ほのか 各28本、計112本を完成。`lint_story.py` は全8人で0 errors / 0 warnings。`config/story.json` は234イベント（既存122＋第1波112）。
- 画像: 第1波 立ち絵48枚＋face4枚＋CG12枚を `assets/chars` / `assets/cg` へ書き出し。`asset_manifest.gd` は139パス、欠損0。faceは顔中心の0.30比率へ調整し、ホームの「M」に見えたプレースホルダは解消（実際は引きすぎた顔アイコンだった）。
- UI: タイトルに澪・めぐみ・琴子・桜、プロフィールに汐風6名＋夕凪2名、ホームに学校タブと関係カードを表示。390×844 / 390×763 / 1280×720で撮影確認。横画面の関係カードは高さ650以上で420px表示に拡張し、4枚目が見えるようにした。
- テスト: `tools/test_f0.gd` PASS。`tests/bot_year.gd` 16構成すべて day358 / guard0 / スクリプトエラー0。第1波8構成は澪TRUE、めぐみTRUE、琴子TRUE/友情、ほのかTRUE/友情を確認。
- ビルド: `npm run check`、`npm run build`、`npm run check -- --pack` すべて exit 0。プレビューは generation efe8d6ee... / buildId 5fef450e... で ready。公開はしていない。
- 次: 第2波（つむぎ・莉緒・ひより・千歌音）。第1波と同じ順序（設定→台本28本×4→lint→build→立ち絵48＋face4→CG12→import→bot16→画面撮影→check/build/preview）。
## 2026-11-24 第2波 途中経過
- 台本: つむぎ28本（lint 0/0）、莉緒28本（lint 0/0）完成。ひより生成中（c4まで）、千歌音は未着手。生成は `tools/gen_wave2.py --char <id>`、チェックポイントは `data_src/.wave2_<id>.json`。
- 第2波データ: `tools/wave2_data.py` に4名の人物設定と28枠アウトライン。`tools/gen_wave2.py` は `gen_wave1.py` を再利用し WAVE_TAG=wave2。`tools/lint_story.py` は12人対応済み（HEROINESに4名追加、CG12パス追加）。
- 画像: 第2波 立ち絵48枚（制服6＋ユニフォーム6）×4名、face4枚、CG12枚（r/f/d）完成。`art_src/wave2_export.py` でWebP化、`wave2_export_manifest.json` 64件・欠損0。`assets/chars` / `assets/cg` へ配置し、`godot --import` 済み。
- `scripts/data/asset_manifest.gd` に第2波64パスを追記（総202パス、欠損0）。
- CG修正: ひよりr/dの英語文字を消去した `_clean.png` を正式ファイルへ上書き。つむぎrはgpt-image-2.5で再生成（nano-bananaのCONTENT_FILTER回避）。莉緒rも再生成。
- 未対応: `Cast.HEROINES` はまだ8名。ひより・千歌音の台本完成後に12名へ更新し、`config/story.json` 再ビルド、`tests/bot_year.gd` を24構成へ拡張する。
- 次: ひより完成→lint→千歌音生成→lint→HEROINES 12名→build_story→bot24→画面撮影（12人版）→check/build/preview→STATE更新。
## 2026-11-24 第2波 完了（12人版）
- ひより28本・千歌音28本を生成。第2波4名の計112本が完成し、全40ファイル346イベントのlintが 0 errors / 0 warnings。
- `Cast.HEROINES` を12名へ更新（tsumugi, rio, hiyori, chikane 追加）。`config/story.json` を346イベントへ再ビルド。
- `tools/test_f0.gd` の期待値を12人版へ更新し、全項目PASS。`game_state.gd` の初期化・旧セーブ移行はHEROINESループのため12名でも自動対応。
- `tests/bot_year.gd` に第2波8構成を追加し、24構成を通年実行。全員 day358 / guard0 / スクリプトエラー0。r/f双方でD1→ENDへ到達。
- UI撮影 390×844 / 390×763 / 1280×720。タイトルは「12人版」、汐風10名・夕凪2名のプロフィール、ホームの関係カード、ギャラリー36CGを確認。1280×720でも関係カード4枚目が見える。
- `npm run check` / `npm run build` / `npm run check -- --pack` はすべて exit 0（ok:true）。プレビューは旧サーバー（旧runtime）が原因で1回失敗したため、`sha-286e4c1ee793b25d` でサーバーを再起動し、再ビルド成功。generation `3b6af5b1…` / buildId `889b3d29…` でready。公開はしていない。
- 次: 第3波（すず・こはる・ひなた・なぎさ）。第2波と同じ順序（設定→立ち絵/CG→台本→データ統合→bot→UI→検証）で進める。
## 2026-11-24 第3波 途中経過（GitHub保存開始）
- GitHub: `https://github.com/hiyuuma/shiorally`（private）を新規作成し、初回プッシュ済み。コミット `7c7613a`。以降は段階ごとに `git add -A && git commit && git push github main` を行う。
- 第3波データ: `tools/wave3_data.py` に4名の人物設定＋28枠。`tools/gen_wave3.py` は `gen_wave1.py` を再利用し `WAVE_TAG=wave3`。`tools/lint_story.py` を16人対応（HEROINESに4名、CGS12追加、VOICE_ONLYから4名削除）。
- 台本: すず28本（lint 0/0）、こはる28本（lint 0/0）完成。ひなた生成中、なぎさ未着手。
- 画像: 第3波4名の制服・ユニフォーム素体8枚を生成。すず12枚（制服6＋ユニフォーム6）完成、こはる12枚完成、ひなた制服5枚を生成中、なぎさ未着手。背景ノイズが出たすず2枚は再生成済み。
- 画像仕様: `art_src/chars/<id>_{uniform,sport}_{normal,smile,sad,worried,shy,focus}.png`（1536×2304、透過）。第2波の `tsumugi_uniform_normal.png` / `tsumugi_sport_normal.png` を画風参照。表情は `generate_image_variation` で素体から作成。
- 次: ひなた/なぎさの台本・画像→第3波書き出し（wave3_export.py）→asset_manifest追記→Cast.HEROINES 16名→story.json 458イベント→bot32→UI撮影→check/build/preview→GitHub push。
## 2026-11-24 第3波 完了（16人版）
- 台本: すず・こはる・ひなた・なぎさの各28本、計112本を完成。全40ファイル458イベントのlintが 0 errors / 0 warnings。`config/story.json` は458イベント（16人×28＋共通10）。
- 画像: 第3波の立ち絵48枚（制服6＋ユニフォーム6）×4名、face 4枚、CG12枚（r/f/d）を生成。`art_src/wave3_export.py --export` でWebP化し、`wave3_export_manifest.json` 64件・欠損0。`assets/chars` / `assets/cg` へ配置し、`godot --import` 済み。表情はすず2枚・ひなた3枚を再生成して背景ノイズと迫真性を調整。
- `scripts/data/asset_manifest.gd` に第3波64パスを追記（総293パス、欠損0）。`Cast.HEROINES` を16名へ更新（suzu, koharu, hinata, nagisa 追加）。
- `tools/test_f0.gd` の期待値を16人版へ更新し、全項目PASS。`game_state.gd` の初期化・旧セーブ移行はHEROINESループのため16名でも自動対応。
- `tests/bot_year.gd` に第3波8構成を追加し、32構成を通年実行。全員 day358 / guard0 / スクリプトエラー0。第3波は suzu r/f、koharu r/f、hinata r/f、nagisa r/f のすべてでD1→ENDへ到達。
- UI撮影 390×844 / 390×763 / 1280×720。タイトルは「16人版」、汐風14名・夕凪2名のプロフィール、ホームの関係カード（汐風14）、ギャラリー48CG、すず個別プロフィールを確認。1280×720でも関係カードと立ち絵が破綻しない。
- `npm run check` / `npm run build` / `npm run check -- --pack` はすべて exit 0（ok:true）。visualCoverage は従来どおり `stale_rendered_evidence` で `requires_agent_review`（既知の運用状態）。
- プレビューを再ビルド。generation `2fee9869336ec9df…` / buildId `89255105d6894e42…` でready。公開はしていない。
- GitHub `hiyuuma/shiorally` へ第3波完成状態をコミット・プッシュ予定。次は第4波（九葉・まひる・伊織・芽依）。
## 2026-11-24 第4波 途中経過（九葉・まひる・伊織・芽依）
- `tools/wave4_data.py` に4名の人物設定＋28枠アウトラインを作成。`tools/gen_wave4.py` は `gen_wave1.py` を再利用し `WAVE_TAG=wave4`。`tools/lint_story.py` を20人対応（HEROINES/PLAYERSに4名、CGS12追加）。
- 台本: 九葉28本を生成中（c3付近、短尺リトライあり）。まひる・伊織・芽依は未着手。チェックポイントは `data_src/.wave4_<id>.json`。
- 画像: 第4波8素体を生成。九葉は長い黒髪のローサイドポニーで再生成、芽依は明るい栗色ボブ＋三つ編みで再生成。花篝＝深緑ブレザー／クリーム配線／ワインネクタイ、翠嶺＝スレートブルー／ペールブルー配線／ティールリボン。ユニフォームも同色。
- 表情差分: 九葉10枚完成。まひる10枚（sport worried/focusを再生成中）。伊織10枚・芽依10枚を生成中。レート制限が出たため5枚ずつに分割して実行。
- 未着手: 第4波CG12枚（r/f/d×4）、`wave4_export.py`、マニフェスト64パス、Cast 20名、story.json 570イベント、F0 20名、bot40、UI撮影、check/build/preview、GitHub push。
- 第4波のCG構図メモ: 九葉r=冬の花篝で手編み手袋、f=九葉・まひる・琴子の守備ノート、d=部室で最後のノート。まひるr=冬の街で手作りヘアピン、f=まひる・九葉・すずのノート、d=一年のノート。伊織r=部室で二人の記録ノート、f=伊織・芽依・つむぎの実験ノート、d=ホワイトボードの仮説。芽依r=冬の街で実験キット、f=芽依・伊織・ひなたの工夫ノート、d=失敗も残した実験ノート。
## 2026-11-25 v1.1 初回ガイド・物語ガイド・セーブコード
- 新規ゲーム時のみ表示する3ステップの初回ガイドを追加。`game.meta["guide"]` に進行を保存し、既存セーブには出さない。
- ホームの「関係」ヘッダーから開く物語ガイドを追加。進行可能な相手、次の解放条件、ルート期限、3年生の引退時期を一覧化し、「会いに行く」から交流へつなぐ。
- セーブ画面をスロット／セーブコードの2タブに拡張。JSON→gzip→Base64 と SHA-256 先頭12文字で `SMG1:` コードを発行し、検証付きで復元する。
- `project.godot` の version を 1.1.0、タイトル画面フッターを v1.1（16人版）へ更新。`docs/RELEASE_v1.1.md` を追加。
- 新規テスト `tests/save_code_probe.gd` / `tests/new_features_probe.gd` を追加。既存のF0・画面スモーク・タッチ系テストも再実行。
## 2026-11-24 完成版 v1.0 として凍結（16人版）
- ユーザー判断によりクレジット消費を抑えるため拡張を停止。第3波までの16人版を「スマッシュ・ガールズ 完成版 v1.0」として仕上げる。
- ゲームデータは `Cast.HEROINES` 16名、`config/story.json` 458イベント、`asset_manifest` 293パス、CG48枚。第4波の台本・画像・チェックポイントはゲームデータへ未統合。
- タイトル画面のローテーションを実装済みグループのみに変更し、フッターを「完成版 v1.0（16人版）」へ更新。`project.godot` の version を 1.0.0、説明を16人版へ更新。
- リリースノート `docs/RELEASE_v1.0.md` を追加。
- 最終確認: `npm run check` / `npm run build` / `npm run check -- --pack` は ok:true。プレビューを再ビルドし ready を確認。公開はしていない。
## 2026-11-24 タイトル変更「スマッシュ・ガールズ」
- ゲームタイトルを『汐風ラリー』から『スマッシュ・ガールズ』へ変更。`project.godot` の `config/name` を正本として、タイトル画面・年度末画面・読み込みHTML・共有メタデータ・検証スクリプトへ反映。
- タイトルロゴは「スマッシュ／ガールズ」の2行組み。スマホ縦画面ではロゴを上げ、キャラクターを少し下げて顔との重なりを解消。PC横画面は左側に2行ロゴ、キャラクターは右側のまま。
- 読み込み画面のタイトルは10文字に合わせてフォントサイズを調整し、スマホ・PCの両方で収まるようにした。
- `npm run check` / `npm run build` / `npm run check -- --pack` は ok:true。F0テストPASS。プレビュー再ビルド済み。
