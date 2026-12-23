# Linux (Ubuntu)

Tested on Ubuntu 24.04 with a throwaway network, not with a fridge. Other Debian-based systems may work.

The router runs directly on the computer, no VM and no bridge. The computer must be in your home network itself, not in a VM behind NAT.

```bash
git clone https://github.com/Urtyp50/samsung-family-hub-thread.git
cd samsung-family-hub-thread/skills/samsung-family-hub-thread/scripts

./router.sh install     # packages and build
./router.sh start       # or: ./router.sh start enp3s0
./router.sh load        # paste the "Active dataset TLVs", input stays hidden
```

If `sudo ufw status` says the firewall is active, open two ports:

```bash
sudo ufw allow 49200/udp
sudo ufw allow 5353/udp
```

Open the join dialog in SmartThings, then create the passcode and enter it in the app:

```bash
./router.sh code
./router.sh watch       # shows when the fridge connects
```

`Session … connected` means the passcode was accepted, `Receive ActiveGet` means the fridge is fetching the credentials.

Check the result:

```bash
sudo apt-get install -y python3-venv
python3 -m venv ~/familyhub-venv && ~/familyhub-venv/bin/pip install zeroconf
~/familyhub-venv/bin/python routers.py
```

Clean up after the switch. This deletes the router and the credentials:

```bash
./router.sh clean
rm -rf ~/familyhub-venv
sudo ufw delete allow 49200/udp    # only if you opened them
sudo ufw delete allow 5353/udp
```
