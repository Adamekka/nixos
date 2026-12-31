# Git hooks for the Swift servers

[development.nix](../development.nix) installs what the Git hooks of the Swift server repositories
run. Commits and pushes from this PC get the same checks as on the Mac, apart from the known gaps.

## Setup

Every clone needs `lefthook install` once, because Git runs no hooks before that. Linked worktrees
use the hooks of their clone.

`user.email` in `~/.gitconfig` must be the noreply address from development.nix. That file overrides
the system-wide setting, and it's the only one VS Code sees.

## Versions

Every tool comes from nixpkgs, so updating the flake updates it. Don't pin versions here. Package a
tool in the `nur-packages` repository if the one in nixpkgs doesn't work.

A new SwiftFormat version can demand other formatting, so update this PC and the Mac together.

Swift doesn't look for libraries in the Nix store by itself. When a server starts to use another
system library, add it to `libraries` in development.nix.

## Running and stopping

Hooks and Swift only get the CPU time that games and the desktop leave over. Databases in containers
run at normal priority.

Cancelling a push or stopping an agent also ends the tests it started, but their databases can stay.
The next test run removes them if the PC hasn't restarted since and the server's shared test code
labels its databases, which older versions don't. Delete all others by hand.

## Known gaps

- Right after a flake update, the binary cache can still lack the new Swift. The rebuild then
  compiles it, which takes very long. Cancel it, restore the previous `flake.lock` and try again
  later.
- Swift in nixpkgs can be older than in the servers' Dockerfiles. Code that needs the newer version
  fails here.
- SwiftLint in nixpkgs is built without SourceKit, so it skips the few rules that need it. The Mac
  checks them.
- The check of changed Railway files needs a newer Railway CLI than nixpkgs has. Pushes that change
  those files fail here. It isn't packaged, because that check is about to be removed.
- T3 Code's memory limit for agents doesn't cover hooks and Swift. One server build needs about
  7 GB, so only several at once next to a large game could fill the memory.
- When a program kills a `swift test` that no hook started, the tests can run on until they finish.
  Stopping them would need a process that watches `swift test`, which isn't worth it.
