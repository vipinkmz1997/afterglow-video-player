"use strict";
const REPO = "vipinkmz1997/afterglow-video-player";
const $ = (id) => document.getElementById(id);
const film = $("film"), line = $("timeline"), peek = $("peek");
const LENGTH = 40;
const CHAPTERS = [[0, "Dusk"], [9, "Northern lights"], [24, "First light"], [34, "Morning"]];
// One accent for each quarter second of the film, picked the way the app picks them.
const ACCENTS = "f96c6ce09b85dd9888dd9988dd9988df9886e09885df9886de9987de9887dd9788dd9788dd9688dd9788dd9688dc9689dc9589db958adb958ada938bd59099d5909ad5909cd4919ed590a0d491a2d392a4d392a7d392abd392afd293afd293b3d194b6d194bbd095bed392bbd392bbbe8fd6bd90d5b58dd8b38cd9b08bdab18bdab28dd8ac8bdaa98adba98adbaf8cd9a88cd9a88cd9a58adba58cd9a38adba28dd8a08dd8a08dd89d8fd69a8fd69d8ed78e96d78e9bd78e9dd78ca3d98ca9d98baeda8bb1da8ab5db8abadb89bedc8ac0db89c4dc88c7dd88c9dd80e3e582dce382e0e382e2e383e0e282e1e382dfe382dee382dee382dee383dae283dce283dce283d9e284d8e184d7e185d8e085d7e086d4df87cfde89cadc89c8dc8bc4da8bc1da8eb9d78fb5d691aed491abd493a5d28e9bd78f9ad68d98d88d98d88d97d88b94da8b95da8d96d88c96d98c96d98c96d98c96d98d95d88c96d98c95d98d95d88d95d88d95d88d96d88c96d98c97d98c99d98c9ad98b99da8a9bdb8a9ddb8a9ddb889ddd889edd879ede87a1de87a1de86a1df87a2de85a4e085a4e084a4e184a4e185a5e083a6e284a6e183a7e282a7e383a7e282a7e382a8e383a9e281a9e483a9e281aae480a9e581abe480abe581abe481abe47fa9e676acef6ccaf9".match(/.{6}/g);
const ICONS = {
  play: "M240,128a15.74,15.74,0,0,1-7.6,13.51L88.32,229.65a16,16,0,0,1-16.2.3A15.86,15.86,0,0,1,64,216.13V39.87a15.86,15.86,0,0,1,8.12-13.82,16,16,0,0,1,16.2.3L232.4,114.49A15.74,15.74,0,0,1,240,128Z",
  pause: "M216,48V208a16,16,0,0,1-16,16H160a16,16,0,0,1-16-16V48a16,16,0,0,1,16-16h40A16,16,0,0,1,216,48ZM96,32H56A16,16,0,0,0,40,48V208a16,16,0,0,0,16,16H96a16,16,0,0,0,16-16V48A16,16,0,0,0,96,32Z",
  on: "M160,32.25V223.69a8.29,8.29,0,0,1-3.91,7.18,8,8,0,0,1-9-.56l-65.57-51A4,4,0,0,1,80,176.16V79.84a4,4,0,0,1,1.55-3.15l65.57-51a8,8,0,0,1,10,.16A8.27,8.27,0,0,1,160,32.25ZM60,80H32A16,16,0,0,0,16,96v64a16,16,0,0,0,16,16H60a4,4,0,0,0,4-4V84A4,4,0,0,0,60,80Zm126.77,20.84a8,8,0,0,0-.72,11.3,24,24,0,0,1,0,31.72,8,8,0,1,0,12,10.58,40,40,0,0,0,0-52.88A8,8,0,0,0,186.74,100.84Zm40.89-26.17a8,8,0,1,0-11.92,10.66,64,64,0,0,1,0,85.34,8,8,0,1,0,11.92,10.66,80,80,0,0,0,0-106.66Z",
  off: "M245.66,146.34a8,8,0,0,1-11.32,11.32L216,139.31l-18.34,18.35a8,8,0,0,1-11.32-11.32L204.69,128l-18.35-18.34a8,8,0,0,1,11.32-11.32L216,116.69l18.34-18.35a8,8,0,0,1,11.32,11.32L227.31,128ZM60,80H32A16,16,0,0,0,16,96v64a16,16,0,0,0,16,16H60a4,4,0,0,0,4-4V84A4,4,0,0,0,60,80Zm97.15-54.15a8,8,0,0,0-10-.16l-65.57,51A4,4,0,0,0,80,79.84v96.32a4,4,0,0,0,1.55,3.15l65.57,51a8,8,0,0,0,9,.56,8.29,8.29,0,0,0,3.91-7.18V32.25A8.27,8.27,0,0,0,157.12,25.85Z",
};

