# T3 Code

## Requirements

- Run the T3 Code server from boot, before anyone logs in, for as long as the PC is on.
- Use the existing data in `~/.t3` and port 3773 on all network interfaces.
- Give agents the same command-line environment as a login shell.
- Report a server that stays down through a Hyprland notification, after login if
  it failed earlier.
- Keep pairing codes out of the journal.
- Never restart the server during a rebuild, because the rebuild may come from one of its agents.

## First setup

Only one server can use `~/.t3`. The desktop app must connect to the service as a
client instead of starting its own server. Follow this order: once the service
runs, a desktop app that still has its own server shows an error and quits.

1. Let running agents finish.
2. In a terminal outside T3 Code, run `sudo nixos-rebuild boot --flake /etc/nixos#nixos`.
   Don't use `switch`, which would start the service while the desktop app uses the data.
3. In the desktop app's connection settings, turn off **Local environment**. This
   stops its server and all its agents.
4. Reboot and log in.
5. Run `t3 pair --base-dir ~/.t3` in a terminal. Without the option, a linked
   Git worktree looks for a server in its own `.t3` folder.
6. In the desktop app, choose **Add environment** and enter `http://127.0.0.1:3773`
   and the pairing code.

If the service already runs and the desktop app shows an error and quits, turn off
**Local environment** while the app is closed. In `~/.t3/userdata/desktop-settings.json`,
add `"localEnvironmentEnabled": false` to the existing object and keep the rest. If
the file is missing or empty, write `{"localEnvironmentEnabled": false}`. The app
treats a missing key or invalid JSON as on. The service doesn't read this file, so it
and its agents keep running. Then open the app and continue with step 5.

Don't run `t3 up` or `t3 service install`. They install a second service for the same data.

## Updates

After a rebuild, the old version keeps running until the next boot or restart.
Restarting stops all running agents.

```sh
systemctl --user restart t3code
```

A server started at boot has no access to the desktop. Restart it after login if
agents need to open windows or control Hyprland.

## Failure alert

The server restarts by itself after a crash. The alert means it gave up, either
after five failed starts within five minutes or because another server uses `~/.t3`
(exit 78). For exit 78, let agents in the desktop app finish, because the next step
stops them. Turn off **Local environment** in the app. Then retry:

```sh
systemctl --user reset-failed t3code && systemctl --user restart t3code
```

For other failures, read the errors first with `journalctl --user -u t3code`.

## Validation

After a cold boot, open `http://<PC address>:3773` from another device before
logging in. After login, check the service and that Local environment is off.

```sh
systemctl --user status t3code
```
