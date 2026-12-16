# GreyOut Website + Sign-In Portal + Real Web App

Everything in `greyout_website/` is self-contained and ready to run locally or deploy to Firebase Hosting, Vercel, or Netlify.

## Structure
- `index.html`, `styles.css`, `app.js` — SEO-ready GreyOut website with boot intro, Neo-Brutalist theme, CRT scanlines, 8-bit chiptune SFX, handheld realm previewer, and playable **Zero-Log Defender** retro game.
- `auth.html`, `auth.js` — GreyOut Sign-In / Sign-Up / Google Auth portal connected to Firebase (`database3-363d2`) that persists the session on the same origin and redirects directly into `/webapp/`.
- `webapp/` — Compiled release build of the real GreyOut Flutter Web App (`flutter build web --release --base-href=/webapp/`), supporting iOS Safari, macOS, Windows, and Android browsers.
- `server.js` — Zero-dependency HTTP server so auth session sharing between `/auth.html` and `/webapp/` works locally.
- `GreyOut-v1.0.0.apk` — Android release APK download.

## Run Locally
```bash
cd greyout_website
node server.js
```
Open:
- Website: `http://localhost:8080/`
- Sign In / Sign Up Portal: `http://localhost:8080/auth.html`
- Direct Web App: `http://localhost:8080/webapp/`
