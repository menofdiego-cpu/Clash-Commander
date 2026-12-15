#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

ASSETS="app/src/main/assets"
MODEL="sherpa-onnx-zipformer-en-2023-04-01"
JNI="app/src/main/jniLibs/arm64-v8a"

mkdir -p "$ASSETS/$MODEL" "$JNI"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

BASE="https://github.com/k2-fsa/sherpa-onnx/releases/download"

echo "Downloading speech model..."
curl -fL --retry 3 "$BASE/asr-models/$MODEL.tar.bz2" -o "$TMP/model.tar.bz2"

tar -xjf "$TMP/model.tar.bz2" -C "$TMP"

for FILE in encoder-epoch-99-avg-1.int8.onnx decoder-epoch-99-avg-1.int8.onnx joiner-epoch-99-avg-1.int8.onnx tokens.txt bpe.model; do
    SRC="$(find "$TMP" -type f -name "$FILE" -print -quit)"
    test -n "$SRC"
    cp "$SRC" "$ASSETS/$MODEL/$FILE"
done

echo "Downloading voice detection model..."
curl -fL --retry 3 "$BASE/asr-models/silero_vad.onnx" -o "$ASSETS/silero_vad.onnx"

echo "Downloading Android native libraries..."
curl -fL --retry 3 "$BASE/v1.12.23/sherpa-onnx-v1.12.23-android.tar.bz2" -o "$TMP/android.tar.bz2"

mkdir -p "$TMP/android"
tar -xjf "$TMP/android.tar.bz2" -C "$TMP/android"

for LIB in libonnxruntime.so libsherpa-onnx-jni.so libsherpa-onnx-c-api.so libsherpa-onnx-cxx-api.so; do
    SRC="$(find "$TMP/android" -type f -path "*/arm64-v8a/$LIB" -print -quit)"
    if [ -z "$SRC" ]; then
        echo "ERROR: Missing ARM64 library $LIB"
        find "$TMP/android" -name "*.so"
        exit 1
    fi
    cp "$SRC" "$JNI/$LIB"
done

test -s "$ASSETS/$MODEL/bpe.vocab"

echo "All required speech dependencies installed."
ls -lh "$JNI"
