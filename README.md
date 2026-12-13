# Vulnerable JWT App

Rails 開発者のための日本語の実験ノート。鍵を持たない中継者、注文 API の運用者、発行者の順に立場を変え、観測した差を説明する。

## Windows / WSL2 で開始

Docker Desktop の Linux コンテナと WSL integration を有効にし、WSL の Ubuntu 等で実行。Docker Engine 28 以降と Compose v2、BuildKit を推奨。初回ビルドは公式 Ruby イメージとチェックサム固定の WEBrick をダウンロードする。

    git clone https://github.com/wonda-tea-coffee/vulnerable-jwt-app.git
    cd vulnerable-jwt-app
    docker compose up --build -d

数秒後に **http://127.0.0.1:8787/** を開く。接続できない場合は docker compose ps と docker compose logs book を確認。停止・削除は docker compose down。

**個人のローカル環境専用。** ポートの公開範囲を広げない。トンネル、ポート転送、共有プレビュー、本番デプロイは禁止。架空のデータだけを使う。鍵は起動時または実験時に生成する。入力メモと進捗はブラウザの localStorage に残るため、実際のトークンや個人情報を貼らない。章のリセットでその章の記録と表示を消去できる。サーバー側は各観測を独立に計算し、鍵も作り直すには docker compose restart book を使う。

## 学習ロードマップ

どの章からでも開始可能。予想を書き、A/B を実行し、開発者ツールの Network で応答を確認する。判定基準を満たしたら解答を開き、最後の問いを自分の言葉でまとめる。達成は自己申告。

| 章 | 観測する差 | 手を動かす場所 |
|---|---|---|
| 1 基本構造 | 署名と開示範囲 | Console と crypto.rb の issue |
| 2 動機 | 参照回数と障害時の可用性 | n=1〜8 と lab.rb の availability |
| 3 暗号 | 共有鍵と公開鍵の権限 | compare_keys のメッセージを編集 |
| 4 クレーム | 注文と請求、期限の境界 | errors と test.rb に境界例を追加 |
| 5 鍵管理 | ローテーションの順序 | RING と valid_signature? |
| 6 失効 | 端末削除とサーバー失効 | revoked と時刻の配列 |
| 7 機密性 | 中継と最終受信者の視界 | seal と unseal |
| 発展 | 鍵の保持と使用許可 | mobile.rb 単独で実行 |

    curl -i 'http://127.0.0.1:8787/lab/2/1?n=5'
    docker compose exec -T book ruby test.rb
    docker compose run --rm --no-deps book ruby mobile.rb

/lab/章番号/条件 の 0 が A、1 が B。外側の 200 は観測成功。内側の status が業務処理結果。ホスト上で Ruby を編集したら docker compose restart book。JS と CSS はリロードで反映する。Linux ではコンテナの nobody が教材ファイルを読める権限を保つこと。Web 実習なしでも発展章はイメージのビルド後に実行できる。

## 設計と適用範囲

- Rails のセッション自動処理を介さずバイト列と HTTP 境界を追うため、Ruby 4.0.10 と WEBrick 1.9.2 を採用。crypto.rb は Ruby 同梱機能で構成した固定入力用の例。任意入力の構文・型検証、鍵管理、リプレイ防止を網羅する本番ライブラリではない。
- server.rb は同一プロセス内に教材 :8787、発行局 :9100、注文 :9101、請求 :9102 を起動。後ろ3つはコンテナ内 loopback のみ。第2・4章は実 HTTP。鍵のメモリ分離はなく、第7章の中継や第6章の別コピーは関数内のモデル。時刻は固定の仮想秒。第2章は毎回中央照会、鍵取得済み、発行後の照会のみ 503。プロセス停止・実時間のタイムアウト・TLS・実ブラウザの Cookie 属性・更新券交換は再現しない。
- Compose の internal ネットワークでは検証環境でホストにポートが公開されなかったため通常の bridge を使用。外向き通信の完全遮断はない。アプリの通信先は固定の loopback。参考文献は任意の外部リンク。実習時の外部通信は不要。
- chapters.js に各章の出典、解答、比較用擬似コードを収録。登録クレームの必須化などは用途ごとの方針。RFC 8725 は安全な利用のための Best Current Practice。過去の方式混同や none の検証不備は原理と拒否方針を扱い、脆弱なライブラリや自由入力の認証突破環境は提供しない。Android は Ruby の概念モデルで実機の Keystore を使用しない。

## 動作確認記録

Linux の Docker Compose v2.40.3、Ruby 4.0.10 でビルドと起動を確認。test.rb は7章×2条件の HTTP 応答と個別の暗号・モバイル検査を含む18項目に成功。n=5 の照会数は 5/5/0、障害時の応答は 503/503/200。請求は署名成功かつ aud 不一致で401。誤った JWE 鍵で復号を拒否。mobile.rb 単独実行は denied、true、false。

Python Playwright と Chromium がある環境では起動中に python browser_test.py で全8章の遷移、初期非表示、実習、ソース表示、保存・再読込、リセットを検査できる。Linux Chromium で成功。Windows / WSL2 実機と Android 実機は未検証。

## 青葉書店の注文番号42を追う

各章の冒頭は架空の書店の開発記録です。解答欄では実装から一行を抜き出して読みます。通読するほか、次の順に設計判断だけを追うこともできます。

1. [第2章](http://127.0.0.1:8787/#2) で59秒目の判定を予想し、セッション方式から順に通信を記録する。ここでの照会は、会員 hana 一人に限定した状態確認。ID の有効性は注文側で固定値と照合する。
2. [計測課題](http://127.0.0.1:8787/#2/practice) の measure.rb を編集し、画面の件数を独立に検算する。
3. [第6章](http://127.0.0.1:8787/#6) で JWT 単独と会員照会を加えた場合を比べる。15秒目に守れたものと、20秒目に守れなかったものを一つずつ書く。
4. [設計課題](http://127.0.0.1:8787/#6/practice) の practice.rb で操作別に照会の有無を選ぶ。

    docker compose exec -T book ruby measure.rb

    docker compose exec -T book ruby check_practice.rb

上の2コマンドは練習用で、配布時は意図的に終了コード1となります。初期状態は計測4件が NG、操作別ルールは10件中5件が NG。各章の解答例を入れた状態で4件と10件すべての成功を確認済みです。編集はホストで行い、各ファイルの復元は本文の指示に従ってください。教材本体のテストは引き続き ruby test.rb です。

### 観測の前提

GET /case/session、/case/local、/case/checked は、発行から10・15・20・59・60秒後の判定を一括で再計算します。時刻と会員状態は checkout.rb の固定シナリオです。会員 DB の永続更新や実注文は発生しません。注文用 JWT は scope=checkout、通常の /lab では scope=read です。Cookie 方式ではセッション自体の期限は観測期間より長いと仮定します。各行の calls は注文 API から会員側への照会だけを数え、初回発行を含みません。http は親リクエストの下に子リクエストを並べたもので、タイムスタンプ順のパケット記録ではありません。

改訂後の Linux Compose 環境で本体のテストは計23項目に成功。追加の3経路、読み取り権限の拒否、操作別の参考実装を含みます。ブラウザ検査には予想、段階表示、通信記録、課題ソースの切り替えを追加しました。
