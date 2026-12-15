# buds-quickswitch

One keyboard shortcut to move your **Samsung Galaxy Buds** to a Linux laptop and back.

On Samsung phones, tablets and Galaxy Books the Buds switch between devices on their own (Samsung
*Auto Switch*). That only works between Samsung devices signed in to the same Samsung account, so on a
regular Linux laptop you are stuck opening Bluetooth settings every time. This script is the next best
thing: press **Super+B** and

- if the Buds are **not connected** to the laptop, it connects them, makes them the audio output and
  moves anything that is already playing to them;
- if they **are connected**, it disconnects them, so your phone can take them again.

A small notification tells you what happened.

Tested with Galaxy Buds2 on Debian 13 with GNOME and PipeWire. Other Galaxy Buds models should work the
same way, as long as their Bluetooth name contains "Buds".

## Requirements

- BlueZ (`bluetoothctl`)
- PipeWire with `pipewire-pulse`, or PulseAudio (`pactl`)
- `notify-send` for notifications (optional)
- GNOME for the automatic shortcut; on other desktops bind the script to a key yourself

## Install

Pair the Buds with your laptop first (Settings → Bluetooth), then:

```bash
git clone https://github.com/knespii/buds-quickswitch.git
cd buds-quickswitch
./install.sh
```

This copies the script to `~/.local/bin/buds-quickswitch`, remembers the address of your paired Buds in
`~/.config/buds-quickswitch/mac` and adds a GNOME shortcut **Super+B** named "Buds Quick Switch".
Your other shortcuts are left alone.

Options:

| Command | What it does |
|---|---|
| `./install.sh --binding '<Super><Alt>b'` | use a different key |
| `./install.sh --no-shortcut` | only install the script |
| `./install.sh --dry-run` | print what would change, change nothing |
| `./install.sh --uninstall` | remove the script, the shortcut and the config |

If the key is already used by another custom shortcut, the installer stops and tells you which one.

## Usage

Press the shortcut, or run `buds-quickswitch` in a terminal.

To pick specific earbuds (for example when you have two pairs), put their Bluetooth address into
`~/.config/buds-quickswitch/mac`, or run `BUDS_MAC=AA:BB:CC:DD:EE:FF buds-quickswitch`. You can find the
address with `bluetoothctl devices Paired`.

## Limitations

- This is not Samsung Auto Switch: nothing happens on its own, you press the key.
- Galaxy Buds2 can be connected to only one device at a time. If they are busy with your phone, the
  laptop may not be able to take them; the notification then asks you to disconnect them on the phone
  and press the key again. How willingly the Buds hand over depends on the model and the phone.
- The phone does not take the Buds back automatically after you disconnect them on the laptop; tap them
  in the phone's Bluetooth settings (or the Galaxy Wearable app).

## How it works

The script is plain Bash: `bluetoothctl connect`/`disconnect` for the earbuds (three tries when
connecting), then it waits for the `bluez_output.*` sink to appear, sets it as the default with
`pactl set-default-sink` and moves running streams with `pactl move-sink-input`. The shortcut is a GNOME
custom keybinding (`org.gnome.settings-daemon.plugins.media-keys`).

## License

MIT, see [LICENSE](LICENSE).
