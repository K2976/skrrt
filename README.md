# Skrrt

A free, open source Mac app that decides which of your apps use your VPN.

**Status: early development. It does not control any traffic yet.**

Skrrt is not a VPN. It is meant to sit beside the VPN app you already use and give each Mac app one choice:

| Choice | Meaning |
|---|---|
| VPN | Uses only the VPN. If the VPN is off, the app gets no internet. |
| Normal | Uses normal Wi-Fi or Ethernet, never the VPN. This is the default. |
| Block | No connections at all. |

## Known limits

- DNS lookups go through a shared macOS service. Normal apps may use the VPN's DNS, and a blocked VPN app may still reveal site names.
- If your VPN app has its own kill switch turned on, Normal apps will use the VPN too, or lose internet.

## Privacy

No sign-up, no analytics, no tracking, no ads.

## Build

You need macOS 13 or later to run Skrrt, and Xcode 27 or later to build it.

1. Open `Skrrt.xcodeproj`.
2. Choose your own team under Signing & Capabilities.
3. Build and run.

## License

MIT. See [LICENSE](LICENSE).
