# Docker

## Requirements

- Start Docker at boot so agents can run project tests against databases in containers.
- Report a daemon that stays down through a Hyprland notification, after login if
  it failed earlier.
- Don't prune automatically. It would also delete stopped containers that are still wanted.

## Access

Agents reach Docker through the `docker` group, which gives them root-equivalent
access. After enabling Docker for the first time, reboot. Logging out isn't
enough, because lingering keeps the user's systemd manager, and every agent it
started, running without the new group.

## Validation

Run this from an agent:

```sh
docker run --rm hello-world && docker image rm hello-world
```
