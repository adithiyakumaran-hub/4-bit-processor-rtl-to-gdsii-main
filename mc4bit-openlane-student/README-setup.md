# Student setup guide: 4-bit processor RTL-to-GDSII

Use this guide **before the session**. The OpenLane image and SKY130A PDK downloads are large; finishing setup in advance leaves the live session for the backend concepts and reports.

## What you will install

- Ubuntu 22.04 inside Windows Subsystem for Linux (WSL2)
- Docker Desktop with WSL2 integration
- OpenLane 1.0.2 in a pinned Docker image
- Ciel-managed SKY130A PDK at a pinned OpenPDK revision
- Icarus Verilog for a quick RTL self-check
- KLayout for opening the final GDSII layout

This guide uses the computer's **C: drive only**. The active files live in Ubuntu's WSL2 virtual Linux disk, which Windows stores on C: by default. From Windows Explorer, that location is available at `\\wsl.localhost\Ubuntu-22.04\home\<your-Ubuntu-name>`. Keep the active project and PDK under the Ubuntu home folder (`~/...`), rather than under `/mnt/c`: this still uses C: storage and gives Docker normal Linux file ownership and permissions.

## 1. Install or check WSL2 and Ubuntu 22.04

Open **PowerShell as Administrator**. If WSL is not installed, run:

```powershell
wsl --install -d Ubuntu-22.04
```

Restart Windows if prompted. Launch Ubuntu 22.04 from the Start menu and create a Linux username and password. The password is not shown as you type.

Check the WSL version from PowerShell:

```powershell
wsl --list --verbose
```

Ubuntu should show version `2`. If it shows `1`, run `wsl --set-version Ubuntu-22.04 2` in PowerShell and wait for conversion to finish.

## 2. Install Docker Desktop

Install Docker Desktop for Windows from the official Docker download page. In Docker Desktop settings:

1. Select the **WSL 2 engine/backend**. Do not use Docker VMM for this guide.
2. Under **Resources → WSL Integration**, enable integration for **Ubuntu-22.04**.
3. Apply changes and wait until Docker Desktop reports it is running.

This guide stores the project under `/home/<UbuntuName>` in the WSL Linux filesystem. Docker Desktop's WSL 2 engine supports binding that path into a container; Docker VMM does not. If the PC is configured to use Docker VMM, switch the engine to WSL 2 for this session. See the [Docker WSL documentation](https://docs.docker.com/desktop/features/wsl/) for backend details.

Open an Ubuntu terminal (not a PowerShell prompt). Check the selected Docker context and connection:

```bash
docker context ls
docker version
```

The selected context is marked with `*`. A successful connection shows both a **Client** and a **Server: Docker Desktop** section in `docker version`. With WSL integration, use the `default` context if `desktop-linux` shows a Windows `npipe://` endpoint; Ubuntu's Linux CLI cannot use that Windows named pipe. Check Docker Desktop is running and WSL integration is enabled before selecting it.

```bash
docker context use default
docker version
```

If this shows both Client and Server, leave `default` selected for the rest of the setup.

### If Docker shows only the Client, or reports a socket/context error

The Docker CLI is present, but Ubuntu is not connected to the Docker Desktop Engine. Do not continue to the PDK or OpenLane steps yet, and do not use `chmod 666` on the socket. First check Docker Desktop:

1. Start Docker Desktop in Windows and wait until it says it is running.
2. In Docker Desktop settings, select the **WSL 2 engine/backend**, not Docker VMM (full WSL integration is not available with Docker VMM).
3. In **Settings → Resources → WSL Integration**, enable the Ubuntu distribution being used (for this guide, `Ubuntu-22.04`), then select **Apply**.
4. Confirm Docker Desktop is using Linux containers.
5. In Windows PowerShell, run `wsl --shutdown`. Reopen the same Ubuntu distribution.
6. In Ubuntu, inspect the contexts and select `default` if `desktop-linux` points to `npipe://`:

   ```bash
   docker context ls
   docker context use default
   docker version
   ```

   Do not select `desktop-linux` from the Ubuntu Linux CLI when it lists a Windows named-pipe endpoint such as `npipe:////./pipe/dockerDesktopLinuxEngine`. That endpoint works for Windows clients, but this Linux CLI reports `protocol not available` for it. For WSL, the `default` context should connect through the Unix socket after Docker Desktop WSL integration is enabled.

