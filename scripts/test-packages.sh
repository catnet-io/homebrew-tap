#!/usr/bin/env bash
# Installs, runs, and removes every package in this tap with Homebrew.
# Usage: ./scripts/test-packages.sh   (this replaces any catnet-io/tap you have)
set -euo pipefail

cd "$(dirname "$0")/.."
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1

fail() {
  echo "ERROR: $1" >&2
  exit 1
}

TAP="$(brew --repository)/Library/Taps/catnet-io/homebrew-tap"
rm -rf "$TAP"
mkdir -p "$(dirname "$TAP")"
cp -R . "$TAP"
brew trust catnet-io/tap

for file in Casks/*.rb Formula/*.rb; do
  package="$(basename "$file" .rb)"
  version="$(sed -n 's/^ *version "\(.*\)"$/\1/p' "$file")"
  command="${package%-beta}"
  echo "== $package $version"
  brew install "catnet-io/tap/$package"
  # The terminal UI has no command that prints its version.
  if [ "$command" = catnet ]; then
    # The programs are not signed yet, so macOS blocks a cask until this is removed.
    [ "$(uname -s)" = Linux ] || xattr -dr com.apple.quarantine "$(brew --prefix)/Caskroom/$package"
    output="$(catnet version)"
    echo "$output"
    [[ "$output" == "catnet/$version "* ]] || fail "$package does not report version $version"
  else
    [ -x "$(command -v "$command")" ] || fail "$package did not install $command"
  fi
  brew uninstall "$package"
done

echo "== The two channels do not mix"
brew install catnet-io/tap/catnet
if brew install catnet-io/tap/catnet-beta; then fail "catnet-beta was installed over catnet"; fi
[[ "$(brew list --cask)" != *catnet-beta* ]] || fail "catnet-beta was left installed"
brew uninstall catnet
echo "✓ All packages work"
