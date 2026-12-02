#!/bin/bash
# (0.98.2) Crossroads Link as a library for the phones, built in the cloud (.github/workflows/mobile-native.yml):
#   tools/netlink/build_mobile.sh android   -> bin/libcrossroadslink.android.arm64.so  (needs ANDROID_NDK_ROOT)
#   tools/netlink/build_mobile.sh ios       -> native/build/libcrossroadslink.ios.a     (needs Xcode)
# The game's native bridge starts it (native/bridge.cpp, ops 900-902); see lib.go.
set -e
cd "$(dirname "$0")"
HERE=$(pwd)
ROOT=$HERE/../..
TS=v1.86.5
WORK=${NETLINK_WORK:-/tmp/xroads-netlink-m}
[ -d $WORK/ts ] || git clone -q --depth 1 --branch $TS https://github.com/tailscale/tailscale $WORK/ts
mkdir -p $WORK/ts/cmd/crossroads-link
cp $HERE/main.go $HERE/lib.go $HERE/android.go $WORK/ts/cmd/crossroads-link/
cd $WORK/ts
export GOFLAGS=-mod=mod GOTOOLCHAIN=local
go get github.com/wlynxg/anet@v0.0.5
for what in "$@"; do
	case $what in
	android)
		NDK=${ANDROID_NDK_ROOT:?set ANDROID_NDK_ROOT}
		CC=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang \
		CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -tags xroadslib -buildmode=c-shared -trimpath \
			-ldflags "-s -w -checklinkname=0 -extldflags=-Wl,-z,max-page-size=16384" \
			-o $ROOT/bin/libcrossroadslink.android.arm64.so ./cmd/crossroads-link
		rm -f $ROOT/bin/libcrossroadslink.android.arm64.h
		ls -la $ROOT/bin/libcrossroadslink.android.arm64.so
		;;
	ios)
		SDK=$(xcrun --sdk iphoneos --show-sdk-path)
		mkdir -p $ROOT/native/build
		CC="$(xcrun --sdk iphoneos -f clang)" CGO_ENABLED=1 GOOS=ios GOARCH=arm64 \
		CGO_CFLAGS="-isysroot $SDK -arch arm64 -miphoneos-version-min=15.0" \
		CGO_LDFLAGS="-isysroot $SDK -arch arm64 -miphoneos-version-min=15.0" \
			go build -tags xroadslib -buildmode=c-archive -trimpath -o $ROOT/native/build/libcrossroadslink.ios.a ./cmd/crossroads-link
		ls -la $ROOT/native/build/libcrossroadslink.ios.a
		;;
	esac
done
