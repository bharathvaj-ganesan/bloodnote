// Puts frames of the real app into a copy of the project: node tools/use-shots.mjs <project copy> <shots folder>
// <shots>/<name>/ with numbered PNG frames at 60 fps, or a video <shots>/<name>.mov or .mp4, covers the drawn card
// marked data-shot="<name>". <shots>/theme-<theme>.png covers that theme's card on the wall.
import { execFileSync } from "node:child_process";
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const [project, shots] = process.argv.slice(2);
const scenes = join(project, "compositions"), media = join(project, "assets/shots");
const themes = readFileSync(join(project, "assets/themes.css"), "utf8");
mkdirSync(media, { recursive: true });
let used = 0;

// Inserts `extra` before the closing tag of the <div> that starts at `at`.
function append(html, at, extra) {
  const tag = /<(\/?)div\b[^>]*>/g;
  tag.lastIndex = at;
  let depth = 0;
  for (let m; (m = tag.exec(html)); ) {
    depth += m[1] ? -1 : 1;
    if (depth === 0) return html.slice(0, m.index) + extra + html.slice(m.index);
  }
  throw new Error("unbalanced <div>");
}

// Frames in the order of their numbers, whether or not they are padded with zeros, under names ffmpeg can count.
function sequence(folder) {
  const frames = readdirSync(folder).filter((f) => /\d+\.png$/i.test(f));
  frames.sort((a, b) => Number(/(\d+)\.png$/i.exec(a)[1]) - Number(/(\d+)\.png$/i.exec(b)[1]));
  if (!frames.length) throw new Error(`${folder} has no numbered PNG frames`);
  const links = mkdtempSync(join(tmpdir(), "bloodnote-shot-"));
  frames.forEach((f, i) => symlinkSync(resolve(folder, f), join(links, `${String(i).padStart(6, "0")}.png`)));
  return links;
}

for (const file of readdirSync(scenes)) {
  const path = join(scenes, file);
  let html = readFileSync(path, "utf8");
  const seconds = Number(/const BEATS = ([\d.]+)/.exec(html)[1]) / 2;
  const name = /data-shot="([\w-]+)"/.exec(html)?.[1];
  if (name) {
    const movie = [".mov", ".mp4"].map((e) => join(shots, name + e)).find((p) => existsSync(p));
    const folder = join(shots, name);
    const links = !movie && existsSync(folder) && statSync(folder).isDirectory() ? sequence(folder) : null;
    if (movie || links) {
      const input = links ? ["-framerate", "60", "-i", join(links, "%06d.png")] : ["-i", movie];
      const probe = links ? ["-i", join(links, "000000.png")] : ["-i", movie];
      const [w, h] = execFileSync("ffprobe", ["-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0", ...probe], { encoding: "utf8" }).trim().split(",").map(Number);
      const long = links ? readdirSync(links).length / 60 : Number(execFileSync("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", movie], { encoding: "utf8" }));
      const at = html.lastIndexOf("<div", html.indexOf(`data-shot="${name}"`));
      // See-through corners get the card's own colour; the film rounds the corners again.
      const theme = /\bt-([\w-]+)/.exec(html.slice(at))[1];
      const card = new RegExp(`\\.t-${theme} \\{[^}]*--card: #(\\w{6})`).exec(themes)[1];
      // The timer in real time (over 20 s) becomes the time lapse: a held second 60, then a minute in 2.375 s.
      const lapse = name === "timer" && long > 20 ? "trim=0:61,setpts=(PTS-STARTPTS)*2.375/60,fps=60,tpad=start_mode=clone:start_duration=0.375," : "";
      // Enlarge 2x frames here, with a better filter than the browser's.
      const width = Math.max(w, 1800), height = Math.round((width * h) / w / 2) * 2;
      const filter = `color=c=0x${card}:s=${w}x${h}:r=60[c];[c][0:v]overlay=shortest=1:format=auto,${lapse}fps=60,tpad=stop_mode=clone:stop_duration=${seconds},scale=${width}:${height}:flags=lanczos${w < 1200 ? ",unsharp=5:5:0.8:5:5:0" : ""},format=yuv420p`;
      execFileSync("ffmpeg", ["-v", "error", "-y", ...input, "-filter_complex", filter, "-an", "-t", String(seconds), "-c:v", "libx264", "-crf", "12", "-g", "30", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", join(media, `${name}.mp4`)]);
      if (links) rmSync(links, { recursive: true });
      html = append(html, at, `<video id="shot-${name}" class="clip" style="z-index: 5" src="assets/shots/${name}.mp4" muted playsinline data-start="0" data-duration="${seconds}" data-track-index="0"></video>`);
      if (name === "themes") html = html.replace("</style>", "  #themes-second { display: none; }\n  </style>");
      console.log(`shot ${name}: the app (${w}x${h}, ${long.toFixed(2)} s)`);
      used++;
    } else console.log(`shot ${name}: drawn stand-in`);
  }
  if (file === "themes.html")
    for (const theme of new Set([...html.matchAll(/class="card t-([\w-]+)"/g)].map((m) => m[1]))) {
      const still = join(shots, `theme-${theme}.png`);
      if (!existsSync(still)) continue;
      copyFileSync(still, join(media, `theme-${theme}.png`));
      html = append(html, html.indexOf(`<div class="card t-${theme}"`), `<img src="assets/shots/theme-${theme}.png" alt="" style="position: absolute; inset: 0; width: 100%; height: 100%; z-index: 4" />`);
      used++;
    }
  writeFileSync(path, html);
}
console.log(`${used} from the app, the rest drawn`);
