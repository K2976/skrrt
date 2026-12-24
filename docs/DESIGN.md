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
- **SkrrtCore**: a Swift package with the rules and decisions. It does no networking, so every decision can be unit tested.
- **Probes**: two small test apps that show which IP address they get. They are never shipped.
