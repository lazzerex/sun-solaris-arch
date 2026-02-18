# Installing Solaris 2.6 on QEMU (Arch Linux)

> Based on the [Adafruit guide](https://learn.adafruit.com/build-your-own-sparc-with-qemu-and-solaris) by Matt G.  
> This guide runs **Solaris 2.6 (SunOS 5.6, 1997)** on a emulated SPARCstation 5 via QEMU.
> A Typst-formatted version is also available in `guide.typ`

---

## Prerequisites

Make sure QEMU with SPARC support is installed:

```bash
sudo pacman -S qemu-system-sparc
```

Verify it works:

```bash
qemu-system-sparc --version
```

You'll also need the **Solaris 2.6 SPARC ISO** (`solaris_2.6_598_sparc.iso`). You can find it archived on various vintage OS repositories.

---

## Step 1: Create a Disk Image

QEMU uses the `qcow2` disk format. Create a ~9.1 GB disk image:

```bash
qemu-img create -f qcow2 sparc.qcow2 9663676416
```

>  Solaris disks must be **labelled** before they can be used. We can't install yet, first we need to boot into Solaris to format and label the disk.

---

## Step 2: First Boot — Format and Label the Disk

Boot from the CD into single-user mode to prepare the disk:

```bash
qemu-system-sparc -M SS-5 -m 128 \
  -drive file=sparc.qcow2,bus=0,unit=0,media=disk \
  -drive file=solaris_2.6_598_sparc.iso,bus=0,unit=2,media=cdrom,readonly=on
```

When OpenBIOS starts and gives you a prompt, type:

```
boot cdrom:d -vs
```

This boots into **single-user mode** and drops you to a root prompt (`#`).

---

## Step 3: Prepare and Format the Disk

Run these commands to detect devices and launch the disk formatter:

```bash
# drvconfig
# disks
# format
```

Solaris only knows a few specific disk types, so you need to define a custom geometry. Follow the prompts:

```
Specify disk (enter its number): 0
Specify disk type (enter its number): 16

Enter number of data cylinders: 16381
Enter number of heads: 16
Enter number of data sectors/track: 63
Enter disk type name (remember quotes): "Qemu9G"
```

> For all other prompts, just press **Enter** to accept the defaults.

### Label the Disk

Once formatting is done, label the disk from the format prompt:

```
format> label
Ready to label disk, continue? y
```

Then quit the format utility and reboot:

```
format> q
# reboot
```

---

## Step 4: Install Solaris

After reboot, OpenBIOS will appear again. This time boot the full installer:

```
boot cdrom:d
```

The graphical installer will launch. Follow these steps:

### Networking
- Pick a **hostname**
- Set **Networked**: Yes
- **IP Address**: `10.0.2.15` (QEMU's internal network)
- **Name service**: Other
- **Part of a subnet**: No

### Time & Locale
- Set your timezone, time, and date
- When you reach **"Allocate Client Services"**, just click **Continue**
- Pick an additional language if desired

### Software Group
Choose how much to install:

| Option | Size | Notes |
|--------|------|-------|
| Core System Support | 181 MB | Minimal, command line only |
| End User System Support | 374 MB | Enough to run the OS |
| Developer System Support | 633 MB | Includes build tools |
| Entire Distribution | 701 MB | Everything |

**End User** is a good starting point. Avoid customizing unless you know what you're doing.

### Disk Selection
The installer should auto-select your disk (`c0t0d0`). If not, select it manually and click the **>** arrow to add it to the selected disks list.

### Disk Layout
- Click **Continue** when asked about preserving data
- Click **Auto Layout**, then **Continue**
- Click **Continue** on the remote file systems page

### Begin Installation
Review the profile summary and click **Begin Installation**.

>  **Important**: When prompted about rebooting, choose **Manual Reboot**, you need to configure some settings before rebooting or it won't boot correctly.

---

## Step 5: Post-Install Configuration

After installation finishes you'll be at a root prompt (`#`). Now configure the system before rebooting.

> Note: `^D` means press **Ctrl+D**

### Set SCSI Flags (required for proper boot)

```bash
# cd /a/etc
# cat >> system
set scsi_options=0x58
^D
```

### Configure Default Network Router

```bash
# cat > defaultrouter
10.0.2.2
^D
```

### Configure DNS

Enable DNS in the name service switch:

```bash
# sed 's/hosts:.*files/hosts: files dns/g' nsswitch.conf > nsswitch.conf.new
# mv nsswitch.conf nsswitch.conf.old && mv nsswitch.conf.new nsswitch.conf
# chmod 644 nsswitch.conf
```

Add the nameserver:

```bash
# cat > resolv.conf
nameserver 10.0.2.3
^D
```

### Reboot

```bash
# reboot
```

---

## Step 6: First Login and User Setup

After reboot, you'll see the Solaris login screen. Log in as **root** using the password you set during installation.

You'll be asked which desktop environment to use:
- **CDE** (Common Desktop Environment): default, recommended
- **OpenWindows**: older, more minimal

### Create a Normal User

It's good practice to avoid using root for daily use. To create a user account:

1. Open **Applications** from the bottom panel
2. Go to **System_Admin**
3. Launch **Admintool**
4. Go to **Edit → Add**
5. Fill in the user details. For the home directory path, use: `/export/home/yourusername`
6. Click **OK** and exit Admintool

Log out (click **Exit** on the bottom panel → **OK**), then log in as your new user. You'll be prompted to set a password on first login.

> If a registration window appears, click **Never Register**.

---

## Step 7: Booting the Installed System (Future Starts)

Once installed, you no longer need the CD. Start Solaris with just:

```bash
qemu-system-sparc -M SS-5 -m 128 \
  -drive file=sparc.qcow2,bus=0,unit=0,media=disk
```

---

## Shutting Down

Never just close QEMU — shut down properly:

1. Click **Exit** on the bottom panel
2. Go to **Options → Command Line Login**
3. Press **Enter** to get a console prompt
4. Log in as root
5. Run:

```bash
shutdown now
```

6. Then close QEMU

---

## Quick Reference

| QEMU Network Address | Purpose |
|----------------------|---------|
| `10.0.2.15` | Guest (Solaris) IP |
| `10.0.2.2` | Default gateway (router) |
| `10.0.2.3` | DNS nameserver |

| Command | Description |
|---------|-------------|
| `boot cdrom:d -vs` | Boot CD into single-user mode |
| `boot cdrom:d` | Boot CD into installer |
| `drvconfig && disks` | Detect SCSI devices |
| `format` | Disk formatting utility |
| `shutdown now` | Safely shut down Solaris |

---

## Troubleshooting

**System won't boot after install** — Make sure you added `set scsi_options=0x58` to `/a/etc/system` before rebooting from the installer.

**Disk not detected in installer** — Make sure you ran `drvconfig`, `disks`, and `format` + labelled the disk in Step 3.

**Very slow performance** — SPARC emulation is inherently slow. Give the system a few minutes on first boot.

**No network after boot** — Double-check your `defaultrouter` and `resolv.conf` files were written correctly in `/a/etc/`.
