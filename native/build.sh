#!/bin/bash
# Builds the engine bridge. Usage: native/build.sh [linux] [macos] [windows] [android] [ios]
# Needs g++ for linux and `pip install ziglang` for the macOS and Windows cross-builds.
set -e
cd "$(dirname "$0")"
OUT=../bin
mkdir -p $OUT build
one() {  # target-name compiler-prefix extra-flags
	local T=$1; shift; local CXX="$1"; shift; local FLAGS="$*"
	mkdir -p build/$T
	local jobs=()
	for f in lua/cpp/*.cpp; do
		o=build/$T/l_$(basename $f .cpp).o
		[ -f $o ] || echo "$CXX $FLAGS -O2 -std=c++17 -Ilua/src -Ilua -c $f -o $o"
	done > build/$T/cmds.txt
	for f in ocgcore/*.cpp; do
		o=build/$T/$(basename $f .cpp).o
		[ -f $o ] || echo "$CXX $FLAGS -O2 -std=c++17 -fno-rtti -DOCGCORE_EXPORT_FUNCTIONS -Ilua/src -Ilua -c $f -o $o"
	done >> build/$T/cmds.txt
	# (one command per line, two at a time; -0 because macOS's xargs -I has a short line limit)
	[ -s build/$T/cmds.txt ] && tr "\n" "\0" < build/$T/cmds.txt | xargs -0 -n 1 -P 2 sh -c
	$CXX $FLAGS -O2 -std=c++17 -I. -Ilua/src -c bridge.cpp -o build/$T/zz_bridge.o
}
for what in "$@"; do
	case $what in
	linux)
		one linux "g++" -fPIC -fvisibility=hidden
		g++ -shared -o $OUT/libocgbridge.linux.x86_64.so build/linux/*.o -static-libstdc++ -static-libgcc -Wl,--exclude-libs,ALL
		;;
	macos)
		for A in aarch64 x86_64; do
			one $A-macos "python3 -m ziglang c++ -target $A-macos.11.0" -fvisibility=hidden
			python3 -m ziglang c++ -target $A-macos.11.0 -shared -s -o build/ocgbridge.$A.dylib build/$A-macos/*.o
		done
		python3 fat.py build/ocgbridge.aarch64.dylib build/ocgbridge.x86_64.dylib $OUT/libocgbridge.macos.dylib
		;;
	windows)
		one x86_64-windows-gnu "python3 -m ziglang c++ -target x86_64-windows-gnu"
		python3 -m ziglang c++ -target x86_64-windows-gnu -shared -s -o $OUT/ocgbridge.windows.x86_64.dll build/x86_64-windows-gnu/*.o
		rm -f $OUT/*.lib $OUT/*.pdb
		;;
	android)
		# (0.96.0) Android, 64-bit ARM: needs the NDK (ANDROID_NDK_ROOT). Built in the cloud
		# (.github/workflows/mobile-native.yml): the NDK cannot be downloaded where the game is made.
		NDK=${ANDROID_NDK_ROOT:?set ANDROID_NDK_ROOT}
		ACXX="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang++"
		one android-arm64 "$ACXX" -fPIC -fvisibility=hidden -DXROADS_LINK
		$ACXX -shared -s -o $OUT/libocgbridge.android.arm64.so build/android-arm64/*.o -static-libstdc++ \
			-Wl,--exclude-libs,ALL -Wl,-z,max-page-size=16384 -Wl,--no-undefined -lm -llog -ldl
		;;
	ios)
		# (0.96.0) iPhone and iPad: a small dynamic library in an xcframework. Needs Xcode (built in the cloud).
		# Godot's iOS export wraps the dylib as Frameworks/libocgbridge.ios.framework/libocgbridge.ios, so its
		# install name must say exactly that, or the app stops at launch ("Library not loaded", 0.96.0).
		SDK=$(xcrun --sdk iphoneos --show-sdk-path)
		ICXX="xcrun --sdk iphoneos clang++ -arch arm64 -miphoneos-version-min=15.0 -isysroot $SDK"
		# (0.98.2) Crossroads Link (Go, tools/netlink/build_mobile.sh ios) goes inside this library when it was built.
		LINK_D=""; LINK_L=""
		if [ -f build/libcrossroadslink.ios.a ]; then
			LINK_D="-DXROADS_LINK_STATIC"
			LINK_L="build/libcrossroadslink.ios.a -framework CoreFoundation -framework Security -framework SystemConfiguration -framework Network -lresolv"
		fi
		one ios-arm64 "$ICXX" -fPIC -fvisibility=hidden $LINK_D
		$ICXX -dynamiclib -o build/libocgbridge.ios.dylib build/ios-arm64/*.o $LINK_L -install_name @rpath/libocgbridge.ios.framework/libocgbridge.ios -Wl,-headerpad_max_install_names
		strip -x build/libocgbridge.ios.dylib
		rm -rf $OUT/ocgbridge.ios.xcframework
		xcodebuild -create-xcframework -library build/libocgbridge.ios.dylib -output $OUT/ocgbridge.ios.xcframework
		;;
	esac
done
ls -la $OUT
