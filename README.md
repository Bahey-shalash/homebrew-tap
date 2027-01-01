# Homebrew tap for OpenConnection

[OpenConnection](https://github.com/Bahey-shalash/OpenConnection) is a firewall for macOS.
It needs macOS 15.4 or later on a Mac with Apple silicon.

## Install

```bash
brew install --cask bahey-shalash/tap/openconnection
```

Open OpenConnection once and allow its network filter when macOS asks.

## Update

```bash
brew upgrade --cask openconnection
```

An update keeps your rules, the filter and what you allowed in macOS.

## Remove

1. In OpenConnection, choose **Uninstall OpenConnection…** and allow what macOS asks.
2. Then:

```bash
brew uninstall --cask openconnection
```

The first step cannot be left to Homebrew: macOS only lets an app remove its own network filter.
`brew uninstall` stops with a message while the filter or the background service is still installed.
If you then decide to keep the app, run `brew trust --cask bahey-shalash/tap/openconnection`: after a stopped uninstall Homebrew
no longer trusts the cask and would leave it out of updates.
Add `--zap` to delete your rules, history and settings too.

Do not use `--force` to get past that message: it deletes the app and can leave the filter running.
