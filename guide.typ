#set document(
  title: "Installing Solaris 2.6 on QEMU (Arch Linux)",
  author: "Based on Adafruit guide by Matt G",
)

#set page(
  paper: "a4",
  margin: (x: 2.5cm, y: 2.5cm),
  header: align(right)[
    #text(size: 8pt, fill: luma(150))[Solaris 2.6 on QEMU, Arch Linux Guide]
  ],
  footer: align(center)[
    #text(size: 8pt, fill: luma(150))[#context counter(page).display("1 of 1", both: true)]
  ],
)

#set text(font: "Linux Libertine", size: 10.5pt, lang: "en")
#set par(justify: true, leading: 0.65em)
#set heading(numbering: "1.")

#show heading.where(level: 1): it => {
  v(1.2em)
  block(
    fill: luma(230),
    inset: (x: 10pt, y: 7pt),
    radius: 4pt,
    width: 100%,
    text(weight: "bold", size: 13pt)[#it]
  )
  v(0.5em)
}

#show heading.where(level: 2): it => {
  v(0.8em)
  text(weight: "bold", size: 11pt, fill: rgb("#2c5f8a"))[#it]
  v(0.3em)
}

#show heading.where(level: 3): it => {
  v(0.5em)
  text(weight: "bold", size: 10.5pt)[#it]
  v(0.2em)
}

// Code block style
#let code(body) = block(
  fill: luma(245),
  stroke: (left: 3pt + rgb("#2c5f8a"), rest: 0.5pt + luma(200)),
  inset: (x: 12pt, y: 9pt),
  radius: (right: 4pt),
  width: 100%,
  text(font: "DejaVu Sans Mono", size: 9pt)[#body]
)

// Warning/note box
#let note(icon, color, body) = block(
  fill: color.lighten(88%),
  stroke: 0.7pt + color,
  inset: 10pt,
  radius: 4pt,
  width: 100%,
  [#text(fill: color, weight: "bold")[#icon] #body]
)

// ─── TITLE ────────────────────────────────────────────────────────────────────

#align(center)[
  #v(1em)
  #text(size: 22pt, weight: "bold")[Installing Solaris 2.6 on QEMU]
  #v(0.3em)
  #text(size: 13pt, fill: luma(80))[Arch Linux, SPARCstation 5 Emulation]
  #v(0.5em)
  #line(length: 100%, stroke: 0.8pt + luma(180))
  #v(0.3em)
  #text(size: 9pt, fill: luma(120))[
    Based on the Adafruit guide by Matt G ·
    #link("https://learn.adafruit.com/build-your-own-sparc-with-qemu-and-solaris")
  ]
  #v(1em)
]

This guide walks through running *Solaris 2.6 (SunOS 5.6, 1997)* inside QEMU on Arch Linux, emulating a Sun SPARCstation 5. At the time of its release, this was one of the most capable Unix workstations available, and now you can run it on your modern machine.

#v(0.5em)

// ─── PREREQUISITES ────────────────────────────────────────────────────────────

= Prerequisites

Install QEMU with SPARC emulation support from the Arch repos:

#code[sudo pacman -S qemu-system-sparc]

Verify the installation:

#code[qemu-system-sparc --version]

You will also need the *Solaris 2.6 SPARC ISO* (`solaris_2.6_598_sparc.iso`), available from vintage OS archives online.

// ─── STEP 1 ───────────────────────────────────────────────────────────────────

= Create a Disk Image

QEMU uses the `qcow2` disk format. Create a \~9.1 GB virtual disk:

#code[qemu-img create -f qcow2 sparc.qcow2 9663676416]

#note(
  "⚠ Warning:",
  rgb("#c0392b"),
  [Solaris disks must be *labelled* before they can be used for installation. Do not try to install yet, so follow Step 2 first to boot and format the disk.]
)

// ─── STEP 2 ───────────────────────────────────────────────────────────────────

= First Boot: Format and Label the Disk

Boot from the CD into single-user mode to prepare the disk:

