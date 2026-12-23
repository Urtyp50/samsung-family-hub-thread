---
name: samsung-family-hub-thread
description: Join a Samsung Family Hub fridge to an existing Thread network by generating the one-time Thread 1.4 passcode (ePSKc) that SmartThings asks for, without a Thread radio. Use when someone wants their Family Hub or SmartThings hub to leave the "ST-TIZEN" Thread network, asks where to get the Thread passcode for "Join another network" or "Unify Thread networks", or wants fridge and Home Assistant, Apple or Google Thread networks combined.
---

# Samsung Family Hub: join an existing Thread network

SmartThings needs a one-time passcode from the network the fridge should join. `scripts/router.sh` runs a temporary OpenThread border router with a simulated radio that holds that network's credentials and issues the passcode.

## Rules

- **Never ask for the dataset TLV in the chat, read it through a tool or put it on a command line.** It contains the network key. The user pastes it into `router.sh load` in their own terminal, where the input is hidden.
- Before you start, tell the user what gets installed (packages, on macOS Lima, on Windows WSL2) and get their OK. Firewall changes need a separate OK.
- Do not edit the script to add a `trel://` radio or to enable border routing. Both could connect the router to the real mesh.
- Report only what you checked. The right network name does not prove that the meshes merged, see step 6.

## Steps

1. **Check that it applies.** The user needs a second Thread network besides the fridge's own, and its credentials. In Home Assistant: Settings → Thread → preferred network → Network information → "Active dataset TLVs". If they run the Home Assistant app "OpenThread Border Router" 3.3.0 or later, its web UI may issue the passcode directly (untested with the fridge), so suggest that first.
2. **Set up the router** (table below): `install`, `start`, then the user runs `load`. It is ready when `load` prints the name of the user's network.
3. **Open the dialog in SmartThings:** Settings → Manage Thread network → Unify Thread networks → Join another network. German: Einstellungen → Thread-Netzwerk verwalten → Thread-Netzwerk vereinheitlichen → Einem anderen Netzwerk beitreten.
4. **Create the passcode** with `router.sh code`. It has 9 digits, is valid for 10 minutes and for one connection. Follow along with `router.sh watch`.
5. **Read the log.**
   - No `Session` line after about two minutes: the fridge does not reach the router. Check VPN, firewall, subnet and the bridge.
   - `Session … connected`: passcode accepted. `Receive ActiveGet`: the fridge is reading the credentials.
   - Then wait. In the one documented run the network name changed about five minutes later. The user should not restart the fridge during that time.
6. **Check with `routers.py`.** The fridge should show the target network. Do not judge the mesh by the fridge's partition: the tested fridge kept announcing an outdated one over mDNS although it had joined. If the partitions differ, look at it from another Thread device, for example with Home Assistant's `matter/network_topology` command or "Network visualization" in the Matter integration. Links between the fridge and other Thread devices mean it is in the mesh. If there are none, suggest a restart of the fridge, the same subnet, or a mains-powered Thread device nearby.
7. **Clean up** with `router.sh clean`, then remove the VM, the Python environment and any firewall rules. This deletes the stored credentials.

## By system

| System | Router | Bridge | Status |
| --- | --- | --- | --- |
| Ubuntu 24.04 | `./router.sh …` directly on the host | not needed | scripts tested without a fridge |
| macOS, Apple silicon | in a Lima VM with `--network=vzNAT`, `start lima0` | `python bridge.py --lima otbr` | scripts tested without a fridge, same method worked with a fridge |
| Windows | in WSL2, `Ubuntu-24.04`, NAT networking | `python bridge.py --wsl Ubuntu-24.04` | untested |

`bridge.py` and `routers.py` need the Python package `zeroconf`, installed in a virtual environment. Full commands per system: [Linux](https://github.com/Urtyp50/samsung-family-hub-thread/blob/main/docs/linux.md), [macOS](https://github.com/Urtyp50/samsung-family-hub-thread/blob/main/docs/macos.md), [Windows](https://github.com/Urtyp50/samsung-family-hub-thread/blob/main/docs/windows.md).

`router.sh demo` loads a throwaway network, so the setup can be tested without real credentials.
