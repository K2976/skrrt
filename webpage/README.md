# Skrrt website

Plain HTML, CSS and three small scripts. No framework, no packages, no build step.

## See it on your Mac

Double-click `index.html`. The download buttons only work after the site is on Vercel.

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
- **One font per job:** Anybody for headlines, Overpass (based on American road signs) for reading and buttons, Sedgwick Ave Display for short handwritten notes, and the Mac system font inside app windows.
- **No outside requests:** the fonts are stored here, so the page matches the promise of no tracking.
- **Links are redirects:** one file to edit, and `/download` can be shared and never changes.

## Fonts

All three are under the SIL Open Font License (`assets/OFL.txt`). They sit inside `fonts.css` as text, because Safari does not load separate font files when a page is opened from disk. To replace one, run `base64 -i NewFont.woff2` and paste the result into its `src` line.

## Logos

The Chrome, Slack, WhatsApp and Steam logos belong to their owners. They only show which app a row is about, and the footer says so.
