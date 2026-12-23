# Windows (WSL2)

> [!IMPORTANT]
> **Untested.** This follows the macOS setup, with WSL2 as the Ubuntu VM. Please open an issue if it works or fails for you.

You need Windows 10 or 11 with WSL2, [Python](https://www.python.org/downloads/windows/) and [Git](https://git-scm.com/download/win).

**PowerShell as administrator:** install Ubuntu and open the firewall. Restart if Windows asks.

```powershell
wsl --install -d Ubuntu-24.04
New-NetFirewallRule -DisplayName "FamilyHub Thread" -Direction Inbound -Protocol UDP -LocalPort 49200,5353 -Action Allow
```

**Normal PowerShell:** get the scripts and open Ubuntu in that folder.

```powershell
git clone https://github.com/Urtyp50/samsung-family-hub-thread.git
cd samsung-family-hub-thread\skills\samsung-family-hub-thread\scripts
wsl -d Ubuntu-24.04
```

**In Ubuntu.** Keep this window open, or WSL shuts down.

```bash
bash router.sh install
bash router.sh start
bash router.sh load        # paste the "Active dataset TLVs", input stays hidden
```

**Second PowerShell window,** in the same `scripts` folder. Leave it running.

```powershell
python -m venv $HOME\familyhub-venv
& $HOME\familyhub-venv\Scripts\python -m pip install zeroconf
& $HOME\familyhub-venv\Scripts\python bridge.py --wsl Ubuntu-24.04
```

Open the join dialog in SmartThings, then in the **Ubuntu window**:

```bash
bash router.sh code
bash router.sh watch
```

Enter the passcode in the app. The second window prints `connection from …` when the fridge connects.

Check the result with `& $HOME\familyhub-venv\Scripts\python routers.py`. Then clean up:

```bash
bash router.sh clean       # in Ubuntu
```

```powershell
Remove-Item -Recurse $HOME\familyhub-venv
Remove-NetFirewallRule -DisplayName "FamilyHub Thread"    # as administrator
```

`bridge.py` expects WSL's default NAT networking. With `networkingMode=mirrored` Ubuntu shares the Windows addresses and the ports may collide.
