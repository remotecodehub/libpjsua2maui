FROM ubuntu:20.04

ARG ANDROID_ABI
ARG ANDROID_MIN_API=28
ARG ANDROID_TARGET_API=28
ARG ANDROID_NDK_VERSION=r28
ARG OPENSSL_SOURCE_VERSION=1.1.1s

ENV DEBIAN_FRONTEND=noninteractive
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV ANDROID_SDK_ROOT=/root/android-sdk
ENV ANDROID_NDK_HOME=/root/android-sdk/ndk/android-ndk-${ANDROID_NDK_VERSION}

RUN apt-get update && apt-get install -y --no-install-recommends \
    wget unzip curl openjdk-17-jdk build-essential perl nasm \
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

RUN set -eux; \
    mkdir -p /root/build; \
    wget -q "https://www.openssl.org/source/openssl-${OPENSSL_SOURCE_VERSION}.tar.gz" -O /tmp/openssl.tar.gz; \
    tar -xzf /tmp/openssl.tar.gz -C /root/build; \
    rm /tmp/openssl.tar.gz

RUN set -eux; \
    case "$ANDROID_ABI" in \
      armeabi-v7a) OPENSSL_TARGET=android-arm; NDK_TRIPLE=armv7a-linux-androideabi ;; \
      arm64-v8a) OPENSSL_TARGET=android-arm64; NDK_TRIPLE=aarch64-linux-android ;; \
      x86) OPENSSL_TARGET=android-x86; NDK_TRIPLE=i686-linux-android ;; \
      x86_64) OPENSSL_TARGET=android-x86_64; NDK_TRIPLE=x86_64-linux-android ;; \
      *) echo "Unsupported ANDROID_ABI: '$ANDROID_ABI'" >&2; exit 1 ;; \
    esac; \
    TOOLCHAIN="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64"; \
    test -x "$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang"; \
    cd "/root/build/openssl-${OPENSSL_SOURCE_VERSION}"; \
    PATH="$TOOLCHAIN/bin:$PATH" CC="$TOOLCHAIN/bin/${NDK_TRIPLE}${ANDROID_MIN_API}-clang" \
      ./Configure "$OPENSSL_TARGET" \
        --prefix="/root/outputs/libs/${ANDROID_ABI}" \
        --openssldir="/root/outputs/libs/${ANDROID_ABI}" \
        no-shared; \
    PATH="$TOOLCHAIN/bin:$PATH" make --jobs="$(nproc)"; \
    PATH="$TOOLCHAIN/bin:$PATH" make install_sw; \
    test -f "/root/outputs/libs/${ANDROID_ABI}/lib/libssl.a"; \
    test -f "/root/outputs/libs/${ANDROID_ABI}/lib/libcrypto.a"

WORKDIR /root
