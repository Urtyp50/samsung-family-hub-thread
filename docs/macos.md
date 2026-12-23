# macOS

Tested on an Apple silicon Mac with macOS 27.3. The router runs in a small Ubuntu VM ([Lima](https://lima-vm.io)), `bridge.py` makes it visible on your LAN. You need [Homebrew](https://brew.sh).

```bash
git clone https://github.com/Urtyp50/samsung-family-hub-thread.git
cd samsung-family-hub-thread/skills/samsung-family-hub-thread/scripts

brew install lima
limactl create --tty=false --name=otbr --vm-type=vz --cpus=6 --memory=6 --disk=20 \
  --network=vzNAT --mount-none template:ubuntu-24.04
limactl start --tty=false otbr
limactl copy router.sh otbr:/tmp/router.sh
```

**Terminal 1:** router in the VM

```bash
limactl shell --workdir / otbr
bash /tmp/router.sh install
bash /tmp/router.sh start lima0
bash /tmp/router.sh load        # paste the "Active dataset TLVs", input stays hidden
```

**Terminal 2:** bridge on the Mac, in the `scripts` folder. Leave it running.

```bash
python3 -m venv ~/familyhub-venv && ~/familyhub-venv/bin/pip install zeroconf
~/familyhub-venv/bin/python bridge.py --lima otbr
```

If macOS asks, allow Python to accept incoming connections and to find devices on the local network. Keep the Mac awake.

Open the join dialog in SmartThings, then in **terminal 1**:

```bash
bash /tmp/router.sh code
bash /tmp/router.sh watch
```

Enter the passcode in the app. Terminal 2 prints `connection from …` when the fridge connects.

Check the result with `~/familyhub-venv/bin/python routers.py`. Then stop the bridge with Ctrl+C and delete everything:

```bash
limactl stop -f otbr
limactl delete -f otbr
brew uninstall lima             # only if you do not use Lima otherwise
rm -rf ~/familyhub-venv
```