If it still fails, collect these diagnostics in Ubuntu and show them to the instructor:

```bash
docker context ls
which docker
ls -l /var/run/docker.sock
id
```

Keep the context that successfully shows both Client and Server, normally `default` for WSL integration. If no context connects, confirm Docker Desktop's WSL 2 engine and integration for the exact distribution, then repeat `wsl --shutdown`. Avoid installing and starting a separate Linux `docker.io` daemon inside Ubuntu, since this session expects Docker Desktop's engine.

## 3. Install Linux tools and Ciel

In Ubuntu:

```bash
sudo apt update
sudo apt install -y python3-pip unzip iverilog
python3 -m pip install --user --upgrade --no-cache-dir ciel
```

If the shell says `ciel: command not found`, add its user install directory for this terminal and retry:

```bash
export PATH="$HOME/.local/bin:$PATH"
ciel --version
```

## 4. Download the SKY130A PDK

The session uses this pinned OpenPDK revision so students use the same technology files:

```bash
ciel enable --pdk-family sky130 0fe599b2afb6708d281543108caf8310912f54af
```

This download can take time. Wait for the command to finish. In the **same Ubuntu terminal**, define the environment variables before checking the PDK files:

```bash
export PDK_ROOT="$HOME/.ciel"
export PDK=sky130A
```

Confirm that `PDK_ROOT` points into your Ubuntu home folder, then check both required files:

```bash
echo "PDK_ROOT=$PDK_ROOT"
ls -ld "$PDK_ROOT" "$PDK_ROOT/sky130A"

if test -f "$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef"; then
  echo "LEF check PASS"
else
  echo "LEF check FAIL — rerun the Ciel download and inspect PDK_ROOT"
fi

if test -f "$PDK_ROOT/sky130A/libs.tech/openlane/sky130_fd_sc_hd/tracks.info"; then
  echo "tracks check PASS"
else
  echo "tracks check FAIL — rerun the Ciel download and inspect PDK_ROOT"
fi
```

Both checks must print `PASS` before moving to Step 5. If either check prints no message or a failure, first make sure the variables are set in this terminal:

```bash
export PDK_ROOT="$HOME/.ciel"
export PDK=sky130A
```

You can diagnose the individual file checks with:

```bash
test -f "$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef"
echo "LEF exit code: $?"
test -f "$PDK_ROOT/sky130A/libs.tech/openlane/sky130_fd_sc_hd/tracks.info"
echo "tracks exit code: $?"
```

An exit code of `0` means that file exists; `1` means it was not found. In the normal Ciel installation, `$PDK_ROOT/sky130A` may be a symbolic link into Ciel's versioned PDK directory; that is expected.

## 5. Download the OpenLane image

In the same Ubuntu terminal, pull the exact image used in the session:

```bash
docker pull ghcr.io/the-openroad-project/openlane:ff5509f65b17bfa4068d5336495ab1718987ff69-amd64
```

Confirm Docker can see it:

```bash
docker image ls ghcr.io/the-openroad-project/openlane
```

## 6. Get the starter project into Ubuntu's C:-backed WSL storage

Download `mc4bit_openlane_starter.zip` from the course materials to Windows **Downloads** (on C:). In Ubuntu, create a dedicated project folder and extract the ZIP **into that folder**. The ZIP contains the project files at its top level; it does not create a `mc4bit-openlane/` parent folder automatically. Replace `WindowsName` below with the folder name shown under `C:\Users` in File Explorer:

```bash
cp /mnt/c/Users/WindowsName/Downloads/mc4bit_openlane_starter.zip ~/mc4bit_openlane_starter.zip
mkdir -p ~/mc4bit-openlane-student
unzip -o ~/mc4bit_openlane_starter.zip -d ~/mc4bit-openlane-student
cd ~/mc4bit-openlane-student
```

