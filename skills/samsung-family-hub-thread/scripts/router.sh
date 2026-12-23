#!/usr/bin/env bash
# Temporary Thread border router with a simulated radio, used only to hand the
# credentials of an existing Thread network to a Samsung Family Hub (ePSKc).
# Runs on Ubuntu: native, in a Lima VM (macOS) or in WSL2 (Windows).
set -euo pipefail

DIR="${FAMILYHUB_DIR:-$HOME/familyhub}"
# Commit this was tested with. Override with OTBR_COMMIT=<sha>.
OTBR_COMMIT="${OTBR_COMMIT:-9e1af51c44fe69c9bb25e6d3438b199128b38fff}"
WPAN=wpan9
PORT=49200
INFO=/tmp/familyhub-info.json
AGENT="$DIR/ot-br-posix/build/src/agent/otbr-agent"
CTL="$DIR/ot-br-posix/build/src/agent/ot-ctl"
RCP="$DIR/rcp/examples/apps/ncp/ot-rcp"
LOG="$DIR/otbr.log"

die() { echo "Error: $*" >&2; exit 1; }
ot() { sudo "$CTL" -I "$WPAN" "$@" | tr -d '\r' | sed '/^Done$/d'; }
running() { pgrep -f "otbr-agent.*$WPAN" >/dev/null; }
need_running() { running || die "router is not running, run: $0 start"; }

install() {
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential cmake ninja-build pkg-config git ca-certificates iproute2 procps \
    libjsoncpp-dev libmnl-dev libnftnl-dev iptables ipset \
    python3 python3-jsonschema python3-jinja2
  mkdir -p "$DIR/ot-br-posix" "$DIR/rcp"
  cd "$DIR/ot-br-posix"
  [ -d .git ] || git init -q
  git fetch -q --depth 1 https://github.com/openthread/ot-br-posix.git "$OTBR_COMMIT"
  git checkout -q --force FETCH_HEAD
  git submodule update -q --init --recursive --depth 1
  cmake -S . -B build -GNinja -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Release \
    -DOTBR_DBUS=OFF -DOTBR_MDNS=openthread -DOTBR_REST=OFF -DOTBR_WEB=OFF -DOT_FIREWALL=OFF
  ninja -C build otbr-agent ot-ctl
  cmake -S third_party/openthread/repo -B "$DIR/rcp" -GNinja -DBUILD_TESTING=OFF \
    -DCMAKE_BUILD_TYPE=Release -DOT_PLATFORM=simulation -DOT_RCP=ON -DOT_APP_CLI=OFF \
    -DOT_APP_NCP=OFF -DOT_FTD=OFF -DOT_MTD=OFF -DOT_THREAD_VERSION=1.4
  ninja -C "$DIR/rcp" ot-rcp
  echo "Build finished."
}

start() {
  [ -x "$AGENT" ] && [ -x "$RCP" ] || die "not built yet, run: $0 install"
  running && die "already running, run: $0 stop"
  local ifc="${1:-$(ip route show default | awk '{print $5; exit}')}"
  [ -n "$ifc" ] || die "no network interface found, run: $0 start <interface>"
  sudo modprobe tun 2>/dev/null || true
  [ -c /dev/net/tun ] || die "/dev/net/tun is missing"
  mkdir -p "$DIR/data"
  # No trel:// radio on purpose: the router must not reach the real mesh.
  sudo sh -c "nohup '$AGENT' -v -d 6 -I $WPAN -B '$ifc' --data-path '$DIR/data' \
    --vendor-name OpenThread --model-name BorderRouter \
    'spinel+hdlc+forkpty://$RCP?forkpty-arg=9' >'$LOG' 2>&1 &"
  sleep 4
  running || { tail -5 "$LOG"; die "router did not start"; }
  ot br disable; ot trel disable
  echo "$ifc" > "$DIR/interface"
  echo "Router is running on $ifc."
}

join() { # reads one dataset TLV line from stdin, never puts it on a command line
  local tlv; IFS= read -rs tlv; echo
  tlv="$(printf %s "$tlv" | tr -d '[:space:]')"
  [[ "$tlv" =~ ^[0-9a-fA-F]{40,508}$ ]] || die "that is not a dataset TLV (hex digits only)"
  printf 'dataset set active %s\n' "$tlv" | sudo "$CTL" -I "$WPAN" >/dev/null
  ot ifconfig up; ot thread start
  local state=""
  for _ in $(seq 40); do state="$(ot state)"; [ "$state" = leader ] && break; sleep 1; done
  [ "$state" = leader ] || die "router state is '$state', expected 'leader'"
  write_info
  echo "Credentials loaded for network: $(ot networkname)"
}

load() {
  need_running
  [ -t 0 ] && echo "Paste the 'Active dataset TLVs' value and press Enter (input stays hidden):"
  join
}

demo() { # throwaway network for testing the setup without real credentials
  need_running
  ot dataset init new; ot dataset networkname FamilyHubDemo
  ot dataset tlvs | head -1 | join
}

write_info() { # public values only, no key
  local ip; ip="$(ip -4 -o addr show "$(cat "$DIR/interface")" | awk '{print $4; exit}' | cut -d/ -f1)"
  python3 - "$(ot ba id)" "$(ot extaddr)" "$(ot ba port)" "$(ot extpanid)" "$(ot networkname)" "$ip" "$PORT" > "$INFO" <<'P'
import json, sys
k = ["id", "xa", "port", "xp", "nn", "ip", "eport"]
print(json.dumps(dict(zip(k, sys.argv[1:]))))
P
}

code() {
  need_running
  [ "$(ot state)" = leader ] || die "no credentials loaded, run: $0 load"
  ot ba ephemeralkey enable
  ot ba ephemeralkey stop >/dev/null
  local tap; tap="$(ot ba ephemeralkey generate-tap | head -1)"
  ot ba ephemeralkey start "$tap" 600000 "$PORT"
  [ "$(ot ba ephemeralkey | head -1)" = Started ] || die "passcode was not activated"
  echo "Passcode: $tap   (valid for 10 minutes, one connection)"
}

watch() {
  echo "Waiting for the fridge (Ctrl+C stops only this view)"
  tail -n +1 -f "$LOG" | grep --line-buffered -E 'BorderAgent.*(Session [0-9]+ |Receive |Ephemeral key - state)'
}

status() {
  running && echo "router: running" || { echo "router: stopped"; return; }
  echo "state: $(ot state)"; echo "network: $(ot networkname)"
  echo "passcode: $(ot ba ephemeralkey | head -1)"
}

stop() {
  sudo pkill -f "otbr-agent.*$WPAN" || true
  for _ in 1 2 3 4 5; do running || break; sleep 1; done
  running && die "router is still running"
  rm -f "$INFO"; echo "Router stopped."
}

clean() {
  stop
  [ -d "$DIR/ot-br-posix" ] || die "$DIR does not look like this tool's folder, not deleting it"
  sudo rm -rf "$DIR/ot-br-posix" "$DIR/rcp" "$DIR/data" "$LOG" "$DIR/interface"
  rmdir "$DIR" 2>/dev/null || true
  echo "Router, build files and stored credentials deleted."
}

case "${1:-}" in
  install|start|load|demo|code|watch|status|stop|clean) "$@" ;;
  *) echo "Usage: $0 install | start [interface] | load | demo | code | watch | status | stop | clean"; exit 1 ;;
esac
