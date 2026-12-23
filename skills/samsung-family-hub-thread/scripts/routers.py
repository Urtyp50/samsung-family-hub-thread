#!/usr/bin/env python3
"""List all Thread border routers on the LAN with network name, partition and role.

Routers of one mesh normally show the same partition. A Samsung Family Hub may announce
an outdated one, so check it from another Thread device before you conclude it is separate.
Needs: pip install zeroconf
"""
import sys, time

try:
    from zeroconf import ServiceBrowser, Zeroconf
except ImportError:
    sys.exit("Missing package. Run: python -m pip install zeroconf")

TYPE = "_meshcop._udp.local."
ROLES = ["detached", "child", "router", "leader"]
names = set()


class Listener:
    def add_service(self, zc, t, name): names.add(name)
    def update_service(self, zc, t, name): names.add(name)
    def remove_service(self, zc, t, name): names.discard(name)


zc = Zeroconf()
ServiceBrowser(zc, TYPE, Listener())
time.sleep(4)
rows = []
for n in sorted(names):
    info = zc.get_service_info(TYPE, n, timeout=2000)
    if not info:
        continue
    p = info.properties
    sb = int.from_bytes(p.get(b"sb") or b"", "big")
    rows.append(((p.get(b"nn") or b"-").decode("utf-8", "replace"),
                 (p.get(b"pt") or b"").hex() or "-", ROLES[(sb >> 9) & 3],
                 n[: -len(TYPE) - 1]))
zc.close()
print(f"{'NETWORK':<24}{'PARTITION':<12}{'ROLE':<10}ROUTER")
for r in sorted(rows):
    print(f"{r[0]:<24}{r[1]:<12}{r[2]:<10}{r[3]}")
