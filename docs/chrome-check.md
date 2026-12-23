# Quick real-browser check (5 minutes, normal Chrome)

The in-app browser used during development draws with software WebGL, so it cannot judge smoothness,
service workers or offline play. Do this once on a real machine.

1. Build and serve (from the repo root):
   - `bash tools/build_web.sh`
   - `python -m http.server 8000 --directory build/site`
2. Open http://localhost:8000/play/index.html in Chrome. Press F12, Console.
3. Smoothness: start any battle, then paste this in the Console and keep playing for 10 s:
   ```js
   (async()=>{let n=0,slow=0,last=performance.now(),t0=last;await new Promise(r=>{(function f(t){n++;if(t-last>33)slow++;last=t;t-t0<10000?requestAnimationFrame(f):r()})(t0)});console.log({fps:(n/10).toFixed(1),slowFrames:slow})})()
   ```
   Good: fps >= 55 and slowFrames below about 30. Note the machine.
4. Service worker: Application tab > Service Workers should show `index.service.worker.js` activated and running.
5. Offline: play one episode with sound, then tick Network > Offline and reload; the game should open and
   that episode's narration should still play.
6. Sound: narration plays in the intro and in Listen on the first visit of an episode (a short wait for the
   ~1 MB voice pack is normal). Network tab should list `voice_manifest.json` and `voice_<episode>.pck`.
7. Report: fps number, machine, any red console errors, and whether steps 4 to 6 passed.