// ---- The room takes its light from the current frame
const room = $("room").getContext("2d");
let accent = "";
function light() {
  if (film.readyState >= 2) room.drawImage(film, 0, 0, 64, 36);
  const a = "#" + ACCENTS[Math.min(ACCENTS.length - 1, Math.floor(film.currentTime / LENGTH * ACCENTS.length))];
  if (a !== accent) document.documentElement.style.setProperty("--accent", accent = a);
}
const still = new Image();
still.onload = () => { if (film.readyState < 2) room.drawImage(still, 0, 0, 64, 36); };
still.src = "media/poster.jpg";

// ---- Timeline
const clock = (t) => Math.floor(t / 60) + ":" + String(Math.floor(t % 60)).padStart(2, "0");
const chapter = (t) => CHAPTERS.filter((c) => c[0] <= t).pop()[1];
for (const [t] of CHAPTERS.slice(1)) {
  const i = document.createElement("i");
  i.style.left = t / LENGTH * 100 + "%";
  $("ticks").append(i);
}
let second = -1;
function draw() {
  const at = Math.min(1, film.currentTime / LENGTH) * 100;
  $("played").style.clipPath = `inset(0 ${100 - at}% 0 0)`;
  $("head").style.left = at + "%";
  const s = Math.floor(film.currentTime);
  if (s !== second) {
    second = s;
    line.setAttribute("aria-valuenow", s);
    line.setAttribute("aria-valuetext", clock(s) + ", " + chapter(s));
  }
}
let last = 0;
function tick(now) {
  if (film.paused) return;
  draw();
  if (now - last > 60) { last = now; light(); }
  requestAnimationFrame(tick);
}
film.addEventListener("play", () => requestAnimationFrame(tick));
for (const e of ["seeked", "loadeddata", "pause"]) film.addEventListener(e, () => { draw(); light(); });

function seek(t) { film.currentTime = Math.max(0, Math.min(LENGTH - .1, t)); draw(); }
function preview(e) {
  const r = line.getBoundingClientRect(), f = Math.max(0, Math.min(1, (e.clientX - r.left) / r.width)), t = Math.min(LENGTH - .01, f * LENGTH);
  const n = Math.min(79, Math.floor(t * 2)), w = peek.offsetWidth;
  peek.style.transform = `translateX(${Math.max(0, Math.min(r.width - w, f * r.width - w / 2))}px)`;
  peek.children[0].style.backgroundPosition = `${n % 10 / 9 * 100}% ${Math.floor(n / 10) / 7 * 100}%`;
  peek.querySelector("b").textContent = clock(t);
  peek.querySelector("em").textContent = chapter(t);
  return t;
}
let dragging = false;
line.addEventListener("pointerdown", (e) => { dragging = true; line.setPointerCapture(e.pointerId); line.classList.add("on"); seek(preview(e)); });
line.addEventListener("pointermove", (e) => { line.classList.add("on"); const t = preview(e); if (dragging) seek(t); });
for (const n of ["pointerup", "pointercancel"]) line.addEventListener(n, (e) => { dragging = false; if (e.pointerType !== "mouse") line.classList.remove("on"); });
line.addEventListener("pointerleave", () => { if (!dragging) line.classList.remove("on"); });
line.addEventListener("keydown", (e) => {
  const to = { ArrowLeft: film.currentTime - 2, ArrowDown: film.currentTime - 2, ArrowRight: film.currentTime + 2, ArrowUp: film.currentTime + 2, Home: 0, End: LENGTH }[e.key];
  if (to !== undefined) { e.preventDefault(); seek(to); }
  else if (e.key === " ") { e.preventDefault(); toggle(); }
});

// ---- Buttons
const icon = (b, name, label) => { b.querySelector("path").setAttribute("d", ICONS[name]); b.setAttribute("aria-label", label); };
const toggle = () => film.paused ? film.play().catch(() => {}) : film.pause();
const showPlay = () => icon($("play"), film.paused ? "play" : "pause", film.paused ? "Play" : "Pause");
const showSound = () => icon($("sound"), film.muted ? "off" : "on", film.muted ? "Turn sound on" : "Turn sound off");
film.addEventListener("play", showPlay);
film.addEventListener("pause", showPlay);
film.addEventListener("volumechange", showSound);
film.addEventListener("click", toggle);
$("play").addEventListener("click", toggle);
$("sound").addEventListener("click", () => { film.muted = !film.muted; if (!film.muted && film.paused) toggle(); });
showPlay(); showSound(); draw(); light();
if (!matchMedia("(prefers-reduced-motion: reduce)").matches) film.play().catch(() => {});

// ---- Newest version: the plain link already follows the latest release. This adds the
// version and size, and copes with a release whose installer has a different file name.
fetch(`https://api.github.com/repos/${REPO}/releases/latest`).then((r) => r.ok ? r.json() : null).then((r) => {
  const exe = r && r.assets.find((a) => a.name.toLowerCase().endsWith(".exe"));
  if (!exe) return;
  for (const a of document.querySelectorAll("[data-download]")) a.href = exe.browser_download_url;
  $("version").textContent = `Version ${r.tag_name.replace(/^v/, "")}, ${Math.round(exe.size / 1e6)} MB`;
}).catch(() => {});
