{ pkgs, ... }:

# Shows the bar briefly, then restores the saved auto-hide setting; a tap while it is shown restores it at once.
pkgs.writeShellScriptBin "cmd-peek-bar" ''
  pidfile="''${XDG_RUNTIME_DIR:-/tmp}/noctalia-peek-bar.pid"
  restore() {
    case "$(noctalia msg config-get bar.default.auto_hide)" in
      true | on) state=on ;;
      smart) state=smart ;;
      *) state=off ;;
    esac
    noctalia msg bar-auto-hide-set "$state"
  }
  if [ -f "$pidfile" ] && kill "$(cat "$pidfile")" 2>/dev/null; then
    rm -f "$pidfile"
    restore
    exit
  fi
  echo $$ > "$pidfile"
  noctalia msg bar-show
  sleep 3
  rm -f "$pidfile"
  restore
''
