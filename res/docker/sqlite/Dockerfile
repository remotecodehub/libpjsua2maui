FROM ubuntu:20.04

ARG ANDROID_ABI
ARG ANDROID_MIN_API=28
ARG ANDROID_TARGET_API=28
ARG ANDROID_NDK_VERSION=r28
ARG SQLITE_VERSION=version-3.45.1

ENV DEBIAN_FRONTEND=noninteractive
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV ANDROID_SDK_ROOT=/root/android-sdk
ENV ANDROID_NDK_HOME=/root/android-sdk/ndk/android-ndk-${ANDROID_NDK_VERSION}

RUN apt-get update && apt-get install -y --no-install-recommends \
    wget unzip git curl openjdk-17-jdk build-essential \
    autoconf automake libtool cmake ninja-build tcl \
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
    yes | "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" "platforms;android-${ANDROID_TARGET_API}" "platform-tools"; \
    mkdir -p "$ANDROID_SDK_ROOT/ndk"; \
    wget -q "https://dl.google.com/android/repository/android-ndk-${ANDROID_NDK_VERSION}-linux.zip" -O /tmp/ndk.zip; \
    unzip -q /tmp/ndk.zip -d "$ANDROID_SDK_ROOT/ndk"; \
    rm /tmp/ndk.zip; \
    test -x "$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-ar"

WORKDIR /root/build
RUN git clone https://github.com/sqlite/sqlite.git sqlite \
    && cd sqlite \
    && git checkout "$SQLITE_VERSION"
WORKDIR /root/build/sqlite

RUN set -eux; \
    case "$ANDROID_ABI" in \
      armeabi-v7a) NDK_TRIPLE=armv7a-linux-androideabi; HOST=arm-linux-androideabi ;; \
      arm64-v8a) NDK_TRIPLE=aarch64-linux-android; HOST=aarch64-linux-android ;; \
      x86) NDK_TRIPLE=i686-linux-android; HOST=i686-linux-android ;; \
      x86_64) NDK_TRIPLE=x86_64-linux-android; HOST=x86_64-linux-android ;; \
      *) echo "Unsupported ANDROID_ABI: '$ANDROID_ABI'" >&2; exit 1 ;; \
    esac; \
    TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64"; \
    test -x "$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang"; \
    export CC="$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang"; \
    export AR="$TOOLCHAIN/bin/llvm-ar"; \
    export RANLIB="$TOOLCHAIN/bin/llvm-ranlib"; \
    export STRIP="$TOOLCHAIN/bin/llvm-strip"; \
    ./configure \
      --host="$HOST" \
      --disable-shared \
      --enable-static \
      --prefix="/root/outputs/${ANDROID_ABI}" \
      CFLAGS="-Os -fPIC"; \
    make --jobs="$(nproc)"; \
    make install; \
    test -f "/root/outputs/${ANDROID_ABI}/lib/libsqlite3.a"; \
    test -f "/root/outputs/${ANDROID_ABI}/include/sqlite3.h"

WORKDIR /root
