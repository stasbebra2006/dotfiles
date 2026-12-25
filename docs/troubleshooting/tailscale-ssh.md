# Linux (Arch) & Tailscale: SSH access

**Platform / Scope:** Arch Linux desktop host (`stasbebra2006`) accessed over Tailscale from macOS; Linux-only `~/.ssh/config` managed by chezmoi (`private_dot_ssh/private_config`, ignored on non-Linux in `.chezmoiignore`).

## Evidence on 2026-11-02

Arch Linux desktop `stasbebra2006`, Tailscale address `100.116.211.37`.
The installed CLI is `1.104.4`; the running daemon is `1.104.2`.

SSH connections were reported refused. Tailscale was online with no health
warnings, and `tailscale ping stanislavs-macbook-air` reached the MacBook
directly in 26 ms. However, both SSH servers were off:

- `sshd.service` was inactive and disabled; no host TCP listener used port 22.
- `tailscale debug prefs` reported `RunSSH: false` and `ShieldsUp: false`.

An active Tailscale connection alone does not provide an SSH server.

`tailscaled.service` is enabled at boot; its enablement symlink dates to
2026-07-13, and the current daemon started automatically on 2026-10-28.
Tailscale SSH is a separate saved preference. Retained journal entries beginning
2026-08-08 contain no earlier `RunSSH`/`EditPrefs` change; this does not establish
whether SSH was never enabled or was disabled before the retained history.

## Change and verification

Enabled Tailscale's built-in SSH server:

```sh
pkexec /usr/bin/tailscale set --ssh
```

Readback reported `RunSSH: true`, `ShieldsUp: false`, and `WantRunning: true`;
the daemon stayed active with no reported health warnings. Its received SSH
policy includes the MacBook's Tailscale addresses and permits existing local
users through delegated authorization. No tailnet policy was changed.
The saved SSH preference should load with the boot-enabled daemon on subsequent
boots; a reboot was not performed for verification.

Connect from another Tailscale device with:

```sh
ssh stasbebra2006@100.116.211.37
```

Follow any browser verification requested by the tailnet's check-mode policy.
The user confirmed successful SSH login from the MacBook after this change,
verifying the connection end to end. At 22:58:04 CET, the daemon also logged
`SSH login` and `access granted` for local user `stasbebra2006` from the MacBook
at `100.94.89.60`, followed by starting its Zsh login shell.

Tailscale handles port 22 inside its network stack for incoming tailnet traffic,
so a host `ss` listener is not the verification criterion for this mode.
OpenSSH remains inactive; Tailscale SSH does not enable LAN SSH access.
The CLI/daemon version mismatch was observed, but was not the cause of both
SSH servers being disabled and was not changed during this fix.

## Undo

```sh
pkexec /usr/bin/tailscale set --ssh=false
```

These are repository-only notes; chezmoi does not apply the Tailscale preference.

## Server password prompt on 2026-11-06

On the Arch desktop, `ssh stasbebra2006-server` asked for a password instead
of displaying Tailscale's browser verification link. The short hostname resolved
to LAN address `192.168.1.42`; `ss` confirmed the waiting SSH connection used
that address. `tailscale ssh stasbebra2006@stasbebra2006-server` instead reached
Tailscale SSH and displayed the expected check-mode link.

Imported the existing local SSH config into chezmoi and changed only its server
destination, preserving the original short command:

```sshconfig
Host stasbebra2006-server
    HostName 100.83.249.55
```

The source is `private_dot_ssh/private_config` (scoped to Linux in
`.chezmoiignore` so macOS retains its own unmanaged `~/.ssh/config`). On
2026-12-20, synced the live Linux `Host phone` (`100.81.30.113:8022`, `u0_a360`,
`~/.ssh/id_ed25519`) entry into `private_dot_ssh/private_config` as well.
Applied only `~/.ssh/config`.
`ssh -G stasbebra2006-server` confirmed the Tailscale destination, and a bounded
`ssh -o BatchMode=yes stasbebra2006-server true` displayed the web authentication
link. Browser approval and a completed login were not tested. Scoped chezmoi
status and diff were empty after applying.

To undo this destination override, restore `HostName stasbebra2006-server` in
the source and run `chezmoi apply ~/.ssh/config`.

## Reference

[Tailscale SSH documentation](https://tailscale.com/docs/features/tailscale-ssh)
describes enabling the server, tailnet policy, check mode, and port interception.
