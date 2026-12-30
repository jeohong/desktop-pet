#!/bin/sh
# 맥에서 실행: sh native/build.sh
set -e
cd "$(dirname "$0")"
mkdir -p bin
xcrun clang -dynamiclib -fobjc-arc -O2 -arch arm64 -arch x86_64 \
	-mmacosx-version-min=11.0 -framework Cocoa \
	macos_overlay.m -o bin/libmacos_overlay.dylib

# 빌드에 성공했을 때만 Godot에 등록한다
cat > ../macos_overlay.gdextension <<'CONF'
[configuration]
entry_symbol="macos_overlay_init"
compatibility_minimum="4.2"

[libraries]
macos.debug="res://native/bin/libmacos_overlay.dylib"
macos.release="res://native/bin/libmacos_overlay.dylib"
CONF
echo "빌드 완료. Godot을 완전히 종료했다가 다시 열어주세요."
