# Homebrew Formula for Tempodon (v0.3.0)
# Published via scripts/release/publish-homebrew.sh (github)
class Tempodon < Formula
  desc "Pure-Rust spatio-temporal, time-series, and streaming DBMS (PGWire + Flight SQL)"
  homepage "https://tempodon.io"
  version "0.3.0"
  license :cannot_represent

  on_macos do
    on_arm do
      url "https://github.com/fischerjulian/homebrew-tap/releases/download/v0.3.0/tempodon-v#{version}-aarch64-apple-darwin.tar.gz"
      sha256 "72d2cb89f0726e238165d563e8f83a5f5745edefdeb5db1f99cee1fe85881f75"
    end
    on_intel do
      url "https://github.com/fischerjulian/homebrew-tap/releases/download/v0.3.0/tempodon-v#{version}-x86_64-apple-darwin.tar.gz"
      sha256 "239e3103dcf0720a2f6fcf1616b24061190769d1892ae3103d8ba4ec05fd03f0"
    end
  end

  bottle do
    root_url "https://github.com/fischerjulian/homebrew-tap/releases/download/v0.3.0"
    sha256 cellar: :any_skip_relocation, arm64_sonoma: "02794e8e4e2d81109b05c48edb8490aa5971edeeec472eed52ebfdccedf9a4f5"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "02794e8e4e2d81109b05c48edb8490aa5971edeeec472eed52ebfdccedf9a4f5"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "02794e8e4e2d81109b05c48edb8490aa5971edeeec472eed52ebfdccedf9a4f5"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "02794e8e4e2d81109b05c48edb8490aa5971edeeec472eed52ebfdccedf9a4f5"
    sha256 cellar: :any_skip_relocation, sonoma: "72e7d331da20d64af334449643fe1af54be7a91a6e40ab3461a80684545cfaf1"
    sha256 cellar: :any_skip_relocation, sequoia: "72e7d331da20d64af334449643fe1af54be7a91a6e40ab3461a80684545cfaf1"
    sha256 cellar: :any_skip_relocation, tahoe: "72e7d331da20d64af334449643fe1af54be7a91a6e40ab3461a80684545cfaf1"
    sha256 cellar: :any_skip_relocation, golden_gate: "72e7d331da20d64af334449643fe1af54be7a91a6e40ab3461a80684545cfaf1"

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
