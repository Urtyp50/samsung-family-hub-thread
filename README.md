# Join a Samsung Family Hub to your existing Thread network

[Deutsch](README.de.md)

A Samsung Family Hub fridge can be a Thread border router, but it starts its own network (`ST-TIZEN`). SmartThings can move it into your existing network, but asks for a **one-time passcode from that other network**. Many setups have nothing that shows such a passcode.

This repo creates the passcode for you. A temporary [OpenThread border router](https://github.com/openthread/ot-br-posix) runs on your computer with a **simulated radio**, gets your network's credentials, hands them to the fridge and is then deleted. **No Thread USB stick needed.**

## Does it work?

| What | Status |
| --- | --- |
| Family Hub accepts the passcode, fetches the credentials and switches network | Worked on 2026-12-23 on one fridge, with an Apple Thread network. Router in an Ubuntu VM on a Mac. |
| These scripts on macOS (Apple silicon) and Ubuntu 24.04 | Tested with a throwaway network and a test client, not with a fridge |
| Windows with WSL2 | **Untested.** Reports welcome. |
| Thread networks without Apple border routers | **Untested** |
| Fridge and existing routers form one mesh | Confirmed: a Thread lamp in the Apple mesh listed the fridge as a connected router. See [below](#is-it-really-one-mesh) |

## What you need

- A second Thread network that the fridge should join. If the fridge has your only Thread network, this does nothing for you.
- That network's credentials, the "Active dataset TLVs". Home Assistant shows them.
- The SmartThings app with the fridge set up.
- A computer in the same network as the fridge: [Linux](docs/linux.md), [macOS](docs/macos.md) or [Windows](docs/windows.md).

**Shortcut:** if you run the Home Assistant app "OpenThread Border Router" 3.3.0 or later, try its web UI first. According to its [changelog](https://github.com/home-assistant/addons/blob/master/openthread_border_router/CHANGELOG.md) it can share credentials by passcode (ePSKc). Not tested with the fridge.

## How it goes

1. **Get the credentials.** In Home Assistant: Settings → Thread → your preferred network → Network information → copy **Active dataset TLVs**.
2. **Start the temporary router** and load the credentials: [Linux](docs/linux.md) · [macOS](docs/macos.md) · [Windows](docs/windows.md)
3. **In SmartThings:** Settings → Manage Thread network → Unify Thread networks → Join another network. The names may differ by app version and language.
4. **Create the passcode** with `router.sh code` and type it into the app within 10 minutes.
5. **Wait.** The fridge connected after about two minutes and switched network about five minutes later.
6. **Check** the network name with `routers.py` or on Home Assistant's Thread page, then run `router.sh clean`.

> [!WARNING]
> The dataset TLV contains the key to your Thread network. Never post it in an issue, a chat or a screenshot. If it leaks, the network needs new credentials.

## Is it really one mesh?

The network name only shows that the fridge has the credentials. The **partition** shows whether routers share one mesh, but the fridge we tested announces an **outdated partition** over mDNS. Even after a restart, `routers.py` showed this:

```
NETWORK                 PARTITION   ROLE      ROUTER
MyHome                  4ef17567    router    OpenThread BorderRouter #XXXX   <- fridge
MyHome                  6775f14e    leader    Apple TV
```

It was in the mesh anyway. A lamp in partition `6775f14e` had heard the fridge 5 seconds earlier and listed it as a router with an established link. The role is a hint too: a router alone in its partition would be `leader`, not `router`.

So if the partitions differ, ask another Thread device. In Home Assistant, open **Network visualization** in the Matter integration and look for links between the fridge and your Thread devices. If there are none, restart the fridge or put a mains-powered Thread device between it and the next router.

We recommend putting the fridge in the **same subnet** as your other border routers. The passcode worked across two subnets, but both sides then used the same IPv6 prefix in separate networks, which can break routing. We have not seen that happen so far.

## How it works

- `otbr-agent` runs with OpenThread's simulated radio (`ot-rcp`), so it never transmits. Thread over LAN (TREL) and border routing are switched off, so it stays away from your real mesh.
- It loads your dataset and opens a Thread 1.4 credential sharing session (ePSKc) on UDP port 49200, announced as `_meshcop-e._udp`.
- The fridge finds it over mDNS, proves it knows the passcode and reads the dataset.
- In a VM (macOS, Windows), `bridge.py` announces the router on the LAN and relays the UDP packets.

## Troubleshooting

| You see | Try |
| --- | --- |
| No `Session` line in `router.sh watch` | Wait two minutes. Turn off VPNs on computer and phone, check the firewall, put everything in one subnet. |
| `Session … connected`, but the app shows an error | Create a new passcode and enter it right away. |
| Router does not start | Read `~/familyhub/otbr.log`. |
| Wrong network interface | `router.sh stop`, then `router.sh start <interface>`. |
| Wrong address in `bridge.py` | Pass `--ip <LAN address>`. |

## Use it with Claude

The folder [skills/samsung-family-hub-thread](skills/samsung-family-hub-thread) is a skill for Claude Code. It contains the scripts and walks you through the process:

```bash
git clone https://github.com/Urtyp50/samsung-family-hub-thread.git
mkdir -p ~/.claude/skills
cp -r samsung-family-hub-thread/skills/samsung-family-hub-thread ~/.claude/skills/
```

Then ask: "Join my Family Hub to my Thread network."

## Notes

Unofficial project, not affiliated with Samsung, Apple, Home Assistant or the OpenThread project. Use at your own risk. Thread devices that are connected directly to the fridge may have to be added again after the switch. [MIT license](LICENSE).
