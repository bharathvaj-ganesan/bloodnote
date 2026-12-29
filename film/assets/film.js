// Shared by every scene: the beat clock, words that stamp in, and the note card's behaviour.
// Times in data-at, data-tick and here are beats counted from the scene's own start.
(function () {
  const BEAT = 0.5; // 120 bpm
  const ADV = 7.068; // width of one character, in app points

  function film(root, beats) {
    const tl = gsap.timeline({ paused: true });
    const at = (b) => b * BEAT;
    const all = (sel) => Array.from(root.querySelectorAll(sel));

    // <span class="say" data-at="1">word</span>: arrives large, then stands still.
    all(".say[data-at]").forEach((el, i) => {
      const t = at(+el.dataset.at);
      const tilt = (i % 2 ? 1 : -1) * 2.5;
      if (t <= 0) return;
      tl.fromTo(el, { scale: 1.35, rotation: tilt }, { scale: 1, rotation: 0, duration: 0.28, ease: "expo.out" }, t);
      tl.fromTo(el, { opacity: 0 }, { opacity: 1, duration: 0.06, ease: "none" }, t);
    });

    // <span class="run" data-type="0.5" data-rate="14">text</span>: typed from that beat, rate in characters a beat.
    let caret = null;
    all(".run[data-type]").forEach((el) => {
      const t0 = +el.dataset.type, rate = +(el.dataset.rate || 14);
      const col = +(el.style.getPropertyValue("--c") || 0), row = +el.style.getPropertyValue("--r");
      const chars = Array.from(el.textContent);
      el.textContent = "";
      caret = caret || addCaret(el, tl);
      chars.forEach((ch, i) => {
        const s = document.createElement("span");
        s.textContent = ch;
        el.appendChild(s);
        const t = at(t0 + i / rate);
        tl.set(s, { opacity: 0 }, 0);
        tl.set(s, { opacity: 1 }, t);
        tl.set(caret, { opacity: 1 }, t);
        place(tl, caret, col + i + 1, row, t);
      });
      // Then it blinks like the app's, once a second.
      const end = t0 + chars.length / rate;
      for (let b = end + 0.7; b < beats; b += 2) {
        tl.set(caret, { opacity: 0 }, at(b));
        if (b + 1 < beats) tl.set(caret, { opacity: 1 }, at(b + 1));
      }
    });

    // A result that lands: <span class="run r"><span class="pop" data-pop="2.5">48.00</span></span>
    all("[data-pop]").forEach((el) => {
      const t = at(+el.dataset.pop);
      const wash = document.createElement("span");
      wash.className = "wash";
      el.prepend(wash);
      tl.set(el, { opacity: 0 }, 0);
      tl.set(el, { opacity: 1 }, t);
      tl.fromTo(el, { scale: 1.3 }, { scale: 1, duration: 0.35, ease: "expo.out", immediateRender: false }, t);
      tl.fromTo(wash, { opacity: 0.5 }, { opacity: 0, duration: 0.5, ease: "power2.out", immediateRender: false }, t);
    });
    // What a result read before it changed.
    all("[data-gone]").forEach((el) => tl.set(el, { opacity: 0 }, at(+el.dataset.gone)));

    // <div class="item" style="--r:1.3" data-tick="1">Feed the bats</div>
    all(".item").forEach((el) => {
      const text = el.textContent.trim(), row = el.style.getPropertyValue("--r"), tick = el.dataset.tick;
      el.innerHTML =
        `<span class="box" style="--r:${row}"><i></i><svg viewBox="0 0 11 11"><path d="M2.3 5.6 4.5 7.8 8.7 3.2" fill="none" stroke="var(--card)" stroke-width="1.5"/></svg></span>` +
        `<span class="run open" style="--r:${row}">${text}</span>` +
        `<span class="run done" style="--r:${row}"><span style="position:relative">${text}<b class="strike"></b></span></span>`;
      const q = (s) => el.querySelector(s);
      const t = tick === undefined ? 0 : at(+tick);
      if (t === 0) { gsap.set(q(".open"), { opacity: 0 }); gsap.set([q(".done"), q("i"), q("svg")], { opacity: 1 }); return; }
      tl.set(q(".open"), { opacity: 0 }, t);
      tl.set([q(".done"), q("i"), q("svg")], { opacity: 1 }, t);
      tl.fromTo(q(".strike"), { scaleX: 0 }, { scaleX: 1, duration: 0.16, ease: "power2.out", immediateRender: false }, t);
      tl.fromTo(q(".box"), { scale: 1.7 }, { scale: 1, duration: 0.35, ease: "back.out(2)", immediateRender: false }, t);
    });

    return { tl, at, all, q: (s) => root.querySelector(s) };
  }

  function addCaret(el, tl) {
    const c = document.createElement("span");
    c.className = "caret";
    el.closest(".card").appendChild(c);
    tl.set(c, { opacity: 0 }, 0);
    return c;
  }
  function place(tl, caret, col, row, t) {
    const style = getComputedStyle(caret.closest(".card"));
    const u = parseFloat(style.getPropertyValue("--u")), text = parseFloat(style.getPropertyValue("--t")) || 1;
    tl.set(caret, { x: (38 + col * ADV * text) * u, y: (28 + (row * 19 + 1.9) * text) * u }, t);
  }

  window.bnFilm = film;
})();