#code[
  qemu-system-sparc -M SS-5 -m 128 \\ \
  \ \ -drive file=sparc.qcow2,bus=0,unit=0,media=disk \\ \
  \ \ -drive file=solaris_2.6_598_sparc.iso,bus=0,unit=2,media=cdrom,readonly=on
]

When OpenBIOS starts and gives you a prompt, type:

#code[boot cdrom:d -vs]

This boots into *single-user mode* and drops you to a root prompt (`#`).

// ─── STEP 3 ───────────────────────────────────────────────────────────────────

= Prepare and Format the Disk

Run the following commands to detect SCSI devices and launch the disk formatter:

#code[
  \# drvconfig \
  \# disks \
  \# format
]

Solaris only recognizes a few built-in disk types, so you need to define a custom geometry. Answer the prompts as follows:

#code[
  Specify disk (enter its number): 0 \
  Specify disk type (enter its number): 16 \
  \
  Enter number of data cylinders: 16381 \
  Enter number of heads: 16 \
  Enter number of data sectors/track: 63 \
  Enter disk type name (remember quotes): "Qemu9G"
]

#note(
  "ℹ Note:",
  rgb("#2980b9"),
  [For all other prompts not listed above, press *Enter* to accept the defaults.]
)

== Label the Disk

Once the disk geometry is defined, label it from the format prompt:

#code[
  format\> label \
  Ready to label disk, continue? y
]

Then quit and reboot:

#code[
  format\> q \
  \# reboot
]

// ─── STEP 4 ───────────────────────────────────────────────────────────────────

= Install Solaris

After reboot, OpenBIOS will appear again. This time boot the full installer:

#code[boot cdrom:d]

The graphical installer will launch. Here are the key settings to configure:

== Networking

- Pick a *hostname*
- *Networked*: Yes
- *IP Address*: `10.0.2.15` (QEMU's internal network)
- *Name service*: Other
- *Part of a subnet*: No

== Time & Locale

Set your timezone, time, and date. When you reach *"Allocate Client Services"*, click *Continue*. Pick an additional language if desired.

== Software Group

Choose how much of Solaris to install:

#table(
  columns: (auto, auto, 1fr),
  stroke: 0.5pt + luma(200),
  fill: (_, row) => if row == 0 { luma(230) } else if calc.odd(row) { luma(250) } else { white },
  inset: 8pt,
  table.header(
    text(weight: "bold")[Option],
    text(weight: "bold")[Size],
    text(weight: "bold")[Notes],
  ),
  [Core System Support],    [181 MB], [Minimal, command line only],
  [End User System Support],[374 MB], [Recommended, enough to run the OS],
  [Developer System Support],[633 MB],[Includes compilers and build tools],
  [Entire Distribution],    [701 MB], [Installs everything],
)

#v(0.4em)
*End User* is the recommended starting point. Avoid customizing the package list unless you know Solaris package dependencies well.

== Disk Selection & Layout

The installer should auto-select your virtual disk (`c0t0d0`). If not, select it and click the *>* arrow. Then:

- Click *Continue* when asked about preserving existing data
- Click *Auto Layout*, then *Continue*
- Click *Continue* on the remote file systems page

== Begin Installation

Review the profile summary, then click *Begin Installation*.

#note(
  "⚠ Important:",
  rgb("#c0392b"),
  [When prompted about rebooting, choose *Manual Reboot*. You must configure post-install settings before the first boot because the system will not start correctly otherwise.]
)

// ─── STEP 5 ───────────────────────────────────────────────────────────────────

= Post-Install Configuration

After installation finishes you will be at a root prompt (`#`). Apply these settings *before* rebooting. `^D` means press *Ctrl+D*.

== Set SCSI Flags (Required for Boot)

#code[
  \# cd /a/etc \
  \# cat \>\> system \
  set scsi_options=0x58 \
  \^D
]

== Configure Default Network Router

#code[
  \# cat \> defaultrouter \
  10.0.2.2 \
  \^D
]

== Configure DNS

Enable DNS resolution by patching `nsswitch.conf`:

#code[
  \# sed 's/hosts:.\*files/hosts: files dns/g' nsswitch.conf \> nsswitch.conf.new \
  \# mv nsswitch.conf nsswitch.conf.old \&\& mv nsswitch.conf.new nsswitch.conf \
  \# chmod 644 nsswitch.conf
]