If students prefer File Explorer, they can open Ubuntu home by running `explorer.exe .` from Ubuntu and copy the ZIP into that window, then use the `mkdir` and `unzip -d` commands above. Windows may show the path as `\\wsl.localhost\Ubuntu-22.04\home\<UbuntuName>`; this is still stored within WSL's C:-backed virtual disk.

If the ZIP was already extracted directly into `~/` by mistake, do not unzip it over and over or run `mv mc4bit-openlane ...`—there is no parent folder with that name. Move the extracted project items into the dedicated folder with:

```bash
mkdir -p ~/mc4bit-openlane-student
mv ~/config.json ~/README.md ~/README-source.md ~/src ~/tb ~/mc4bit-openlane-student/
cd ~/mc4bit-openlane-student
```

The commands above are for a fresh setup. If `~/mc4bit-openlane-student` already contains a project, skip extraction so you do not overwrite files you have edited.

Check the project files:

```bash
ls config.json src tb
```

## 7. Run the RTL pre-check

This check is not an ASIC implementation step. It confirms the supplied RTL still runs before the physical flow:

```bash
cd ~/mc4bit-openlane-student
iverilog -g2012 -s tb_check -o /tmp/mc4bit_tb src/*.v tb/tb_check.v
vvp /tmp/mc4bit_tb
```

Expected final line:

```text
TB_CHECK PASS: 12/12 instructions correct
```

## 8. Confirm the container can see the project and PDK

Run this in Ubuntu. It checks the bind mounts and exits; it does not start the physical-design flow:

```bash
docker run --rm \
  -v "$HOME/mc4bit-openlane-student:/design" \
  -v "$PDK_ROOT/sky130A:/pdk/sky130A:ro" \
  -e PDK_ROOT=/pdk -e PDK=sky130A \
  --entrypoint /bin/sh \
  ghcr.io/the-openroad-project/openlane:ff5509f65b17bfa4068d5336495ab1718987ff69-amd64 \
  -lc 'test -f /design/config.json && test -f /pdk/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef && echo "Docker mount check PASS"'
```

Expected output includes `Docker mount check PASS`.

The project bind mount points from WSL's Linux home into the container at `/design`. The PDK mount is read-only. The flow writes generated run files back into the project folder under `runs/`.

## 9. Install KLayout on Windows — final setup step

After the RTL pre-check and Docker mount check both pass, install KLayout on Windows. Download and run the Windows installer from the [official KLayout download page](https://www.klayout.de/build.html), using the default options. No PDK setup is needed just to view GDSII. KLayout is for the session's later layout inspection; it is not needed for the earlier RTL check or Docker mount check. During the session, we will open `cpu_top.gds` from the run output folder.

## Ready-for-class checklist

- [ ] Ubuntu-22.04 opens and `wsl --list --verbose` shows version 2.
- [ ] Docker Desktop is running and `docker version` shows Client and Server.
- [ ] `ciel --version` works.
- [ ] Both PDK file checks print `PASS`.
- [ ] The pinned OpenLane image appears in `docker image ls`.
- [ ] `TB_CHECK PASS: 12/12 instructions correct` appears.
- [ ] Docker mount check prints `Docker mount check PASS`.
- [ ] KLayout is installed on Windows and launches.

Bring a laptop power adapter and enough free space on C: for Ubuntu/WSL, the image, PDK, project, and generated run files. If any item fails, record the exact error and fix it before the live session.

## Official references

- [Microsoft: Install WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
- [Docker Desktop: Install on Windows](https://docs.docker.com/desktop/setup/install/windows-install/)
- [Docker Desktop: WSL 2 backend and integration](https://docs.docker.com/desktop/features/wsl/)
- [Ciel: SKY130 PDK setup](https://github.com/fossi-foundation/ciel)
- [OpenLane 1 repository and documentation](https://github.com/The-OpenROAD-Project/openlane)
- [KLayout downloads](https://www.klayout.de/build.html)
