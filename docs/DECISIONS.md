# Decisions

## Bundle ID is io.github.k2976.Skrrt
- **What:** the app's ID starts with `io.github`. The extension and probes will add to it.
- **Why:** it is the usual form for a project hosted on GitHub, and it is hard to change after release.
- **Other option:** a domain name of our own.

## Minimum macOS is set once, for the whole project
- **What:** `MACOSX_DEPLOYMENT_TARGET` is 13.0 at project level, not per target.
- **Why:** every new target gets it by itself, so no target can be forgotten.
- **Other option:** set it in each target.

## Ask the kernel for the route instead of reading interface lists
- **What:** to find the VPN, we ask which interface the kernel would use for one address in each half of IPv4, and one in IPv6. No packets are sent.
- **Why:** idle `utun` interfaces always hold scoped IPv6 default routes, so a list of interfaces or routes can wrongly say "VPN on". This also covers VPNs that use two half routes.
- **Other option:** read the full routing table and filter it ourselves.

## App and extension talk through provider messages
- **What:** the app uses the messages of the Network Extension framework, not its own XPC service.
- **Why:** macOS only lets the app that contains the extension send them, so there is less to secure.
- **Other option:** XPC with our own check of the caller's code signature.

## VPN software is recognised by its entitlement
- **What:** a program signed with a packet tunnel entitlement is never touched.
- **Why:** it works for VPN apps we have never heard of, and a program without a real signature cannot claim it.
- **Limit:** VPN apps that do not use Apple's framework need another way. OpenVPN Connect must be checked.
- **Other option:** a list of known VPN apps.

## The VPN port exception applies only to apps on Normal
- **What:** UDP ports 500 and 4500 are left alone for apps on Normal, but not for apps on VPN or Block.
- **Why:** otherwise an app on VPN could reach the internet through Wi-Fi by using those ports while the VPN is off.
- **Other option:** leave those ports alone for every app.

## Helpers follow the app folder they are in
- **What:** a helper uses the rule of the outermost app around it, even if someone else signed the helper.
- **Why:** a rule must cover the whole app. Being inside an app can only add the user's rule, never remove it.
- **Other option:** match the start of the bundle ID. That would also match unrelated apps, and our own probes.

## Release builds run on Intel and Apple silicon
- **What:** release builds must use `-destination 'generic/platform=macOS'`.
- **Why:** macOS 13 also runs on Intel Macs. Without that option, `xcodebuild` builds only for the chip of the Mac it runs on.
- **Other option:** support Apple silicon only.

## Bright paint with black text for the look
- **What:** one marigold color with black tire marks, the same in light and dark mode. Everything else uses standard macOS controls.
- **Why:** black on this color is always easy to read, and standard controls work with VoiceOver and the keyboard.
- **Other option:** custom controls for the three choices.

## The app never shows a rule that is not saved
- **What:** a choice changes on screen only after the rules file is written.
- **Why:** if saving fails, the user must not believe that an app is protected.
- **Other option:** change it at once and show an error later.

## Find Wi-Fi and Ethernet by interface type
- **What:** the physical interface is the first Wi-Fi, Ethernet or cellular interface that macOS lists.
- **Why:** a path monitor told to avoid tunnels still lists the tunnel, and lists it first. In a test with a VPN on, that made the VPN look like the normal connection.
- **Other option:** choose by name, such as `en0`. Names differ between Macs.

## Check which way a connection really went
- **What:** after connecting, Skrrt asks the connection itself if it runs through a tunnel. It does not trust the interface that it asked for.
- **Why:** with Proton VPN's kill switch on, macOS sends connections tied to Wi-Fi through the tunnel without an error. Without this check, Skrrt would show the VPN's address as the normal one.
- **Limit:** Skrrt can only warn about this. Getting around it would need firewall rules, which this project does not use.
- **Other option:** compare the two addresses. That fails when one of the checks gets no answer.

## A VPN's kill switch may take Normal apps into the VPN
- **What:** if a VPN's own kill switch forces Normal apps into the VPN, Skrrt lets their connections through and does not close them. A warning shows in the main window and the menu bar, and goes away by itself when the problem is gone.
- **Why:** Normal is the default, so closing those connections would take most apps offline. The user's real address is not exposed, because the traffic stays inside the VPN.
- **How:** while a VPN is on, Skrrt asks the kernel every 5 seconds where a connection tied to Wi-Fi or Ethernet would go. This sends no packets.
- **Limit:** during that time, Normal does not mean "never the VPN". The warning says so.
- **Other option:** close the connections of Normal apps until the kill switch is off.
