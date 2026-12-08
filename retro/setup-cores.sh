#!/bin/bash
# setup-cores.sh — TACTICAL ARCADE 用 RetroArch コアの半自動セットアップ（Mac側）
#
# やること:
#   1. Libretro 公式 buildbot (nightly / android / arm64-v8a) から対象コアの
#      <core>_libretro_android.so.zip をダウンロードして .so を展開する
#   2. adb で接続中の端末（軍曹）の /sdcard/RetroArch/cores-staging/ へ .so を転送する
#
# できないこと（Android の仕様）:
#   - RetroArch のコア置き場は /data/data/<pkg>/cores（アプリ私有領域）で、
#     root 無しでは他アプリ・adb からも書き込めない。
#   - 動的ライブラリ (.so) はアプリ私有領域の外から読み込めないという
#     Android のセキュリティポリシーがある（Libretro 公式フォーラム回答）。
#   - Android 版 RetroArch は起動ごとに Cores ディレクトリ設定を私有領域へ
#     リセットするため、retroarch.cfg の libretro_directory を書き換えて
#     外部ストレージを指す方法も使えない。
#   → 最後に RetroArch 内で「コアのインストール」を数タップ行う必要がある。
#     手順はこのスクリプトの終了時と README に記載。
#
# 使い方:
#   ./setup-cores.sh              # 既定セットを全部
#   ./setup-cores.sh mgba snes9x  # コア名を指定も可
set -u
cd "$(dirname "$0")"

BUILDBOT="https://buildbot.libretro.com/nightly/android/latest/arm64-v8a"
STAGING="/sdcard/RetroArch/cores-staging"
OUTDIR="cores-out"

# 既定セット（ランチャー対応表と一致させること）
DEFAULT_CORES="nestopia fceumm snes9x gambatte mgba genesis_plus_gx mupen64plus_next_gles3 pcsx_rearmed mednafen_pce_fast"
if [ $# -gt 0 ]; then
  CORES="$*"
else
  CORES="$DEFAULT_CORES"
fi

mkdir -p "$OUTDIR"

echo "== 1/3: buildbot からダウンロード =="
FAILED=""
for core in $CORES; do
  so="${core}_libretro_android.so"
  if [ -f "$OUTDIR/$so" ]; then
    echo "  skip (取得済み): $so"
    continue
  fi
  echo "  download: $so.zip"
  if curl -fsSL -o "$OUTDIR/$so.zip" "$BUILDBOT/$so.zip"; then
    unzip -o -q "$OUTDIR/$so.zip" -d "$OUTDIR" && rm -f "$OUTDIR/$so.zip"
  else
    echo "  !! 失敗: $core（buildbot に存在しない名前かもしれません）"
    FAILED="$FAILED $core"
  fi
done
if [ -n "$FAILED" ]; then
  echo "ダウンロードできなかったコア:$FAILED"
fi

echo "== 2/3: adb デバイス確認 =="
if ! adb get-state >/dev/null 2>&1; then
  echo "adb で端末が見えません。軍曹を USB 接続し、USBデバッグを許可してから再実行してください。"
  echo "（.so の展開までは完了しています: $OUTDIR/）"
  exit 1
fi

echo "== 3/3: 端末へ転送 ($STAGING) =="
adb shell mkdir -p "$STAGING"
for so in "$OUTDIR"/*_libretro_android.so; do
  [ -f "$so" ] || continue
  echo "  push: $(basename "$so")"
  adb push "$so" "$STAGING/"
done

cat <<EOF

== 完了（あと少しだけ手作業が必要です）==
.so は端末の $STAGING に転送されました。
Android の仕様で私有領域へは直接書けないため、最後に RetroArch 内で
コアごとに次の操作をしてください（1コアあたり数タップ）:

  RetroArch を開く → Load Core（コアを読み込む）
  → 「Install or Restore a Core（コアをインストール/復元）」
  → $STAGING 内の .so を選ぶ

これで .so が RetroArch の私有領域へコピーされ、TACTICAL ARCADE から
起動できるようになります。終わったら TACTICAL ARCADE の起動確認ダイアログで
「導入済みとして記録して起動」を押してください（次回から聞かなくなります）。

※ RetroArch の「オンラインアップデータ → コアダウンローダ」で直接入れる方法
  でも結果は同じです。その場合はこのスクリプト自体が不要になります。
EOF
