#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2317

set -euo pipefail

# shellcheck source=lib.bash
source "$(dirname -- "${BASH_SOURCE[0]}")/lib.bash"
integration.require runner os=darwin sudo command=lipo
integration.load-library

# @description Verify that an installed application has an Apple silicon executable.
# @arg $1 string Path to the installed application.
check-arm64-app() {
  local bundle="$1" executable='' architectures='' version=''
  executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "${bundle}/Contents/Info.plist")"
  version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${bundle}/Contents/Info.plist")"
  architectures="$(lipo -archs "${bundle}/Contents/MacOS/${executable}")"
  printf '%s %s (%s)\n' "${bundle##*/}" "${version}" "${architectures}"
  [[ " ${architectures} " == *' arm64 '* ]]
}

microsoft-office.install
for app in 'Microsoft Word' 'Microsoft Excel' 'Microsoft PowerPoint' \
  'Microsoft Outlook' 'Microsoft OneNote' 'Microsoft Teams'; do
  check-arm64-app "/Applications/${app}.app"
done
check-arm64-app '/Library/Application Support/Microsoft/MAU2.0/Microsoft AutoUpdate.app'

microsoft-office.install word
check-arm64-app '/Applications/Microsoft Word.app'
