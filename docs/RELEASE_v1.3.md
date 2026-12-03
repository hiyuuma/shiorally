# スマッシュ・ガールズ v1.3
16人版 v1.2 に、TRUE END後の短編「After Story」、エンディングシェアカード、周回の判断を助けるQoLを追加したアップデート。

## 追加した機能

### 1. After Story（16人分）
TRUE ENDを迎えた相手の、一年後の短編を追加した。各話は7〜8行の会話と締めの一文で構成され、体育館・海辺・教室など、その相手に合った背景とBGMで再生する。立ち絵は通常の表情差分を使い、CGの舞台と本文が食い違わないようにしている。

ギャラリーの「回想」タブにAfter Storyセクションを追加した。TRUE ENDを迎えた相手だけが解放され、未読・既読・再読を区別して表示する。回収レポートの母数は、CG48件、エンド65件、デート思い出48件、After Story16件の合計177件に更新した。人物別の満点も11件に変更している。

結果画面では、TRUE ENDのときだけ「After Storyを読む」ボタンが表示される。通常のエンドでも、ギャラリーから後で読むことができる。

### 2. エンディングシェアカード
結果画面に「シェアカード」ボタンを追加した。1080×1350の縦長PNGをゲーム内で描画し、エンディングの種類、相手の名前、ランク、総合点、チーム力、指導力、プレイ時間、選んだ道、After Storyの一節を1枚にまとめる。

Web版ではWeb Share APIに対応した環境では画像付き共有シートを開き、非対応の環境ではPNGのダウンロードにフォールバックする。ネイティブ実行時は `user://smash_girls_ending.png` に保存する。共有画像は端末内で生成され、外部サーバーへは送信しない。

### 3. 周回QoL
ホームの行動パネルに、ルート固定前は「ルート選択まで、あとX日（9/30期限）」、固定後は「ルート固定：桜（恋愛）」のような表示を追加した。9月30日を過ぎるとルートが確定するため、周回の見通しを立てやすくしている。

ルート固定の確認文には「他の相手の恋愛・友情ルートは選べなくなります」を明記した。固定は取り消せないため、決定前に影響範囲が分かるようにした。

バックログには話者・セリフの検索欄を追加した。入力に合わせて行を絞り込み、表示件数と全件数を並べて表示する。該当がない場合は「該当するログがありません。」と表示する。

## バージョン
- `project.godot` の `config/version` を `1.3.0` に更新
- タイトル画面フッターを `v1.3（16人版）` に更新
- After Storyデータを `config/after_stories.json` に追加
- シェアカード描画を `scripts/ui/share_card.gd` に追加

## 検証
- `tests/v13_probe.gd`（After Story 16話、イベント生成、立ち絵使用、ギャラリーのAfterセクションとロック表示、結果画面のAfter/シェアボタン、シェアカードの1080×1350出力、ルート期限・固定表示、バックログ検索）16項目PASS
- `test/test_suite.gd`（42 checks PASS）
- `npm run check` / `npm run build` / `npm run check -- --pack`
- 実レンダラー（xvfb）で 390×844、390×763、1280×720 の結果画面、ギャラリー、ホーム、After Story、バックログ検索、シェアカードをキャプチャ
- 公開URL `https://shiorally-9snkor25.manus.game/` をChromiumで起動し、タイトル画面の `v1.3（16人版）` 表記、PCK/WASMの読み込み、`smgShareImage` / `smgDownloadDataUrl` の存在を確認

### 画面キャプチャ
![公開タイトル画面](screenshots_v13/public_title_v1.3.png)
![結果画面（モバイル）](screenshots_v13/result_mobile_390x844.png)
![After Story](screenshots_v13/after_story_mobile.png)
![ギャラリーのAfter Storyセクション](screenshots_v13/gallery_after_mobile.png)
![ルート期限の表示](screenshots_v13/hub_deadline_mobile.png)
![シェアカード](screenshots_v13/share_card_1080x1350.png)

## 既知の範囲
- シェアカードのWeb共有は、Web Share APIの画像共有に対応したブラウザに依存する。実機iPhone/Androidでの共有シート表示は未確認で、非対応環境ではダウンロードになる。
- PWAのホーム画面追加は、実機iPhone/Androidでの最終確認をしていない。完全オフライン起動には対応しない。
- After Storyは既存の背景・立ち絵・BGMを再利用しており、専用CGは追加していない。
- シェアカードはエンディングの内容を含むため、共有範囲はプレイヤーが選ぶ必要がある。
