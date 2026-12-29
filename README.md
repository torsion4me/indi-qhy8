# INDI driver for the original QHY8 (indi_qhy8_ccd)

A separate driver for the first QHY8 model, which identifies itself as "QHY-8 S". It installs next to the
regular QHY driver (`indi_qhy_ccd`) and replaces none of its files. It also runs other QHY cameras, such as a
guide camera; see [Other QHY cameras](#other-qhy-cameras).

Based on the QHY driver from INDI 2.2.6.1. Works on a Raspberry Pi 4 (Debian 13) with a real QHY8 and a
QHY5L-II guide camera: sequences, aborting and both cameras in one session.

## Install

Install these first, built from source:

- INDI 2.2.6 or newer. The package in Debian 13 "Trixie" is 1.9.9, which is too old.
- `libqhy` from `indi-3rdparty` (the QHY SDK). The regular `indi-qhy` driver is optional.

Then, on the Raspberry Pi:

```bash
cd indi-qhy8
bash install.sh
```

Unplug and re-plug the camera and run `lsusb`:

| ID          | Meaning                                                         |
|-------------|-----------------------------------------------------------------|
| `1618:6001` | Correct firmware loaded, ready to use                           |
| `1618:6000` | No firmware loaded; check that `/sbin/fxload` exists            |
| `16c0:2972` | Stock firmware loaded; check `/etc/udev/rules.d/86-qhy8s.rules` |

Restart KStars and choose **QHY8 CCD (original)** in the Ekos profile. The camera appears as
"QHY8 CCD QHY8-C" and has its own saved settings.

After updating INDI, run `install.sh` again so that the driver matches the new INDI libraries.
`bash install.sh --remove` removes the driver, the firmware and the rule.

## Using a second QHY camera, such as a guide camera

Select only **QHY8 CCD (original)** in the Ekos profile, not "QHY CCD" as well. It finds all connected QHY
cameras. Then assign them in the optical trains:

- main camera: "QHY8 CCD QHY8-C"
- guide camera: for a QHY5L-II, a name like "QHY8 CCD QHY5LII-M"

Every camera name starts with "QHY8 CCD", because KStars uses that to match cameras to the driver. Settings
saved with the regular driver are not carried over; set gain, offset and so on once more.

## Other QHY cameras

This is the regular QHY driver plus fixes that only switch on for the original QHY8. Other cameras should
therefore behave as they do with the regular driver, including cooling, filter wheel and GPS support.

| Camera                    | Status                                              |
|---------------------------|-----------------------------------------------------|
| Original QHY8, QHY5L-II   | Tested with real cameras                            |
| QHY8L, QHY8PRO, QHY811    | Detection checked in simulation only                |
| Other QHY cameras         | Not tested                                          |

- Without an original QHY8, use the regular "QHY CCD" driver. It is updated with INDI; this one stays at the
  2.2.6.1 version until someone updates it.
- The QHY8L, QHY8PRO and QHY8M are different cameras and do not get the QHY8 fixes. Do not enable the QHY8 abort
  code for them without testing: their firmware may expect a different stop command.
- The QHY focuser (QFocuser) has its own driver in the regular `indi-qhy` package. It can be used alongside
  this one.

## Do not run both QHY drivers at once

INDI drivers do not claim a camera when it is plugged in. A driver only sees cameras while it is running, and
Ekos only starts the drivers in the active profile. Both QHY drivers list every QHY camera, and the QHY SDK
opens every QHY camera when it scans, which could disturb an exposure. So never put both in one profile.
"Orion SSAG" also starts the regular QHY driver.

The firmware rule applies whichever driver is used. It only affects the original QHY8.

## INDI Web Manager (optional)

INDI Web Manager starts and stops INDI drivers from a browser. It is useful when KStars runs on another computer.
If KStars runs on the Pi itself, a Local profile in Ekos already does this.

Install INDI and this driver first. Then install the web manager in a Python virtual environment, here called
`indi-env`, because Debian 13 does not allow `sudo pip install`. Run this as your normal user:

```bash
sudo apt install python3-venv
python3 -m venv ~/indi-env
source ~/indi-env/bin/activate
pip install indiweb
indi-web -v
```

Open `http://<pi-address>:8624` in a browser. Press Ctrl+C in the terminal to stop it.

If the drivers are in `/usr/local/share/indi` instead of `/usr/share/indi`, use
`indi-web -v -x /usr/local/share/indi/`.

The `source` line is needed in every new terminal before using `indi-web` or `pip`. To make it automatic, add it
to `~/.bashrc`:

```bash
echo 'source ~/indi-env/bin/activate' >> ~/.bashrc
```

### Start at boot

The service uses the full path to `indi-web`, so it does not need the `source` line. If you needed the `-x` option
above, add it to the `ExecStart` line as well.

```bash
sudo tee /etc/systemd/system/indiwebmanager.service >/dev/null <<EOF
[Unit]
Description=INDI Web Manager
After=network.target

[Service]
User=$USER
ExecStart=$HOME/indi-env/bin/indi-web -v
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now indiwebmanager
```

Check it with `systemctl status indiwebmanager`. To update the web manager later:

```bash
~/indi-env/bin/pip install --upgrade indiweb
sudo systemctl restart indiwebmanager
```

### Use it with this driver

- In the web manager profile, select only **QHY8 CCD (original)**, not "QHY CCD" as well.
- In Ekos, set the profile to Remote, enter the address of the Pi (`localhost` if KStars runs there) and tick
  INDI Web Manager.
- Do not start a Local Ekos profile while the web manager is running drivers. Two INDI servers would compete for
  the cameras.
- The web page has no login. Use it on your own network only.

## What works on the QHY8

- Gain (0-63) and offset (0-255)
- USB speed: 0 is slow readout with amp glow mitigation, 1 is fast readout without it
- Binning 1x1, 2x2 and 4x4. Binned images are mono and carry no Bayer pattern.
- Subframes and the overscan option
- No live streaming. Use 4x4 binning with short exposures instead.

## Gain and offset in Ekos

Ekos sends the gain and offset from its Capture tab before every exposure, and overwrites what is set in the
INDI Control Panel. If both are 0 there, every image is taken with gain 0 and offset 0. Set them in the Capture
tab, or step below 0 until the field shows `--` to use the values from the INDI Control Panel. Jobs already in
the sequence queue keep the values they were added with.

## Stopping an exposure

The QHY SDK does not send a stop command to this camera, although it reports success. This driver therefore
sends the stop command itself and discards the partial image, which takes a little longer than a normal
download. A new exposure requested in the meantime starts automatically afterwards.

Reported working with a real QHY8. If it causes trouble with yours, turn it off by starting KStars from a
terminal:

```bash
QHY8_ENABLE_ABORT=0 kstars
```

The stop button in Ekos then only stops KStars from waiting, and the driver refuses a new exposure until the
camera has finished the old one.

## Files

- `qhy_ccd*.cpp/.h`, `qhy_cooling_power.h`: driver source (LGPL 2.1+, from `indi-3rdparty/indi-qhy`)
- `v2QHY8.HEX`: camera firmware, not covered by the LGPL; see [Licence](#licence)
- `86-qhy8s.rules`: loads that firmware instead of the stock `QHY8.HEX`

## Licence

The driver is licensed under the GNU Lesser General Public License, version 2.1 or later; see [LICENSE](LICENSE).
It is a modified version (December 2026) of the QHY driver from INDI, which is copyright Jasem Mutlaq,
Zhirong Li, Peter Polakovic and others. Most files in `cmake_modules` have their own
licence, given at the top of the file.

**Firmware:** `v2QHY8.HEX` is not part of the driver code and is not covered by the LGPL. It was shared by JCASTRO
on the INDI forum, without a licence that we know of. The rights are presumed to belong to the camera maker,
QHYCCD. It is included only so that original QHY8 cameras keep working. If you hold the rights and want it removed,
please open an issue.