Add the nameserver:

#code[
  \# cat \> resolv.conf \
  nameserver 10.0.2.3 \
  \^D
]

== Reboot

#code[\# reboot]

// ─── STEP 6 ───────────────────────────────────────────────────────────────────

= First Login and User Setup

After reboot, the Solaris login screen will appear. Log in as *root* with the password set during installation. You will be asked to choose a desktop environment:

- *CDE* (Common Desktop Environment), default and recommended
- *OpenWindows*, older and more minimal

== Create a Normal User Account

Avoid using root for daily tasks. To create a regular user:

+ Open *Applications* from the bottom panel
+ Navigate to *System_Admin*
+ Launch *Admintool*
+ Go to *Edit → Add*
+ Fill in the user details. Set the home directory path to `/export/home/yourusername`
+ Click *OK* and exit Admintool

Log out (*Exit* on the bottom panel → *OK*), then log in as your new user. You will be prompted to set a password on first login.

#note(
  "ℹ Note:",
  rgb("#2980b9"),
  [If a software registration window appears, click *Never Register*.]
)

// ─── STEP 7 ───────────────────────────────────────────────────────────────────

= Booting the Installed System

Once installed, you no longer need the CD image. Start Solaris with:

#code[
  qemu-system-sparc -M SS-5 -m 128 \\ \
  \ \ -drive file=sparc.qcow2,bus=0,unit=0,media=disk
]

// ─── SHUTDOWN ─────────────────────────────────────────────────────────────────

= Shutting Down

Never close QEMU abruptly, always shut down the OS properly:

+ Click *Exit* on the bottom panel
+ Go to *Options → Command Line Login*
+ Press *Enter* to get a console login prompt
+ Log in as root
+ Run `shutdown now`
+ Then close QEMU

// ─── QUICK REFERENCE ──────────────────────────────────────────────────────────

= Quick Reference

== Network Addresses

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(200),
  fill: (_, row) => if row == 0 { luma(230) } else if calc.odd(row) { luma(250) } else { white },
  inset: 8pt,
  table.header(
    text(weight: "bold")[Address],
    text(weight: "bold")[Purpose],
  ),
  [`10.0.2.15`], [Guest Solaris IP],
  [`10.0.2.2`],  [Default gateway and router],
  [`10.0.2.3`],  [DNS nameserver],
)

#v(0.6em)

== Useful Commands

#table(
  columns: (auto, 1fr),
  stroke: 0.5pt + luma(200),
  fill: (_, row) => if row == 0 { luma(230) } else if calc.odd(row) { luma(250) } else { white },
  inset: 8pt,
  table.header(
    text(weight: "bold")[Command],
    text(weight: "bold")[Description],
  ),
  [`boot cdrom:d -vs`],     [Boot CD into single-user mode],
  [`boot cdrom:d`],         [Boot CD into the graphical installer],
  [`drvconfig && disks`],   [Detect SCSI devices],
  [`format`],               [Launch disk formatting utility],
  [`shutdown now`],         [Safely shut down Solaris],
)

// ─── TROUBLESHOOTING ──────────────────────────────────────────────────────────

= Troubleshooting

#let issue(title, body) = {
  v(0.3em)
  text(weight: "bold")[#title]
  linebreak()
  body
  v(0.3em)
}

#issue(
  "System won't boot after installation",
  [Verify that `set scsi_options=0x58` was appended to `/a/etc/system` before rebooting from the installer (Step 5).]
)

#issue(
  "Disk not detected in the installer",
  [Ensure you ran `drvconfig`, `disks`, `format`, and labelled the disk as described in Step 3 before launching the installer.]
)

#issue(
  "Very slow performance",
  [SPARC emulation is inherently slow on modern x86 hardware. Allow several minutes for the first boot before assuming the system is frozen.]
)

#issue(
  "No network connectivity after boot",
  [Double-check that `defaultrouter` and `resolv.conf` were written correctly into `/a/etc/` during post-install configuration (Step 5).]
)
