# Design

This is the plan. Parts that are built and tested are listed in `TEST_RESULTS.md`.

An app opens a connection. Our extension sees it, checks the rule for that app, and does one of four things. It decides once per connection, not per packet.

| Rule | VPN is on | VPN is off or changing |
|---|---|---|
| VPN | Carry it through the tunnel only | Close it |
| Normal | Carry it out through Wi-Fi or Ethernet | Leave it alone if off, carry it if changing |
| Block | Close it | Close it |
| Never-touch list | Leave it alone | Leave it alone |

## Parts

- **Skrrt**: the SwiftUI app. It shows apps, rules and status.
- **SkrrtExtension**: a system extension that sees new TCP and UDP connections.
- **Shared**: code that both the app and the extension need: finding the VPN and checking an IP address.
- **SkrrtCore**: a Swift package with the rules and decisions. It does no networking, so every decision can be unit tested.
- **Probes**: two small test apps that show which IP address they get. They are never shipped.

## How to turn Skrrt off

**In the app:** press "Turn everything off". It stops the extension and disables it, so all apps go back to the usual macOS route.

**If the app is broken, on macOS 15 or later:**

1. Open System Settings > General > Login Items & Extensions.
2. Scroll down to Network Extensions and click the info button.
3. Turn off Skrrt.

**If the app is broken, on macOS 13 or 14:**

1. Open System Settings > Network > VPN & Filters.
2. Under Filters & Proxies, select Skrrt and remove it.

On any version you can also move Skrrt from Applications to the Trash. macOS then offers to remove its extension.
