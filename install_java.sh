#!/bin/bash

if [ "$EUID" -ne 0 ]; then
  echo "Root privileges required"
  exit 1
fi

echo "=== Installing Java from official Adoptium binaries ==="

echo "Select package type:"
echo "1. JDK (development tools)"
echo "2. JRE (runtime environment -- recommended for regular users)"
read -p "Enter number: " type_choice

if [ "$type_choice" = "2" ]; then
  JAVA_TYPE="jre"
else
  JAVA_TYPE="jdk"
fi

echo "Select Java version (e.g.: 17, 21, 23, 25):"
read -p "Version: " java_version

if [[ -z "$java_version" ]]; then
  echo "No version specified. Exiting."
  exit 1
fi

echo "Set the downloaded version as default?"
read -p "y/N: " update

if [ "$update" = "N" -o "$update" = "n" -o -z "$update" ]; then
  UPDATE=FALSE
else
  UPDATE=TRUE
fi

ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64)
    ARCH_URL="x64"
    ;;
  aarch64|arm64)
    ARCH_URL="aarch64"
    ;;
  *)
    echo "Unsupported architecture: $ARCH"
    exit 1
    ;;
esac

DOWNLOAD_URL="https://api.adoptium.net/v3/binary/latest/${java_version}/ga/linux/${ARCH_URL}/${JAVA_TYPE}/hotspot/normal/eclipse?project=jdk"

INSTALL_DIR="/usr/lib/jvm"
TMP_DIR="/tmp/java_install"

if ! curl --output /dev/null --silent --head --fail "$DOWNLOAD_URL"; then
  echo "Error: Java version $java_version not found on Adoptium servers."
  echo "The version may not be released yet or was specified incorrectly."
  exit 1
fi

mkdir -p "$INSTALL_DIR"
mkdir -p "$TMP_DIR"

echo "Downloading Java $java_version ($ARCH_URL)..."
curl -L "$DOWNLOAD_URL" -o "$TMP_DIR/java.tar.gz"

echo "Extracting archive..."
TARGET_FOLDER_NAME=$(tar -tf "$TMP_DIR/java.tar.gz" | head -n 1 | cut -f1 -d"/")
tar -xzf "$TMP_DIR/java.tar.gz" -C "$INSTALL_DIR"
FINAL_PATH="$INSTALL_DIR/$TARGET_FOLDER_NAME"

if [ "$UPDATE" = "TRUE" ]; then
  echo "Integrating into system (update-alternatives)..."
  update-alternatives --install /usr/bin/java java "$FINAL_PATH/bin/java" 100
  if [ -f "$FINAL_PATH/bin/javac" ]; then
    update-alternatives --install /usr/bin/javac javac "$FINAL_PATH/bin/javac" 100
  fi

  update-alternatives --set java "$FINAL_PATH/bin/java"
  if [ -f "$FINAL_PATH/bin/javac" ]; then
    update-alternatives --set javac "$FINAL_PATH/bin/javac"
  fi
fi


rm -r "$TMP_DIR"

echo "=== Installation completed successfully! ==="
java -version
