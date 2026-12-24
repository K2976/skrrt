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
| Route check with Proton VPN on: a connection tied to Wi-Fi shows the normal address, IPv4 and IPv6 | Pass, 4 of 4 runs |
| Route check with Proton VPN on: a connection tied to the tunnel shows the VPN's address, IPv4 | Pass, 4 of 4 runs |
| Route check with Proton VPN on: IPv6 tied to the tunnel | No connection. This tunnel has no IPv6 |
| Route check with Proton VPN's kill switch on: a connection tied to Wi-Fi | **Goes through the VPN**, in every run. A plain socket tied to Wi-Fi does the same |
| Route check with Proton VPN's kill switch on: a connection tied to the tunnel, IPv4 | Works in 5 of 6 runs. One run had no connection while other checks ran at the same time. Cause unknown |
| Skrrt notices that macOS forced a connection through the tunnel | Pass with the kill switch on, and no false alarm with it off |
| Extension installs, turns on, turns off, survives a restart | Not tested |
| "Turn everything off" with a running extension | Not tested |
| UDP is really left alone by the extension | Not tested |
| Log names Safari, Chrome, WhatsApp and both probes | Not tested |
| FaceTime, AirDrop, iPhone Mirroring, WhatsApp calls and the VPN still work | Not tested |

## Stage 5: Screens (started early, because they need no extension)

Checked on pictures drawn from the real views, in light and dark mode. The network addresses in them were made up.

| Test | Result |
|---|---|
| Main window: not installed, waiting, off, on and error states | Pass |
| Warnings: kill switch, app needs a restart, damaged rules, lost rules, extension is off | Pass |
| No search results, several apps selected, first run, settings | Pass |
| The list finds the apps on this Mac, including Safari | Pass |
| A sandboxed program can read the app list and signatures | Pass |
| Kill switch warning appears and goes away by itself, with a simulated kill switch | Pass, within 5 seconds each way |
| Kill switch warning stays away with Proton VPN on and its kill switch off | Pass |
| Kill switch warning appears in the window with Proton VPN's real kill switch | Pass |
| The same warning appears in the menu bar | Not tested |
| The window warning is gone after the real kill switch is turned off, and the normal address is back | Pass. Not confirmed that it happened without pressing Refresh |
| The menu bar warning goes away when the real kill switch is turned off | Not tested |
| Rules for real apps without the extension: WhatsApp on Block, Brave on VPN | No effect, as expected. WhatsApp still sends. The window says that rules do nothing |
| The check that sends no packets notices Proton VPN's real kill switch | Not tested. The window warning can also come from the address check |
| Clicking through the app by hand, menu bar, open at login, uninstall | Not tested |
| VoiceOver, keyboard only, larger text, Reduce Motion | Not tested |

Known gap: Safari shows in the list, but its network process is still treated as an Apple service. A rule for Safari will not work until stage 3 settles this.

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
