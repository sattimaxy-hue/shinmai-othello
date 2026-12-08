#!/bin/bash
# setup-boxart.sh — TACTICAL ARCADE 用カバーアート自動取得（Mac側）
#
# やること:
#   1. adb で端末の /sdcard/ROMS 配下の ROM 一覧を取得する
#   2. 拡張子から機種を判定し、Libretro 公式サムネイル配布の Named_Boxarts に
#      「ROMファイル名（拡張子なし）.png」と完全一致するものがあるか探す
#        第1候補: https://thumbnails.libretro.com/<機種名>/Named_Boxarts/<名前>.png
#        第2候補: https://raw.githubusercontent.com/libretro-thumbnails/<repo>/master/Named_Boxarts/<名前>.png
#      （どちらも Libretro 公式プロジェクトの配布経路）
#   3. 取得できたものだけを adb push で /sdcard/ROMS/boxart/<機種キー>/ へ送る
#      名前が一致しない ROM は無理に当てず「未取得」として報告する
#      （ランチャー側ではプレースホルダー表示になります）
#
# 前提: 軍曹が adb 接続済みであること。端末に既にあるアートはスキップします。
set -u

ROMS_REMOTE="/sdcard/ROMS"
TMPDIR_LOCAL="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_LOCAL"' EXIT

# 拡張子 -> 「機種キー | thumbnails.libretro.com の機種フォルダ名 | GitHub repo 名」
system_for_ext() {
  case "$1" in
    nes) echo "nes|Nintendo - Nintendo Entertainment System|Nintendo_-_Nintendo_Entertainment_System" ;;
    smc|sfc) echo "snes|Nintendo - Super Nintendo Entertainment System|Nintendo_-_Super_Nintendo_Entertainment_System" ;;
    gb) echo "gb|Nintendo - Game Boy|Nintendo_-_Game_Boy" ;;
    gbc) echo "gbc|Nintendo - Game Boy Color|Nintendo_-_Game_Boy_Color" ;;
    gba) echo "gba|Nintendo - Game Boy Advance|Nintendo_-_Game_Boy_Advance" ;;
    z64|n64|v64) echo "n64|Nintendo - Nintendo 64|Nintendo_-_Nintendo_64" ;;
    md|gen) echo "md|Sega - Mega Drive - Genesis|Sega_-_Mega_Drive_-_Genesis" ;;
    sms) echo "sms|Sega - Master System - Mark III|Sega_-_Master_System_-_Mark_III" ;;
    gg) echo "gg|Sega - Game Gear|Sega_-_Game_Gear" ;;
    cue|bin|chd|iso) echo "ps1|Sony - PlayStation|Sony_-_PlayStation" ;;
    pce) echo "pce|NEC - PC Engine - TurboGrafx 16|NEC_-_PC_Engine_-_TurboGrafx_16" ;;
    *) echo "" ;;
  esac
}

# Libretro のサムネイル命名規則: &*/:`<>?\| は _ に置換される
sanitize() {
  echo "$1" | tr '&*/:`<>?\\|' '_'
}

urlencode() {
  python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$1"
}

if ! adb get-state >/dev/null 2>&1; then
  echo "adb で端末が見えません。軍曹を USB 接続してから再実行してください。"
  exit 1
fi

echo "== 端末の ROM 一覧を取得 =="
ROM_LIST="$(adb shell "find $ROMS_REMOTE -type f" | tr -d '\r')"
if [ -z "$ROM_LIST" ]; then
  echo "$ROMS_REMOTE にファイルが見つかりませんでした。"
  exit 1
fi

OK_LIST=""
MISS_LIST=""
SKIP_LIST=""

echo "$ROM_LIST" | while IFS= read -r rompath; do
  case "$rompath" in
    */boxart/*) continue ;;
  esac
  filename="$(basename "$rompath")"
  ext="$(echo "${filename##*.}" | tr 'A-Z' 'a-z')"
  base="${filename%.*}"
  info="$(system_for_ext "$ext")"
  [ -z "$info" ] && continue

  artkey="$(echo "$info" | cut -d'|' -f1)"
  sysname="$(echo "$info" | cut -d'|' -f2)"
  repo="$(echo "$info" | cut -d'|' -f3)"
  remote_art="$ROMS_REMOTE/boxart/$artkey/$base.png"

  if adb shell "[ -f \"$remote_art\" ]" >/dev/null 2>&1; then
    echo "  skip (配置済み): $base"
    continue
  fi

  thumb_name="$(sanitize "$base").png"
  enc_name="$(urlencode "$thumb_name")"
  enc_sys="$(urlencode "$sysname")"
  url1="https://thumbnails.libretro.com/$enc_sys/Named_Boxarts/$enc_name"
  url2="https://raw.githubusercontent.com/libretro-thumbnails/$repo/master/Named_Boxarts/$enc_name"
  local_png="$TMPDIR_LOCAL/$artkey-$base.png"

  if curl -fsSL -o "$local_png" "$url1" || curl -fsSL -o "$local_png" "$url2"; then
    adb shell mkdir -p "$ROMS_REMOTE/boxart/$artkey"
    if adb push "$local_png" "$remote_art" >/dev/null 2>&1; then
      echo "  OK: $base ($artkey)"
    else
      echo "  NG (push失敗): $base"
    fi
  else
    echo "  未取得: $base （Named_Boxarts に同名がありません）"
  fi
done

cat <<EOF

== 完了 ==
取得できたアートは $ROMS_REMOTE/boxart/<機種キー>/ に配置されました。
未取得のゲームはランチャー上でプレースホルダー表示になります。
手動で入れたい場合は、ROM と同じフォルダに同名の .png/.jpg を置くか、
$ROMS_REMOTE/boxart/<機種キー>/<ROM名>.png に置いてください。
EOF
