class Arcadedb < Formula
  desc "Multi-Model DBMS: Graph, Document, Key/Value, Search, Time Series, Vector"
  homepage "https://arcadedb.com"
  url "https://github.com/ArcadeData/arcadedb/releases/download/26.10.2/arcadedb-26.10.2.tar.gz"
  sha256 "55620c3c17b44e4943edb8e96f2356a339b7c6a2bd63197d260aa0418b60f3b0"
  license "Apache-2.0"
  revision 1

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "549f39ab3bc13f8e9d503dcb602dd34b32cdc5f45b7aa798ab348bbb27d1a44e"
  end

  depends_on "openjdk"

  def install
    rm Dir["bin/*.bat"]
    libexec.install Dir["*"]

    if OS.ohos?
      # OpenHarmony: jline's terminal detection fails for non-TTY stdin,
      # silently dropping piped input. Convert piped stdin to command-line
      # args so the console processes them without jline interaction.
      inreplace libexec/"bin/console.sh",
        "if [ $# -gt 0 ] ; then",
        "if [ ! -t 0 ] && [ $# -eq 0 ]; then\n  while IFS= read -r line || [ -n \"$line\" ]; do\n    set -- \"$@\" \"$line\"\n  done\nfi\n\nif [ $# -gt 0 ] ; then"
    end

    env = {
      JAVA_HOME:                 formula_opt_prefix("openjdk"),
      ARCADEDB_HOME:             libexec,
      ARCADEDB_SERVER_ROOT_PATH: var/"arcadedb",
    }

    (bin/"arcadedb-server").write_env_script libexec/"bin/server.sh", env
    (bin/"arcadedb-console").write_env_script libexec/"bin/console.sh", env
    (var/"arcadedb/databases").mkpath
    (var/"arcadedb/backups").mkpath
    (var/"arcadedb/config").mkpath
  end

  post_install_steps do
    unless_path_exists "arcadedb/config/arcadedb-log.properties", base: :var do
      copy "config/arcadedb-log.properties", "arcadedb/config/arcadedb-log.properties",
           source_base: :libexec, target_base: :var
    end
    unless_path_exists "arcadedb/config/server-groups.json", base: :var do
      copy "config/server-groups.json", "arcadedb/config/server-groups.json",
           source_base: :libexec, target_base: :var
    end
    unless_path_exists "arcadedb/config/gremlin-server.yaml", base: :var do
      copy "config/gremlin-server.yaml", "arcadedb/config/gremlin-server.yaml",
           source_base: :libexec, target_base: :var
    end
    unless_path_exists "arcadedb/config/gremlin-server.groovy", base: :var do
      copy "config/gremlin-server.groovy", "arcadedb/config/gremlin-server.groovy",
           source_base: :libexec, target_base: :var
    end
  end

  service do
    run opt_bin/"arcadedb-server"
    working_dir var/"arcadedb"
    log_path var/"log/arcadedb/server.log"
    error_log_path var/"log/arcadedb/server-error.log"
    keep_alive true
  end

  def caveats
    <<~EOS
      To set the root password on first run:
        arcadedb-server -Darcadedb.server.rootPassword=yourpassword

      Data:    #{var}/arcadedb/databases
      Config:  #{var}/arcadedb/config
    EOS
  end

  test do
    port = free_port
    pid = fork do
      ENV["ARCADEDB_JMX"] = " "
      exec bin/"arcadedb-server",
           "-Darcadedb.server.httpIncomingHost=127.0.0.1",
           "-Darcadedb.server.httpIncomingPort=#{port}",
           "-Darcadedb.server.databaseDirectory=#{testpath}/databases",
           "-Darcadedb.server.rootPassword=playwithdata"
    end
    sleep 15
    begin
      system "curl", "-sf", "http://127.0.0.1:#{port}/api/v1/ready"
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
