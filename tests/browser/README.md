# Browser tests

These open the built site in Chromium and use it as a reader does. They need Node 22.

```sh
npm install
npx playwright install chromium-headless-shell
npm test
```

To use a Chromium of your own, give its path in `CHROMIUM`.
