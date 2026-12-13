#!/bin/bash

# Will grab the latest CE linux release from https://www.cheatengine.org/downloads.php
# and extract it to a folder named `release` next to this script
# You might need to restart your pc if sharun doesn't create `AppDir` in this directory (It should create dirs on its own)

set -eu

# Always build in this script's directory regardless of the caller's cwd
cd "$(dirname "$0")"
unset APPDIR

ARCH="$(uname -m)"
SHARUN="https://raw.githubusercontent.com/pkgforge-dev/Anylinux-AppImages/main/useful-tools/quick-sharun.sh"
DEBLOATED_PKGS="https://raw.githubusercontent.com/pkgforge-dev/Anylinux-AppImages/refs/heads/main/useful-tools/get-debloated-pkgs.sh"

# You might need to comment UPINFO if building locally
#export UPINFO="gh-releases-zsync|${GITHUB_REPOSITORY%/*}|${GITHUB_REPOSITORY#*/}|latest|*$ARCH.AppImage.zsync"
export OUTNAME=cheatengine-anylinux-"$ARCH".AppImage
export DESKTOP=./cheatengine.desktop
export ICON=./cheatengine.png
export OUTPATH=./dist
export CE_URL=$(curl -fsSL https://www.cheatengine.org/downloads.php | grep -oiE 'https?[^"]*linux[^"]*\.zip' | head -n1 | cut -d'"' -f1)

#Remove leftovers
rm -rf AppDir dist appinfo release

# ADD LIBRARIES
wget --retry-connrefused --tries=30 "$SHARUN" -O ./quick-sharun
wget --retry-connrefused --tries=30 "$DEBLOATED_PKGS" -O ./get-debloated-pkgs
chmod +x ./quick-sharun ./get-debloated-pkgs

mkdir -p AppDir/bin release

curl -fsSL "$CE_URL" -o /tmp/ce.zip
unzip -oq /tmp/ce.zip -d release
rm /tmp/ce.zip

./get-debloated-pkgs --add-mesa --add-vulkan

# Copy the rest of the files.
# Has to be done like this in order for some features to work
# in the appimage (e.g. mono features and seemingly the controller mode thing)
echo "Copying other folders"
cp -r release/{lua,languages,include,Extensions,badassets,autorun} ./AppDir/bin/
cp release/{main.lua,defines.lua,celua.txt} ./AppDir/bin/

# Do relative symlinks because quick-sharun relocates every shared library passed into it
# and these have to be symlinked because CE expects them relatively like that
cp ./release/*.so* ./AppDir/bin/

# Point to binary (Make bundled libraries discoverable by ldd with the env var)
LD_LIBRARY_PATH="$PWD/release${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ./quick-sharun \
    ./AppDir/bin/*.so* \
    ./release/cheatengine-x86_64 \
    ./release/gtutorial-x86_64 \
    ./release/tutorial-x86_64

# CE uses cwd a lot (e.g. libceapi.so) , set it to the right dir SHARUN_WORKING_DIR).
echo 'SHARUN_WORKING_DIR=${APPDIR}/bin' >> ./AppDir/.env

# Make AppImage
./quick-sharun --make-appimage

echo "All Done!"
