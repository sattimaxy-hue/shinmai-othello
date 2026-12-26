# SCOUTER for AURA — 戦闘力測定（軍曹版）

XREAL AURA（Android XR、両眼1920×1200/eye）向けWebアプリ／PWA。ファンメイド・個人利用、オリジナルUI。

公開URL: https://sattimaxy-hue.github.io/shinmai-othello/aura-scouter/

## 開き方（軍曹）
1. AURAのChromeで上記URLを開く
2. 必要ならChromeメニューから「ホーム画面に追加」／「アプリをインストール」でPWA化（manifest・アイコン・Service Worker付き）

## 使い方
- 「カメラで測定」：MediaPipe顔検出（端末内処理のみ、映像の保存・送信なし）。顔を向けると自動測定。カメラが使えない環境ではシミュレーション測定へ自動フォールバック
- 「シミュレーション測定」：スキャン演出→カウントアップ→ランク表示
- 操作：ピンチ（クリック）で大きなボタン、キーボード Space=測定 / C=カメラ / F=カメラ切替 / M=音ON・OFF
- 分布は旧版通り：55%一般（NORMAL）／31%戦士（WARRIOR）／12%エリート（ELITE）／2%危険域（DANGER、100,000以上でオーバーロード演出）

## 軍曹向け最適化
- 大画面HUD：左に状態・時計、右にランク表、中央照準＋大きな戦闘力数字
- ピンチで押しやすい大きなボタン、黒背景グリーンHUD
- PWA manifest（fullscreen・landscape・アイコン192/512）＋Service Worker（アプリシェルのみキャッシュ、CDNは素通し）

## 未確認事項
- AURAのブラウザでWebページへのカメラ許可が通るか（実機未確認）。通らない場合はシミュレーション測定になる
- 実機でのピンチ操作感、ビープ音の有無・音量、PWAインストール可否
