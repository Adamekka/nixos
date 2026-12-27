# Hotspot

## Requirements

- Run the PC's hotspot only while the PC is connected to Cviklovi. Start it when
  Cviklovi connects at boot or reconnects later, even before desktop login.
- Stop the hotspot when the PC leaves Cviklovi. Selecting the iPhone in the
  Wi-Fi menu must work without manually stopping the hotspot first.
- Report activation and shutdown failures through Hyprland notifications.
- Use `nixos` for the Wi-Fi network name and hotspot interface name, with password `nixos123`.
- Use modern hotspot security compatible with macOS without weak-security warnings.
- Preserve the PC's normal Wi-Fi connection and share its internet connection with hotspot clients.

## Security and radio constraints

The hotspot uses WPA3-Personal with SAE authentication, RSN, AES-CCMP encryption,
and required protected management frames. It does not enable legacy WPA or TKIP.

Use at least eight password characters for compatibility with the tested Mac.
Joining failed with `nixos` and succeeded with `nixos123`.

The virtual `nixos` interface shares the Wi-Fi card with the normal client interface.
The card supports only one channel when both interfaces are active. Cviklovi
advertises both 2.4 GHz and 5 GHz. The hotspot must use the channel the PC
joins. Leaving the hotspot on a fixed channel can prevent the PC from joining
an iPhone on another channel. The configured regulatory domain is CZ.

NixOS configures the hotspot, its NetworkManager hooks, and the Hyprland
failure notification. NetworkManager provides address assignment and internet
sharing. On a fresh install, join Cviklovi and the iPhone through the Wi-Fi
menu so NetworkManager can store their passwords. The automation checks the
connected Wi-Fi name (SSID) `Cviklovi` exactly. Renaming or recreating a
saved connection has no effect as long as it joins that network.

Turning off the hotspot by hand releases its Wi-Fi interface until the next
Cviklovi connection. To start it again while still on Cviklovi, run
`sudo systemctl start nixos-hotspot`.

## Validation

Check Nix formatting and build the system before applying changes.

```sh
nixfmt --check /etc/nixos/configuration.nix
nix build /etc/nixos#nixosConfigurations.nixos.config.system.build.toplevel --no-link
```

On Cviklovi, confirm that the hotspot is active on interface `nixos` and that
the normal Wi-Fi uplink is still connected.

```sh
nmcli -f NAME,TYPE,DEVICE connection show --active
nmcli device show nixos
```

Switch to the iPhone from the Wi-Fi menu and check that `nixos` stops and the
PC has internet access. Reconnect to Cviklovi and check that `nixos` returns
on the uplink channel. Test both bands. Check that losing the uplink also
stops sharing.

Cold boot with and without Cviklovi available. Before login, the hotspot should
appear only when the PC connects to Cviklovi. Confirm that a Mac can join
without a weak-security warning and use the shared connection.
