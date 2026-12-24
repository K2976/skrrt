# Test results

Real IP addresses are never written here.

## Stage 0: Preparation

Tested on macOS 27.3, Xcode 27.3, Apple M2.

| Test | Result |
|---|---|
| Project builds unchanged | Pass |
| Project builds after moving it to the main folder, with macOS 13.0 as the minimum (Debug and Release) | Pass |
| Local commit and push checks refuse bad input | Pass |
| App runs on macOS 13 | Not tested |

## Stage 1: An extension that changes nothing

In progress. The extension has not been signed or loaded yet.

| Test | Result |
|---|---|
| App, extension and both probes compile, Debug and Release | Pass |
| App opens and does not crash, without signing | Pass |
| Release build contains Intel and Apple silicon code | Pass |
| App runs on an Intel Mac | Not tested |
| Probes report an address over TCP and UDP, IPv4 and IPv6, by number and by name, VPN off | Pass |
| Route check says "VPN off" while idle `utun` interfaces exist, and agrees with `route get` | Pass |
| Route check with a VPN on, and with its kill switch on | Not tested |
| Extension installs, turns on, turns off, survives a restart | Not tested |
| "Turn everything off" with a running extension | Not tested |
| UDP is really left alone by the extension | Not tested |
| Log names Safari, Chrome, WhatsApp and both probes | Not tested |
| FaceTime, AirDrop, iPhone Mirroring, WhatsApp calls and the VPN still work | Not tested |

## Stage 3: Rules (started early, because it needs no extension)

| Test | Result |
|---|---|
| Unit tests for every row of the rule table, IPv6, local network, app matching and broken rule files | Pass |
| Identification of running WhatsApp and Safari from their signatures | Pass |
| Identification of Chrome's helpers on a running Chrome | Not tested |
| Proton VPN, WireGuard, Tailscale and unbraid are recognised as VPN software | Pass |
| OpenVPN Connect is recognised as VPN software | Not tested, its app could not be read |
| FaceTime, Phone, iPhone Mirroring and Finder are on the never-touch list, Mail and Safari are not | Pass |

Safari's network process on macOS 27.3 is `com.apple.WebKit.Networking`. It is signed by Apple and lies outside Safari's app folder. What a real connection reports is not known yet.
