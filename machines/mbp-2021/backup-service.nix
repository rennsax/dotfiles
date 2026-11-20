{
  pkgs,
  config,
  lib,
  ...
}:
let
  zshHistoryFile = config.programs.zsh.history.path;
  zshHistoryBackupDir = "${config.xdg.stateHome}/zsh/history-backups";
  launchdStateDir = "${config.xdg.stateHome}/launchd";

  zshHistoryBackupProgram = pkgs.writeTextFile {
    name = "backup-zsh-history";
    executable = true;

    text = ''
      #!${pkgs.python3}/bin/python3

      import fcntl
      import os
      import shutil
      import tempfile
      from datetime import datetime
      from pathlib import Path

      source = Path(${builtins.toJSON zshHistoryFile})
      backup_dir = Path(${builtins.toJSON zshHistoryBackupDir})
      retention = 53

      backup_dir.mkdir(parents=True, exist_ok=True)
      backup_dir.chmod(0o700)

      timestamp = datetime.now().astimezone().strftime(
          "%Y-%m-%dT%H-%M-%S%z"
      )
      destination = backup_dir / f"zsh_history-{timestamp}"
      temporary = None

      try:
          # zsh 的 HIST_FCNTL_LOCK 使用整文件排他锁。
          with source.open("rb+") as src:
              fcntl.lockf(src.fileno(), fcntl.LOCK_EX)
              src.seek(0)

              with tempfile.NamedTemporaryFile(
                  mode="wb",
                  dir=backup_dir,
                  prefix=".zsh_history.",
                  suffix=".tmp",
                  delete=False,
              ) as dst:
                  temporary = Path(dst.name)
                  os.fchmod(dst.fileno(), 0o400)
                  shutil.copyfileobj(src, dst)
                  dst.flush()
                  os.fsync(dst.fileno())

              os.replace(temporary, destination)
              temporary = None
      finally:
          if temporary is not None:
              temporary.unlink(missing_ok=True)

      backups = sorted(
          backup_dir.glob("zsh_history-[0-9]*"),
          reverse=True,
      )
      for obsolete in backups[retention:]:
          obsolete.unlink()

      print(destination)
    '';
  };
in
lib.mkIf config.programs.zsh.enable {
  home.activation.createZshHistoryBackupDirectories = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p ${lib.escapeShellArg zshHistoryBackupDir}
    run chmod 700 ${lib.escapeShellArg zshHistoryBackupDir}
  '';

  launchd.agents."zsh-history-backup" = {
    enable = true;

    domain = "user";
    config = {
      Program = "${zshHistoryBackupProgram}";

      StartCalendarInterval = [
        {
          Weekday = 0; # Sunday
          Hour = 4;
          Minute = 0;
        }
      ];

      ProcessType = "Background";
      LowPriorityIO = true;

      StandardOutPath = "${launchdStateDir}/zsh-history-backup-stdout.txt";
      StandardErrorPath = "${launchdStateDir}/zsh-history-backup-stderr.txt";
    };
  };
}
