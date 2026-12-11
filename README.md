# Homebrew Tap for Tempodon

Official macOS Homebrew Tap for **Tempodon** — pure-Rust spatio-temporal, moving-objects (2D/3D+t), time-series, and unified real-time streaming DBMS with PostgreSQL v3.0 Wire Protocol (`--pgwire`), Apache Arrow Flight SQL, Tempodon Studio (2D/3D WebGL workbench), and MCP server.

All release binaries are signed with an Apple Developer ID Application certificate (Hardened Runtime) and notarized by Apple.

## Install (Apple Silicon, macOS 14+)

```sh
brew install fischerjulian/tap/tempodon
```

## Quick Start

```sh
# Optional: customize ports or memory limits (preserved across upgrades)
$EDITOR "$(brew --prefix)/etc/tempodon/tempodon.env"

# Start background server (Arrow Flight SQL :50051 + PostgreSQL Wire :5432)
brew services start tempodon

# Connect via psql, QGIS, Grafana, or Python
psql "postgresql://127.0.0.1:5432"

# Launch Tempodon Studio (http://127.0.0.1:8432) in your browser
tempodon-studio --open

# Run the bundled 10-second moving-objects & streaming tour
tempodon --db-dir /tmp/tempodon-demo -f "$(brew --prefix)/share/tempodon/examples/moving_objects.sql"
```

## Upgrade

```sh
brew update && brew upgrade tempodon
```
