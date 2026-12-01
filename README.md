# Windows RDP Server Check

A small, read-only PowerShell script that tells you in 5 seconds whether a Windows RDP server or VPS is set up sensibly: hardware, free disk, virtualization support for Android emulators, RDP security settings and Windows Update status.

It changes nothing on the server. It only reads settings and prints them.

## What it checks

| Area | What you see | Warns when |
|---|---|---|
| System | Windows version, CPU, cores/threads, RAM | Less than 1 GB RAM free |
| Disks | Free and total space per drive | Less than 5 GB free |
| Virtualization | Hypervisor present, VT-x/AMD-V exposed | VT-x/AMD-V is off (emulators will not run well). Behind a hypervisor Windows hides this flag, so the script says "unknown" instead of guessing |
| Remote Desktop | RDP on/off, port, Network Level Authentication | NLA is off |
| Firewall | Enabled RDP rules | RDP is open to any IP |
| Updates | Windows Update service, last installed update | Service disabled, or no update in 45 days |

## How to run

1. Log in to your server over Remote Desktop.
2. Download `Check-RdpServer.ps1` from this repository.
3. Open PowerShell in the download folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\Check-RdpServer.ps1
```

Some checks (firewall rules, registry) show more detail when PowerShell runs as Administrator. On plans without admin access the script still runs and skips what it cannot read.

## Example output

```
=== System ===
       Windows                      Microsoft Windows Server 2022 Datacenter
       CPU                          Intel(R) Xeon(R) CPU E5-2680 v4 @ 2.40GHz
       Cores / threads              4 / 8
[OK]   RAM total / free (GB)        16 / 9.4

=== Remote Desktop ===
[OK]   RDP enabled                  True
       RDP port                     3389
[OK]   Network Level Auth (NLA)     True
[WARN] RDP open to any IP           True
       Tip: limit RDP to your own IP in Windows Defender Firewall if you always connect from one place.
```

## What to do with a warning

- **No nested virtualization:** Android emulators need it. Ask your host, or use a [dedicated server](https://rdpextra.com/dedicated-server/) where you get the hardware directly.
- **NLA off:** turn it on in *System Properties → Remote → Allow connections only from computers running Remote Desktop with Network Level Authentication*.
- **RDP open to any IP:** if you always connect from the same place, add your IP to the Remote Desktop firewall rule's *Scope* tab.
- **Old updates:** run Windows Update and restart.

## About

Maintained by the team at [RDPextra](https://rdpextra.com/), a hosting provider for Windows RDP, VPS and dedicated servers since 2019. We use this script on support tickets to spot common setup problems quickly. Need a server to try it on? See our [private RDP](https://rdpextra.com/private-rdp/) plans in 13 locations.

Issues and pull requests are welcome.

## License

MIT
