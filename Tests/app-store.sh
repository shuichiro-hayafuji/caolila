#!/bin/bash
# Exercise the release tool with a synthetic archive and no account or network access.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$root/.sim-check"
fixture=$(mktemp -d "$root/.sim-check/app-store-test.XXXXXX")
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/Scripts" "$fixture/bin"
cp "$root/Scripts/app-store" "$fixture/Scripts/"
cd "$fixture"
export PATH="$fixture/bin:$PATH"
cat > bin/xcrun <<'SH'
#!/bin/bash
[[ "$*" == "--sdk iphoneos --show-sdk-version" ]] || exit 2
echo "${TEST_SDK:-27.0}"
SH
cat > bin/xcodebuild <<'SH'
#!/bin/bash
set -eu
if [[ $1 == -version ]]; then echo "Xcode (test)"; exit 0; fi
echo "$*" >> calls
while [[ $# -gt 0 ]]; do
    case $1 in
        -archivePath) archive=$2; shift ;;
        -exportOptionsPlist) options=$2; shift ;;
        CURRENT_PROJECT_VERSION=*) build=${1#*=} ;;
    esac
    shift
done
if [[ ${FAIL_ARCHIVE:-0} == 1 ]]; then exit 65; fi
if [[ -n ${options:-} ]]; then
    cp "$options" last-options.plist
    exit 0
fi
app="$archive/Products/Applications/PhotoWalkChoice.app"
mkdir -p "$app"
plutil -create xml1 "$app/Info.plist"
plutil -insert CFBundleIdentifier -string com.shuichirohayafuji.PhotoWalkChoice "$app/Info.plist"
plutil -insert CFBundleVersion -string "$build" "$app/Info.plist"
plutil -insert DTPlatformName -string iphoneos "$app/Info.plist"
SH
chmod +x bin/*
expect_failure() {
    if "$@"; then echo "Unexpected success: $*" >&2; exit 1; fi
}

TEST_SDK=26.5 expect_failure Scripts/app-store check
expect_failure Scripts/app-store archive ../2
expect_failure Scripts/app-store upload 2
TEAM_ID=EXAMPLETEAM Scripts/app-store archive 2
grep -F -- '-scheme PhotoWalkChoice -configuration Release -destination generic/platform=iOS' calls >/dev/null
grep -F 'DEVELOPMENT_TEAM=EXAMPLETEAM' calls >/dev/null
expect_failure Scripts/app-store archive 2
Scripts/app-store validate 2
[[ $(plutil -extract method raw last-options.plist) == validation ]]
expect_failure plutil -extract destination raw last-options.plist
Scripts/app-store upload 2
[[ $(plutil -extract method raw last-options.plist) == app-store-connect ]]
[[ $(plutil -extract destination raw last-options.plist) == upload ]]
[[ $(plutil -extract manageAppVersionAndBuildNumber raw last-options.plist) == false ]]
info=.release/2/PhotoWalkChoice.xcarchive/Products/Applications/PhotoWalkChoice.app/Info.plist
plutil -replace CFBundleIdentifier -string com.example.wrong "$info"
expect_failure Scripts/app-store upload 2
[[ $(wc -l < calls) -eq 3 ]]
# With no override, Xcode should use the team configured in the production target.
unset TEAM_ID
FAIL_ARCHIVE=1 expect_failure Scripts/app-store archive 3
[[ ! -e .release/3/archiving && ! -e .release/3/PhotoWalkChoice.xcarchive ]]
Scripts/app-store archive 3
if tail -1 calls | grep -q DEVELOPMENT_TEAM; then exit 1; fi
echo "App Store CLI checks passed"
