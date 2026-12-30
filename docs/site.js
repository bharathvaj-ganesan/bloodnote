// Demonstrations, themes, film and menu. The cards run one at a time, only while
// they are on screen, and stop as soon as someone clicks or types in one.
(() => {
  "use strict";
  const { Note, esc } = window.Bloodnote;
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const still = matchMedia("(prefers-reduced-motion: reduce)");

  /* Menu */
  const menu = $(".menu"), links = $(".links");
  const setMenu = (open) => { links.classList.toggle("open", open); menu.setAttribute("aria-expanded", open); };
  menu?.addEventListener("click", () => setMenu(!links.classList.contains("open")));
  links?.addEventListener("click", (e) => { if (e.target.closest("a")) setMenu(false); });
  addEventListener("keydown", (e) => { if (e.key === "Escape" && links?.classList.contains("open")) { setMenu(false); menu.focus(); } });

  const notes = new Map();
  $$(".note").forEach((card) => { if ($(".ed", card)) notes.set(card, new Note(card)); });

  // Results are drawn by CSS, so say them aloud when a person's edit changes one.
  const say = $("#say");
  for (const note of notes.values()) {
    let t;
    note.onToggle = (on) => { if (say) say.textContent = on ? "Checked" : "Unchecked"; };
    note.onEdit = () => {
      clearTimeout(t);
      t = setTimeout(() => {
        const i = note.text.slice(0, note.caret()).split("\n").length - 1;
        const words = note.el.children[i]?.dataset.r || note.foot?.textContent || "";
        if (say && document.activeElement === note.el) say.textContent = words;
      }, 700);
    };
  }

  /* The install line */
  for (const line of $$(".line")) {
    const code = $("code", line), copy = $("button", line);
    let t;
    copy.hidden = false;
    copy.addEventListener("click", async () => {
      let done = true;
      try { await navigator.clipboard.writeText(code.textContent); }
      // Without the clipboard, select the line so that Command-C copies it.
      catch { done = false; getSelection().selectAllChildren(code); }
      copy.textContent = done ? "Copied" : "Press ⌘C";
      say.textContent = "";
      setTimeout(() => { say.textContent = done ? "Copied" : "The line is selected. Press Command-C to copy it."; }, 50);
      clearTimeout(t);
      t = setTimeout(() => { copy.textContent = "Copy"; }, 2500);
    });
  }

  /* ---------- the player ---------- */

  const STOP = Symbol("stop");
  class Run {
    constructor() { this.dead = false; this.wakers = new Set(); }
    wait(ms) {
      return new Promise((ok, no) => {
        const w = { no };
        w.t = setTimeout(() => { this.wakers.delete(w); ok(); }, ms);
        this.wakers.add(w);
      });
    }
    stop() { this.dead = true; for (const w of this.wakers) { clearTimeout(w.t); w.no(STOP); } this.wakers.clear(); }
    async type(note, text, speed = 52) {
      for (const ch of text) {
        note.set(note.text + ch, true);
        await this.wait(ch === "\n" ? speed * 4 : speed * (0.7 + Math.random() * 0.6));
      }
    }
    async key(cap, text) {
      if (text) cap.textContent = text;
      cap.classList.add("on");
      await this.wait(750);
      cap.classList.remove("on");
    }
  }

  const demos = [];
  const add = (id, play, rest) => {
    const el = document.getElementById(id);
    if (!el) return;
    const d = { el, stage: $(".stage", el) || el, play, rest, seen: false, taken: false, last: 0 };
    const take = () => { if (d.taken) return; d.taken = true; if (now?.d === d) halt(); };
    d.stage.addEventListener("focusin", take);
    d.stage.addEventListener("pointerdown", take);
    d.stage.addEventListener("wheel", (e) => { if (Math.abs(e.deltaX) > Math.abs(e.deltaY)) take(); }, { passive: true });
    d.take = take;
    demos.push(d);
  };

  let now = null, paused = false, queued = 0;
  function halt() {
    if (!now) return;
    const { d, run } = now;
    now = null;
    run.stop();
    // A person who takes over keeps a finished card, not half a word.
    d.rest?.();
    next();
  }
  function next(delay = 900) {
    clearTimeout(queued);
    if (paused || still.matches || document.hidden) return;
    queued = setTimeout(() => {
      if (now) return;
      const d = demos.filter((x) => x.seen && !x.taken).sort((a, b) => a.last - b.last)[0];
      if (!d) return;
      const run = new Run(), mine = (now = { d, run });
      d.last = performance.now();
      d.play(run).then(() => run.wait(1400), (e) => { if (e !== STOP) throw e; })
        .catch((e) => { if (e !== STOP) throw e; })
        .finally(() => { if (now === mine) { now = null; next(600); } });
    }, delay);
  }

  const watch = new IntersectionObserver((list) => {
    for (const e of list) {
      const d = demos.find((x) => x.stage === e.target);
      d.seen = e.intersectionRatio >= 0.6;
      if (!d.seen && now?.d === d) halt();
      if (e.intersectionRatio === 0 && d.taken && !d.stage.contains(document.activeElement)) { d.taken = false; d.rest?.(); }
    }
    next();
  }, { threshold: [0, 0.6] });

  document.addEventListener("visibilitychange", () => (document.hidden ? halt() : next()));
  still.addEventListener("change", () => (still.matches ? halt() : next()));

  const pause = $(".pause");
  pause?.addEventListener("click", () => {
    paused = !paused;
    pause.setAttribute("aria-pressed", paused);
    if (paused) halt(); else next(0);
  });

  /* ---------- one script per card ---------- */

  const noteIn = (id) => { const c = $(`#${id} .note`); return c && notes.get(c); };
  const typed = (id, speed) => {
    const n = noteIn(id);
    if (n) add(id, async (r) => { n.set("", true); await r.wait(500); await r.type(n, n.first, speed); await r.wait(900); n.set(n.first); }, () => n.reset());
    return n;
  };

  // Hero: types once, then changes one number so the lines below it follow.
  const hero = noteIn("hero-note");
  if (hero) {
    add("hero-note", async (r) => {
      hero.set("", true);
      await r.wait(700);
      await r.type(hero, hero.first, 46);
      await r.wait(1800);
      const swap = (t, at) => { hero.text = t; hero.render(null, at); };
      const cut = hero.first.indexOf("people: 6") + 8;
      for (const [t, w] of [["6", 700], ["", 450], ["7", 2600], ["", 450], ["6", 700]]) {
        swap(hero.first.slice(0, cut) + t + hero.first.slice(cut + 1), cut + t.length);
        await r.wait(w);
      }
      hero.set(hero.first);
      await r.wait(5000);
    }, () => hero.reset());
  }

  typed("math");
  typed("units");
  typed("links", 26);

  // Paste
  {
    const n = noteIn("paste"), doc = $("#paste .doc"), cap = $("#paste .keycap");
    if (n) add("paste", async (r) => {
      n.set("", true); doc.classList.remove("sel");
      await r.wait(700);
      doc.classList.add("sel");
      await r.wait(500);
      await r.key(cap, "⌘C");
      await r.wait(250);
      cap.textContent = "⌘V"; cap.classList.add("on");
      await r.wait(300);
      n.set(n.first, true);
      await r.wait(500);
      cap.classList.remove("on"); doc.classList.remove("sel");
      await r.wait(2200);
      n.set(n.first);
    }, () => { cap.classList.remove("on"); doc.classList.remove("sel"); n.reset(); });
  }

  // Pictures: pasted, opened large, and the words in it put below.
  {
    const n = noteIn("pictures"), stage = $("#pictures .stage"), pic = $("#pictures .pic"), ask = $("#pictures .ask"), cap = $("#pictures .keycap");
    if (n) {
      const show = (what, on) => stage.classList.toggle(`no${what}`, !on);
      const text = (on) => { show("text", on); ask.setAttribute("aria-pressed", on); };
      ask.addEventListener("click", () => {
        const on = ask.getAttribute("aria-pressed") !== "true";
        text(on);
        if (say) say.textContent = on ? $("#pictures .got").innerText : "Text removed";
      });
      add("pictures", async (r) => {
        n.set(n.first); show("pic", false); show("big", false); text(false);
        await r.wait(900);
        await r.key(cap, "⌘V");
        show("pic", true);
        await r.wait(1200);
        pic.classList.add("on");
        await r.wait(500);
        await r.key(cap, "Space");
        show("big", true);
        await r.wait(1900);
        ask.classList.add("hit"); await r.wait(180); ask.classList.remove("hit");
        text(true);
        await r.wait(2400);
        pic.classList.remove("on");
      }, () => { n.reset(); cap.classList.remove("on"); pic.classList.remove("on"); ask.classList.remove("hit"); show("pic", true); show("big", true); text(false); });
    }
  }

  // Checklist
  {
    const n = noteIn("lists");
    if (n) add("lists", async (r) => {
      const [one, two] = n.firstDone;
      n.set("", true); await r.wait(500);
      await r.type(n, n.first);
      await r.type(n, " /x", 160);
      n.set(n.first, true, [two]);
      await r.wait(900);
      n.set(n.first, false, [one, two]);
      await r.wait(1200);
    }, () => n.reset());
  }

  // Variables: change one, everything under it follows.
  {
    const n = noteIn("variables");
    if (n) add("variables", async (r) => {
      n.set("", true); await r.wait(400);
      await r.type(n, n.first, 44);
      await r.wait(1200);
      const at = n.first.indexOf("rate: 40") + 6;
      for (const v of ["4", "", "5", "55"]) { n.text = n.first.slice(0, at) + v + n.first.slice(at + 2); n.render(null, at + v.length); await r.wait(380); }
      await r.wait(2200);
      n.set(n.first);
    }, () => n.reset());
  }

  // Sum, average, count: the keyword alone changes the answer.
  {
    const n = noteIn("totals"), radios = $$("#totals input");
    if (n) {
      const show = (k) => { radios.forEach((x) => { x.checked = x.value === k; }); n.set(n.text.replace(/^\w+/, k)); };
      radios.forEach((x) => x.addEventListener("change", () => show(x.value)));
      const edit = n.onEdit;
      n.onEdit = () => { edit(); const k = /^\w+/.exec(n.text)?.[0]; radios.forEach((x) => { x.checked = x.value === k; }); };
      add("totals", async (r) => {
        for (const k of ["sum", "avg", "count", "sum"]) { show(k); await r.wait(1700); }
      }, () => { n.reset(); show("sum"); });
    }
  }

  // Timer: the commands work for a person too.
  {
    const n = noteIn("timer"), line = $("#timer .tl");
    if (n) {
      const [top, bar, bottom] = ["b", "i", "u"].map((t) => $(t, line));
      let t = null, tick = 0;
      const clock = (s) => { const v = Math.max(0, Math.round(s)); return `${String(Math.floor(v / 60)).padStart(2, "0")}<br>${String(v % 60).padStart(2, "0")}`; };
      const draw = () => {
        if (!t) return;
        const s = t.held ?? (performance.now() - t.from) / 1000;
        line.classList.toggle("up", !t.len);
        if (t.len) {
          top.innerHTML = clock(t.len - s); bottom.innerHTML = "";
          bar.style.setProperty("--p", Math.min(1, s / t.len));
          if (s >= t.len) {
            if (t.rest) { [t.len, t.rest, t.name] = [t.rest, t.len, t.name === "Work" ? "Rest" : "Work"]; t.from = performance.now(); n.toast(`${t.name} started`); }
            else { n.toast(t.name ? `${t.name}: time's up` : "Time's up"); stop(); }
          }
        } else { top.innerHTML = ""; bottom.innerHTML = clock(s); const full = [10, 60, 600, 3600].find((x) => s < x) || 36000; bar.style.setProperty("--p", Math.min(1, s / full)); }
      };
      const start = (o) => { t = { from: performance.now(), held: null, ...o }; line.classList.add("on"); clearInterval(tick); tick = setInterval(draw, 200); draw(); };
      const stop = () => { clearInterval(tick); t = null; line.classList.remove("on"); };
      // 13:00 to 23:59 is a time of day, anything shorter a length.
      const until = (h, m) => { const d = new Date(), s = h * 3600 + m * 60 - d.getHours() * 3600 - d.getMinutes() * 60 - d.getSeconds(); return s > 0 ? s : s + 86400; };
      const secs = (s) => { const [m, x] = s.split(":"); if (x !== undefined && +m >= 13 && +m <= 23) return until(+m, +x); return x === undefined ? parseFloat(m) * 60 : +m * 60 + +x; };
      const command = (text) => {
        const pm = /^timer\s+(\d+)(?::(\d\d))?\s*(am|pm)\s*(?::\s*(.*))?$/.exec(text.trim());
        if (pm) { start({ len: until((+pm[1] % 12) + (pm[3] === "pm" ? 12 : 0), +(pm[2] || 0)), name: pm[4] }); n.toast("Countdown started"); return true; }
        const m = /^timer(?:\s+(pomo|p|r|s|\d+:\d\d|\d*\.?\d+)(?:\s+(\d*\.?\d+))?)?(?::\s*(.*))?$/i.exec(text.trim());
        if (!m) return false;
        const a = (m[1] || "").toLowerCase();
        if (!a) { start({}); n.toast("Stopwatch started"); }
        else if (a === "s" || +a === 0) { stop(); n.toast("Timer stopped"); }
        else if (a === "p") {
          if (t?.held != null) { t.from = performance.now() - t.held * 1000; t.held = null; n.toast("Timer resumed"); }
          else if (t) { t.held = (performance.now() - t.from) / 1000; n.toast("Timer paused"); }
        }
        else if (a === "r") { if (t) { start({ len: t.len, rest: t.rest, name: t.name }); n.toast("Timer restarted"); } }
        else if (a === "pomo") { start({ len: 1500, rest: 300, name: "Work" }); n.toast("Work started"); }
        else if (m[2]) { start({ len: secs(a) || 1, rest: secs(m[2]) || 1, name: "Work" }); n.toast("Work started"); }
        else { start({ len: secs(a), name: m[3] }); n.toast(m[3] ? `${m[3]} started` : "Countdown started"); }
        return true;
      };
      n.onEnter = (text, from, at) => { if (!command(text)) return false; n.replace(from, at, ""); return true; };
      n.el.addEventListener("keydown", (e) => { if (e.key === "Escape" && t) { stop(); n.toast("Timer stopped"); } });
      const rest = () => { stop(); n.reset(); start({ len: 300, held: 108 }); clearInterval(tick); };
      add("timer", async (r) => {
        stop(); const base = "Tea on the left burner\n\n";
        n.set(base, true); await r.wait(600);
        await r.type(n, "timer 0:06: Tea", 80);
        await r.wait(350);
        command("timer 0:06: Tea"); n.set(base, true);
        await r.wait(8200);
        rest();
      }, rest);
      rest();
    }
  }

  // Search
  {
    const box = $("#search input"), hits = $("#search .hits");
    if (box) {
      const all = $$("li", hits).map((li) => [$("b", li).textContent, li.lastChild.textContent.trim()]);
      const hit = (s, q) => { const i = q ? s.toLowerCase().indexOf(q.toLowerCase()) : -1; return i < 0 ? esc(s) : `${esc(s.slice(0, i))}<mark>${esc(s.slice(i, i + q.length))}</mark>${esc(s.slice(i + q.length))}`; };
      const find = (q) => {
        const found = all.filter((a) => a.join(" ").toLowerCase().includes(q.toLowerCase()));
        hits.innerHTML = found.map((a) => `<li><b>${hit(a[0], q)}</b> ${hit(a[1], q)}</li>`).join("") || '<li class="none">No note has that word.</li>';
      };
      box.addEventListener("input", () => find(box.value.trim()));
      const rest = () => { box.value = ""; find(""); };
      add("search", async (r) => {
        rest(); await r.wait(700);
        for (const ch of "rent") { box.value += ch; find(box.value); await r.wait(260); }
        await r.wait(2200);
        while (box.value) { box.value = box.value.slice(0, -1); find(box.value); await r.wait(90); }
        await r.wait(500);
      }, rest);
    }
  }

  // Hotkey: the button works, and so does the real Option+A while the card is on screen.
  {
    const desk = $("#hotkey .desk"), hot = $("#hotkey .hot"), n = noteIn("hotkey");
    if (desk) {
      const show = (v) => { desk.classList.toggle("off", !v); hot.setAttribute("aria-pressed", v); };
      const flip = () => { hot.classList.add("hit"); setTimeout(() => hot.classList.remove("hit"), 160); show(desk.classList.contains("off")); };
      hot.addEventListener("click", flip);
      addEventListener("keydown", (e) => {
        const d = demos.find((x) => x.el.id === "hotkey");
        if (e.altKey && e.code === "KeyA" && !e.metaKey && !e.ctrlKey && d.seen) { e.preventDefault(); d.take(); flip(); }
      });
      add("hotkey", async (r) => {
        n.set(""); show(false); await r.wait(900); flip(); await r.wait(500);
        await r.type(n, n.first); await r.wait(700); n.set(n.first); flip(); await r.wait(1500); flip(); await r.wait(1500);
      }, () => { n.reset(); show(true); });
    }
  }

  // Swipe
  {
    const track = $("#swipe .track");
    if (track) {
      const cards = $$(".note", track), empty = notes.get(cards.at(-1)), [back, on] = $$("#swipe .arrows button");
      const at = () => { const mid = track.scrollLeft + track.clientWidth / 2; return cards.reduce((best, c, i) => (Math.abs(c.offsetLeft + c.offsetWidth / 2 - mid) < Math.abs(cards[best].offsetLeft + cards[best].offsetWidth / 2 - mid) ? i : best), 0); };
      const go = (i, smooth = true) => {
        const c = cards[Math.max(0, Math.min(cards.length - 1, i))];
        track.scrollTo({ left: c.offsetLeft - (track.clientWidth - c.offsetWidth) / 2, behavior: smooth && !still.matches ? "smooth" : "instant" });
      };
      back.addEventListener("click", () => go(at() - 1));
      on.addEventListener("click", () => go(at() + 1));
      const rest = () => { empty.reset(); go(1, false); };
      add("swipe", async (r) => {
        empty.set(""); go(0, false); await r.wait(1000);
        go(1); await r.wait(1300); go(2); await r.wait(1300); go(3); await r.wait(900);
        await r.type(empty, "Bins go out tonight"); await r.wait(900); empty.set(empty.text);
        go(2); await r.wait(1200); go(1); await r.wait(900);
        empty.reset();
      }, rest);
      go(1, false);
      addEventListener("resize", () => { if (now?.d.el.id !== "swipe") go(at(), false); });
    }
  }

  for (const d of demos) watch.observe(d.stage);

  /* ---------- feature strip ---------- */
  const strip = $(".strip ul");
  if (strip) {
    const items = new Map($$("a", strip).map((a) => [a.hash.slice(1), a]));
    const spy = () => {
      let cur = null;
      for (const f of $$(".f")) if (f.getBoundingClientRect().top < innerHeight * 0.45) cur = f.id;
      const on = cur && items.get(cur);
      for (const a of items.values()) if (a !== on) a.removeAttribute("aria-current");
      if (!on) strip.scrollLeft = 0;
      if (on && !on.hasAttribute("aria-current")) {
        on.setAttribute("aria-current", "true");
        strip.scrollLeft = on.offsetLeft - strip.offsetLeft - strip.clientWidth / 2 + on.offsetWidth / 2;
      }
    };
    let due = false;
    addEventListener("scroll", () => { if (!due) { due = true; requestAnimationFrame(() => { due = false; spy(); }); } }, { passive: true });
    spy();
  }

  /* ---------- themes and paper ---------- */
  const looks = $(".looks");
  looks?.addEventListener("change", (e) => {
    if (e.target.name === "theme") looks.dataset.theme = e.target.value;
    if (e.target.name === "paper") $(".note", looks).className = `note paper-${e.target.value}`;
  });

  /* ---------- film ---------- */
  // The poster and film are files of their own. Until both are there the drawn frame stays.
  const screen = $(".screen");
  if (screen) {
    const poster = $("img.poster", screen), play = $(".play", screen), stand = $(".stand", screen);
    const ready = () => { poster.hidden = play.hidden = false; stand.hidden = true; screen.classList.add("has"); };
    const seen = new IntersectionObserver((l) => {
      if (!l.some((e) => e.isIntersecting)) return;
      seen.disconnect();
      poster.addEventListener("load", ready);
      poster.src = poster.dataset.src;
    }, { rootMargin: "600px" });
    seen.observe(screen);
    play.addEventListener("click", () => {
      const v = document.createElement("video");
      v.controls = v.playsInline = true;
      v.poster = poster.src;
      v.src = "media/film.mp4";
      v.addEventListener("error", () => { v.remove(); play.hidden = true; });
      screen.append(v);
      play.hidden = true;
      v.focus();
      v.play().catch(() => {});
    });
  }
})();
