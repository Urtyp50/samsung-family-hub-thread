#!/usr/bin/env python3
"""Make the router inside a VM (Lima on macOS, WSL2 on Windows) visible on the LAN.

Announces the router over mDNS with this computer's LAN address and relays its
UDP ports. Needs: pip install zeroconf. Not needed on native Linux.
"""
import argparse, json, select, signal, socket, subprocess, sys, time

try:
    from zeroconf import ServiceInfo, Zeroconf
except ImportError:
    sys.exit("Missing package. Run: python -m pip install zeroconf")

INFO = "/tmp/familyhub-info.json"


def lan_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.connect(("192.0.2.1", 9))  # sends nothing, only selects the route
    return s.getsockname()[0]


def main():
    p = argparse.ArgumentParser(description=__doc__)
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument("--lima", metavar="VM", help="name of the Lima VM (macOS)")
    g.add_argument("--wsl", metavar="DISTRO", help="name of the WSL distribution (Windows)")
    p.add_argument("--ip", help="LAN address of this computer, if the detected one is wrong")
    a = p.parse_args()
    cmd = (["limactl", "shell", "--workdir", "/", a.lima, "--", "cat", INFO] if a.lima
           else ["wsl.exe", "-d", a.wsl, "--", "cat", INFO])
    r = subprocess.run(cmd, capture_output=True)
    if r.returncode:
        sys.exit("Could not read the router info. Run 'router.sh load' in the VM first.\n"
                 + r.stderr.decode("utf-8", "replace"))
    i = json.loads(r.stdout)
    ip, port, eport = a.ip or lan_ip(), int(i["port"]), int(i["eport"])

    listeners, up, back = {}, {}, {}
    for n in (eport, port):
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.bind((ip, n))
        listeners[s] = n

    name = "OpenThread BorderRouter #" + i["xa"][-4:].upper()
    host, addr = "familyhub-bridge.local.", [socket.inet_aton(ip)]
    txt = {"rv": "1", "id": bytes.fromhex(i["id"]), "vn": "OpenThread", "mn": "BorderRouter",
           "nn": i["nn"], "xp": bytes.fromhex(i["xp"]), "tv": "1.4.0",
           "xa": bytes.fromhex(i["xa"]), "sb": b"\x00\x00\x08\x31", "dn": "DefaultDomain"}
    services = [
        ServiceInfo("_meshcop-e._udp.local.", name + "._meshcop-e._udp.local.",
                    port=eport, addresses=addr, server=host),
        ServiceInfo("_meshcop._udp.local.", name + "._meshcop._udp.local.",
                    port=port, addresses=addr, server=host, properties=txt)]
    signal.signal(signal.SIGTERM, signal.default_int_handler)
    zc = Zeroconf(interfaces=[ip])
    try:
        for s in services:
            zc.register_service(s)
        print(f"Network '{i['nn']}' is announced at {ip}. Leave this window open, Ctrl+C stops.",
              flush=True)
        while True:
            for s in select.select(list(listeners) + list(back), [], [], 1)[0]:
                try:
                    data, peer = s.recvfrom(4096)
                    if s in listeners:
                        key = (peer, listeners[s])
                        if key not in up:
                            u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                            u.connect((i["ip"], listeners[s]))
                            up[key], back[u] = u, (s, peer)
                            print(time.strftime("%H:%M:%S"), "connection from", peer[0], flush=True)
                        up[key].send(data)
                    else:
                        sock, client = back[s]
                        sock.sendto(data, client)
                except OSError:
                    continue  # e.g. ICMP errors that Windows reports on UDP sockets
    except KeyboardInterrupt:
        pass
    finally:
        zc.unregister_all_services()
        zc.close()


if __name__ == "__main__":
    main()
