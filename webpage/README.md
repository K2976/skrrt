# Skrrt website

Plain HTML, CSS and two small scripts. No framework, no packages, no build step.

## See it on your Mac

```
cd webpage
python3 -m http.server 8000
```

Then open http://localhost:8000. The download buttons only work after the site is on Vercel.

## Put it online

In Vercel, import the repository and set **Root Directory** to `webpage`. There is nothing to build.
On Netlify, `vercel.json` is ignored. Add a `_redirects` file with the same two links instead.

## Change the links

| What | Where |
|---|---|
| DMG download | `/download` in `vercel.json` |
| Mac App Store | `/app-store` in `vercel.json` |
| GitHub address | Search for `K2976/skrrt` in the HTML files and `vercel.json` |
| Site address for link previews | Search for `skrrt.example` in `index.html` |

The DMG link always points to the newest GitHub release, as long as each release has a file named `Skrrt.dmg`.

## Before launch

1. `node check.mjs --launch` passes. It fails while a placeholder is left.
2. If the app has an App Store listing, use Apple's official badge for the two links. If not, delete:
   - the two links marked `APP STORE` in `index.html`
   - the sentence marked `APP STORE` in `privacy.html`
   - the `/app-store` block in `vercel.json`
3. The DMG is signed and notarized, and `/download` really downloads it.
4. The app does what the page says. Check these against `docs/TEST_RESULTS.md`:
   - An app on VPN gets no internet when the VPN is off.
   - Chrome, Slack, WhatsApp and Steam work with their rules, since the demo names them.
   - The install and removal steps match what macOS really shows.
5. The privacy page names the service used to look up the IP address.

## Design choices

- **Tyre mark:** the name is the sound of a fast turn. All movement comes from that idea.
- **Reduce Motion:** visitors who turn it on see the finished picture, with no movement.
- **No outside requests:** the font is stored here, so the page matches the promise of no tracking.
- **Links are redirects:** one file to edit, and `/download` can be shared and never changes.

The font is Anybody, under the SIL Open Font License (`assets/OFL.txt`).
