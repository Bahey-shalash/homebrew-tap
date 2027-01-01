#!/bin/sh
# Writes Casks/openconnection.rb next to this script from the zip release.py made.
#   ./make-cask.sh /path/to/OpenConnection-<version>-<build>.zip
# The zip must be the one uploaded to the GitHub release v<version>: the cask pins its checksum.
set -eu
[ $# -eq 1 ] && [ -f "$1" ] || { echo "usage: $0 OpenConnection-<version>-<build>.zip" >&2; exit 64; }
name=$(basename "$1" .zip)
version=$(printf '%s\n' "$name" | sed -n 's/^OpenConnection-\([0-9][0-9.]*\)-\([0-9][0-9]*\)$/\1/p')
build=$(printf '%s\n' "$name" | sed -n 's/^OpenConnection-\([0-9][0-9.]*\)-\([0-9][0-9]*\)$/\2/p')
[ -n "$version" ] && [ -n "$build" ] || { echo "Unexpected file name: $name" >&2; exit 65; }
sha256=$(shasum -a 256 "$1" | cut -d' ' -f1)
dir=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$dir/Casks"
{
  printf 'cask "openconnection" do\n'
  printf '  version "%s,%s"\n' "$version" "$build"
  printf '  sha256 "%s"\n' "$sha256"
  cat <<'CASK'

  url "https://github.com/Bahey-shalash/OpenConnection/releases/download/v#{version.csv.first}/OpenConnection-#{version.csv.first}-#{version.csv.second}.zip"
  name "OpenConnection"
  desc "Firewall that shows and controls what your apps connect to"
  homepage "https://github.com/Bahey-shalash/OpenConnection"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "OpenConnection.app"
  binary "#{appdir}/OpenConnection.app/Contents/Helpers/openconnection"

  # Only OpenConnection itself can remove its network filter (macOS lets no one else), and Homebrew runs this
  # stanza on upgrades too. So it removes nothing: it lets an upgrade pass and refuses an uninstall while the
  # filter or the background service is still there. The command is read from brew's own process.
  # It is an early script, so that a refused uninstall does not even close the app.
  uninstall early_script: {
              executable: "/bin/sh",
              args:       ["-c", <<~'SH'],
                case "$(/bin/ps -ww -o command= -p "$PPID")" in
                  *"/brew.rb upgrade"* | *"/brew.rb reinstall"* | *"/brew.rb install"*) exit 0 ;;
                esac
                extensions=$(/usr/bin/systemextensionsctl list 2>&1) || extensions=unknown
                if [ "$extensions" != unknown ] &&
                   ! printf '%s\n' "$extensions" |
                     /usr/bin/grep -Eq 'local\.openconnection\.(filter|endpointsecurity) .*\[activated' &&
                   ! /bin/launchctl print system/local.openconnection.policy >/dev/null 2>&1; then
                  exit 0
                fi
                echo "OpenConnection's network filter or background service is still installed, so nothing was removed." >&2
                echo "Open OpenConnection, choose 'Uninstall OpenConnection…', allow what macOS asks, then run this again." >&2
                exit 1
              SH
            },
            quit:         "local.openconnection.app"

  zap script: {
        executable: "/bin/sh",
        args:       ["-c", <<~'SH'],
          for service in local.openconnection.daemon.configuration local.openconnection.daemon.traffic-generation \
                         local.openconnection.filter.dns-saved-settings; do
            /usr/bin/security delete-generic-password -s "$service" /Library/Keychains/System.keychain >/dev/null 2>&1
          done
          exit 0
        SH
        sudo:       true,
      },
      delete: "/Library/Application Support/OpenConnection",
      trash:  [
        "~/Library/Application Support/OpenConnection",
        "~/Library/Caches/local.openconnection.app",
        "~/Library/HTTPStorages/local.openconnection.app",
        "~/Library/Preferences/local.openconnection.app.plist",
        "~/Library/Saved Application State/local.openconnection.app.savedState",
      ]

  caveats <<~EOS
    OpenConnection needs macOS 15.4 or later.
    Open it once and allow its network filter when macOS asks.

    To remove it, first choose "Uninstall OpenConnection…" in the app, then run:
      brew uninstall --cask openconnection
  EOS
end
CASK
} > "$dir/Casks/openconnection.rb"
echo "$dir/Casks/openconnection.rb"
