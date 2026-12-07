FROM ubuntu:20.04

ARG ANDROID_ABI
ARG ANDROID_MIN_API=28
ARG ANDROID_TARGET_API=28
ARG ANDROID_NDK_VERSION=r28b
ARG OPENH264_VERSION=v2.3.0

ENV DEBIAN_FRONTEND=noninteractive
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV ANDROID_SDK_ROOT=/root/android-sdk
ENV ANDROID_NDK_HOME=/root/android-sdk/ndk/android-ndk-${ANDROID_NDK_VERSION}

RUN apt-get update && apt-get install -y --no-install-recommends \
    wget unzip git curl openjdk-17-jdk build-essential nasm \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    case "$ANDROID_MIN_API:$ANDROID_TARGET_API" in *[!0-9:]*|:*|*:) echo "ANDROID_MIN_API and ANDROID_TARGET_API must be integers" >&2; exit 1 ;; esac; \
    test "$ANDROID_MIN_API" -le "$ANDROID_TARGET_API" || { echo "ANDROID_MIN_API must not exceed ANDROID_TARGET_API" >&2; exit 1; }

RUN set -eux; \
    mkdir -p "$ANDROID_SDK_ROOT/cmdline-tools/tmp" "$ANDROID_SDK_ROOT/cmdline-tools/latest"; \
    wget -q https://dl.google.com/android/repository/commandlinetools-linux-8512546_latest.zip -O /tmp/sdk-tools.zip; \
    unzip -q /tmp/sdk-tools.zip -d "$ANDROID_SDK_ROOT/cmdline-tools/tmp"; \
    mv "$ANDROID_SDK_ROOT/cmdline-tools/tmp/cmdline-tools/"* "$ANDROID_SDK_ROOT/cmdline-tools/latest/"; \
    rm -rf "$ANDROID_SDK_ROOT/cmdline-tools/tmp" /tmp/sdk-tools.zip; \
    yes | "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" "build-tools;34.0.0" "platforms;android-${ANDROID_TARGET_API}" "platform-tools"; \
    mkdir -p "$ANDROID_SDK_ROOT/ndk"; \
    wget -q "https://dl.google.com/android/repository/android-ndk-${ANDROID_NDK_VERSION}-linux.zip" -O /tmp/ndk.zip; \
    unzip -q /tmp/ndk.zip -d "$ANDROID_SDK_ROOT/ndk"; \
    rm /tmp/ndk.zip; \
    test -x "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-ar"

WORKDIR /root/build
RUN git clone --branch "$OPENH264_VERSION" --depth 1 https://github.com/cisco/openh264.git openh264
WORKDIR /root/build/openh264
RUN sed -e "/binaries: decdemo encdemo/ s/^#*/#/" -i ./build/platform-android.mk
RUN printf '#!/bin/sh\nexec /usr/bin/nasm -DX86_32_PICASM "$@"\n' > /usr/local/bin/nasm-pic \
    && chmod +x /usr/local/bin/nasm-pic

RUN set -eux; \
    TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64"; \
    case "$ANDROID_ABI" in \
      armeabi-v7a) TARGET=arm; NDK_TRIPLE=armv7a-linux-androideabi; ABI_TRIPLE=arm-linux-androideabi; USE_ASM=Yes ;; \
      arm64-v8a) TARGET=arm64; NDK_TRIPLE=aarch64-linux-android; ABI_TRIPLE=aarch64-linux-android; USE_ASM=Yes ;; \
      x86_64) TARGET=x86_64; NDK_TRIPLE=x86_64-linux-android; ABI_TRIPLE=x86_64-linux-android; USE_ASM=Yes ;; \
      x86) TARGET=x86; NDK_TRIPLE=i686-linux-android; ABI_TRIPLE=i686-linux-android; USE_ASM=No ;; \
      *) echo "Unsupported ANDROID_ABI: '$ANDROID_ABI'" >&2; exit 1 ;; \
    esac; \
    test -x "$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang"; \
    export CC="$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang"; \
    export CXX="$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang++"; \
    export LD="$CXX"; \
    export CFLAGS="--sysroot=$TOOLCHAIN/sysroot -target $ABI_TRIPLE -D__ANDROID_API__=$ANDROID_MIN_API -fPIC"; \
    export LDFLAGS="--sysroot=$TOOLCHAIN/sysroot -fPIC -Wl,-z,max-page-size=16384 -lc++_shared -lc -lm"; \
    if [ "$ANDROID_ABI" = x86 ]; then export NASM=/usr/local/bin/nasm-pic NASMFLAGS="-DX86_32_PICASM"; fi; \
    make OS=android ARCH="$TARGET" SYSROOT="$TOOLCHAIN/sysroot" TARGET=android NDKROOT="$ANDROID_NDK_HOME" \
      APP_PLATFORM="android-${ANDROID_MIN_API}" APP_STL=c++_shared NDK_TOOLCHAIN_VERSION=clang \
      CC="$CC" CXX="$CXX" LD="$LD" CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS" \
      NASMFLAGS="${NASMFLAGS:-}" NASM="${NASM:-nasm}" USE_ASM="$USE_ASM"; \
    make PREFIX="/root/outputs/libs/${ANDROID_ABI}" OS=android ARCH="$TARGET" SYSROOT="$TOOLCHAIN/sysroot" \
      TARGET=android NDKROOT="$ANDROID_NDK_HOME" APP_PLATFORM="android-${ANDROID_MIN_API}" \
      APP_STL=c++_shared NDK_TOOLCHAIN_VERSION=clang CC="$CC" CXX="$CXX" LD="$LD" \
      CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS" USE_ASM="$USE_ASM" install; \
    test -f "/root/outputs/libs/${ANDROID_ABI}/lib/libopenh264.a"; \
    test -d "/root/outputs/libs/${ANDROID_ABI}/include"

WORKDIR /root
