# STATE（開発継続メモ）— 汐風ラリー ①3名版

更新: 2026-11-19 14:55 JST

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
