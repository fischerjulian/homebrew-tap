# Homebrew Formula for Tempodon (v0.2.0)
# Published via scripts/release/publish-homebrew.sh (github)
class Tempodon < Formula
  desc "Pure-Rust spatio-temporal, time-series, and streaming DBMS (PGWire + Flight SQL)"
  homepage "https://tempodon.io"
  version "0.2.0"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/fischerjulian/homebrew-tap/releases/download/v0.2.0/tempodon-v#{version}-aarch64-apple-darwin.tar.gz"
      sha256 "af82c6774b82ac1c3501d4f18d8ade683f2dfc75b7d4441f7098c9103301f207"
    end
    on_intel do
      url "https://github.com/fischerjulian/homebrew-tap/releases/download/v0.2.0/tempodon-v#{version}-x86_64-apple-darwin.tar.gz"
      sha256 "7df5b3134cc6608429932550dc2b9692773966fc911d74ab1ee2179d80eb5ff4"
    end
  end

  bottle do
    root_url "https://github.com/fischerjulian/homebrew-tap/releases/download/v0.2.0"
    sha256 cellar: :any_skip_relocation, arm64_sonoma: "4e6fb7989b7c6a221139aac258faa40c2b06e5de60f4bfddd38e3e04edf3d425"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "4e6fb7989b7c6a221139aac258faa40c2b06e5de60f4bfddd38e3e04edf3d425"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "4e6fb7989b7c6a221139aac258faa40c2b06e5de60f4bfddd38e3e04edf3d425"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "4e6fb7989b7c6a221139aac258faa40c2b06e5de60f4bfddd38e3e04edf3d425"
    sha256 cellar: :any_skip_relocation, sonoma: "0b07465fcb2690bdfb8703e37f872181ccd3eb600b39010309b6ba450250774d"
    sha256 cellar: :any_skip_relocation, sequoia: "0b07465fcb2690bdfb8703e37f872181ccd3eb600b39010309b6ba450250774d"
    sha256 cellar: :any_skip_relocation, tahoe: "0b07465fcb2690bdfb8703e37f872181ccd3eb600b39010309b6ba450250774d"
    sha256 cellar: :any_skip_relocation, golden_gate: "0b07465fcb2690bdfb8703e37f872181ccd3eb600b39010309b6ba450250774d"

  end

  def install
    bin.install "bin/tempodon"
    bin.install "bin/tempodon-studio"
    bin.install "bin/tempodon-mcp"
    bin.install "bin/tempodon-ingest-adsb" if File.exist?("bin/tempodon-ingest-adsb")
    bin.install "bin/tempodon-ingest-broker" if File.exist?("bin/tempodon-ingest-broker")
    libexec.install "libexec/tempodon-service"
    pkgetc.install "etc/tempodon.env"
    pkgshare.install "examples"
    bash_completion.install "completions/tempodon.bash" => "tempodon"
    zsh_completion.install "completions/_tempodon"
    fish_completion.install "completions/tempodon.fish"
    man1.install "man/tempodon.1", "man/tempodon-studio.1", "man/tempodon-mcp.1"
    doc.install "THIRD_PARTY_NOTICES.md" if File.exist?("THIRD_PARTY_NOTICES.md")
    doc.install "README.md" if File.exist?("README.md")
  end

  post_install_steps do
    mkdir_p "tempodon", base: :var
    mkdir_p "log/tempodon", base: :var
  end

  service do
    run [
      opt_libexec/"tempodon-service",
      opt_bin/"tempodon",
      etc/"tempodon/tempodon.env",
      var/"tempodon",
    ]
    keep_alive true
    throttle_interval 10
    stop_timeout 30
    working_dir var/"tempodon"
    log_path var/"log/tempodon/tempodon.log"
    error_log_path var/"log/tempodon/tempodon.err.log"
  end

  def caveats
    <<~EOS
      Configuration (preserved across `brew upgrade`):
        #{pkgetc}/tempodon.env
      Database directory & logs:
        #{var}/tempodon
        #{var}/log/tempodon/tempodon.err.log

      Start the background server (Arrow Flight SQL :50051 + PostgreSQL Wire :5432):
        brew services start tempodon
      Note: If PostgreSQL already uses port 5432 on this Mac, edit #{pkgetc}/tempodon.env
      to set TEMPODON_PGWIRE_ADDR="127.0.0.1:5433" (or "none") and restart the service.

      Connect to the running server via psql, QGIS, Grafana, or Python:
        psql "postgresql://127.0.0.1:5432"

      Run the bundled 10-second moving-objects & streaming tour (isolated temp dir):
        tempodon --db-dir /tmp/tempodon-demo -f #{opt_pkgshare}/examples/moving_objects.sql

      Launch Tempodon Studio (2D/3D WebGL workbench on http://127.0.0.1:8432):
        tempodon-studio --open

      AI Agents / MCP Server (Claude Desktop, Cursor, VS Code — read-only by default):
        Command: #{opt_bin}/tempodon-mcp
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tempodon --version")
    assert_match version.to_s, shell_output("#{bin}/tempodon-studio --version")
    assert_match version.to_s, shell_output("#{bin}/tempodon-mcp --version")

    out = shell_output("#{bin}/tempodon --db-dir #{testpath}/db -q -c 'SELECT 1 + 1'")
    assert_match "2", out

    tour = shell_output("#{bin}/tempodon --db-dir #{testpath}/tour -q -f #{pkgshare}/examples/moving_objects.sql")
    assert_match "Airport Gate", tour

    dry = shell_output("#{libexec}/tempodon-service #{bin}/tempodon #{pkgetc}/tempodon.env #{testpath}/svc --dry-run")
    assert_match "--flight 127.0.0.1:50051", dry
    assert_match "--pgwire 127.0.0.1:5432", dry

    assert_predicate man1/"tempodon.1", :exist?
  end
end
