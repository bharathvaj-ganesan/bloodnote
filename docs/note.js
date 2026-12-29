// A small web version of a Bloodnote note: an editable card that colours keywords
// and variables, and works out sums and conversions while you type.
// It shares no code with the app.
(() => {
  "use strict";

  /* ---------- numbers ---------- */

  const fmt = (n) => n.toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
  const reEsc = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

  // [unit family, size in the family's base unit, label, spellings]
  const UNITS = [
    ["len", 1, "m", "m meter meters metre metres"], ["len", 0.01, "cm", "cm centimeter centimeters centimetre centimetres"],
    ["len", 0.001, "mm", "mm millimeter millimeters"], ["len", 1000, "km", "km kilometer kilometers kilometre kilometres"],
    ["len", 0.0254, "in", 'in inch inches "'], ["len", 0.3048, "ft", "ft foot feet '"], ["len", 0.9144, "yd", "yd yard yards"],
    ["len", 1609.344, "mi", "mi mile miles"],
    ["mass", 1, "g", "g gram grams"], ["mass", 1000, "kg", "kg kilo kilos kilogram kilograms"],
    ["mass", 28.349523125, "oz", "oz ounce ounces"], ["mass", 453.59237, "lb", "lb lbs pound pounds"],
    // Example rates, units per one US dollar turned round. The app fetches real ones.
    ["cash", 1, "USD", "usd dollar dollars $"], ["cash", 1 / 0.9, "EUR", "eur euro euros €"], ["cash", 1 / 0.8, "GBP", "gbp £"],
    ["cash", 1 / 150, "JPY", "jpy yen ¥"], ["cash", 1 / 85, "INR", "inr rupee rupees ₹"], ["cash", 1 / 1.4, "CAD", "cad"],
  ];
  const unit = {};
  for (const [family, size, label, names] of UNITS) for (const n of names.split(" ")) unit[n] = { family, size, label };

  const num = (s) => parseFloat(s.replace(/,/g, ""));

  function convert(text) {
    const m = /(?:^|\s)([$€£¥₹]?)\s*(\d[\d,]*\.?\d*|\.\d+)\s*([a-z"']+|[$€£¥₹])?\s+to\s+([a-z"']+|[$€£¥₹])\s*$/i.exec(text);
    if (!m) return null;
    const from = unit[(m[3] || m[1] || "").toLowerCase()], to = unit[m[4].toLowerCase()];
    if (!from || !to || from.family !== to.family) return null;
    const value = (num(m[2]) * from.size) / to.size;
    return { value, shown: `${fmt(value)} ${to.label}` };
  }

  // Reads "$4.25 for tea + 3 x 2" as 4.25 + 3 * 2: words and money signs are dropped.
  function calc(text, vars = {}) {
    let s = text.toLowerCase();
    const names = Object.keys(vars).sort((a, b) => b.length - a.length);
    if (names.length) s = s.replace(varRe(names), (hit) => ` (${vars[hit.toLowerCase()]}) `);
    s = s.replace(/(\d[\d,]*\.?\d*)\s*%\s*of\b/g, "($1/100)*").replace(/\*\*/g, "^").replace(/[×·]/g, "*").replace(/÷/g, "/").replace(/−/g, "-");
    const t = [];
    const re = /(\d[\d,]*\.?\d*|\.\d+)|(sqrt|√)|([+\-*/^()%])|([a-z]+)/g;
    let m;
    while ((m = re.exec(s))) {
      if (m[1]) t.push(num(m[1]));
      else if (m[2]) t.push("sqrt");
      else if (m[3]) t.push(m[3]);
      else if (m[4] === "x") t.push("*");
    }
    let i = 0;
    const atom = () => {
      const a = t[i++];
      if (typeof a === "number") return a;
      if (a === "-") return -atom();
      if (a === "+") return atom();
      if (a === "sqrt") return Math.sqrt(atom());
      if (a === "(") { const v = sum(); if (t[i++] !== ")") throw 0; return v; }
      throw 0;
    };
    const pow = () => { const a = atom(); if (t[i] === "^") { i++; return a ** pow(); } return a; };
    const pct = () => { const v = pow(); if (t[i] === "%") { i++; return { p: v / 100 }; } return v; };
    const val = (v) => (typeof v === "object" ? v.p : v);
    const mul = () => {
      let a = pct();
      while (t[i] === "*" || t[i] === "/") { const op = t[i++], b = val(pct()); a = op === "*" ? val(a) * b : val(a) / b; }
      return a;
    };
    const sum = () => {
      let a = val(mul());
      while (t[i] === "+" || t[i] === "-") {
        const op = t[i++], b = mul(), by = typeof b === "object" ? a * b.p : b;
        a = op === "+" ? a + by : a - by;
      }
      return a;
    };
    try {
      const v = sum();
      return i === t.length && Number.isFinite(v) ? v : null;
    } catch { return null; }
  }
  const varRe = (names) => new RegExp(`(?<![\\w])(?:${names.map(reEsc).join("|")})(?![\\w])`, "gi");

  /* ---------- reading a note ---------- */

  const KEYS = /^(math|list|sum|avg|count)(?=$|:|\s*$)/i;
  const NUMS = /\d[\d,]*\.?\d*|\.\d+/g;

  // done: the numbers of the checked lines, which the text itself doesn't show.
  function read(text, done = new Set()) {
    const lines = text.split("\n"), key = (KEYS.exec(lines[0]) || [""])[0].toLowerCase();
    const vars = {}, out = [], nums = [];
    const works = key === "math" || key === "sum" || key === "avg";
    lines.forEach((raw, i) => {
      const L = { raw, result: null, name: null };
      out.push(L);
      if (i === 0 && key) { L.key = key; return; }
      if (/^\s*\/\//.test(raw)) { L.note = true; return; }
      if (key === "list") { L.box = raw.trim() !== "" && !/^#/.test(raw); L.done = done.has(i); return; }
      if (!works) return;
      let body = raw;
      const v = /^\s*([^\d:=][^:=]*):\s*(.+)$/.exec(raw);
      if (v && key === "math") { L.name = v[1].trim(); body = v[2]; }
      let value = null;
      const eq = /^(.*[^=\s])\s*=\s*$/.exec(body);
      if (eq) {
        const c = convert(eq[1]);
        value = c ? c.value : calc(eq[1], vars);
        if (value !== null) L.result = c ? c.shown : fmt(value);
      } else if (L.name) value = calc(body, vars);
      if (L.name && value !== null) vars[L.name.toLowerCase()] = value;
      else if (L.name) L.name = null;
      if (key !== "math") {
        if (L.result !== null) nums.push(value);
        else { L.nums = true; for (const n of raw.match(NUMS) || []) nums.push(num(n)); }
      }
    });
    let foot = null;
    const total = nums.reduce((a, b) => a + b, 0), body = lines.slice(1);
    if (key === "sum") foot = [["Total", fmt(total)]];
    if (key === "avg") foot = [["Average", fmt(nums.length ? total / nums.length : 0)]];
    if (key === "count") {
      const kept = body.filter((l) => !/^\s*\/\//.test(l)), joined = kept.join("\n");
      foot = [["Items", kept.filter((l) => l.trim()).length], ["Lines", kept.length], ["Words", (joined.match(/\S+/g) || []).length], ["Characters", joined.length]];
    }
    return { key, lines: out, vars, foot };
  }

  const URL_RE = /https?:\/\/[^\s]+/g;
  function shorten(u) {
    const m = /^https?:\/\/(?:www\.)?([^/]+)(\/.*)?$/.exec(u);
    return !m || u.length < 34 ? null : `+${m[1]}/...${u.replace(/\/$/, "").slice(-6)}+`;
  }

  function paint(line, note, live) {
    const { raw } = line;
    if (raw === "") return "<br>";
    if (line.key) return `<span class="k">${esc(raw.slice(0, line.key.length))}</span>${esc(raw.slice(line.key.length))}`;
    if (line.note) return `<span class="c">${esc(raw)}</span>`;
    if (line.box) return `<span class="t">${esc(raw)}</span>`;
    if (/https?:/.test(raw)) {
      let html = "", at = 0;
      for (const m of raw.matchAll(URL_RE)) {
        const s = live ? null : shorten(m[0]);
        html += `${esc(raw.slice(at, m.index))}<span class="url"${s ? ` data-s="${esc(s)}"` : ""}>${esc(m[0])}</span>`;
        at = m.index + m[0].length;
      }
      return html + esc(raw.slice(at));
    }
    if (line.nums) return esc(raw).replace(NUMS, '<span class="n">$&</span>');
    if (line.result === null && !line.name) return esc(raw);
    // A line that is worked out: names in one color, operators and the colon after a name in another.
    const names = Object.keys(note.vars).sort((a, b) => b.length - a.length);
    const parts = new RegExp(`${names.length ? `(${varRe(names).source})|` : "(^\\b$)|"}([+*/^=:×÷-]|(?<=\\s)x(?=\\s))`, "gi");
    let html = "", at = 0;
    for (const m of raw.matchAll(parts)) {
      html += `${esc(raw.slice(at, m.index))}<span class="${m[1] ? "v" : "o"}">${esc(m[0])}</span>`;
      at = m.index + m[0].length;
    }
    return html + esc(raw.slice(at));
  }

  /* ---------- the editor ---------- */

  // The text is the model; every change repaints the lines and puts the caret back.
  // Results are CSS generated content, so they are never part of the text.
  class Note {
    constructor(card) {
      this.card = card;
      this.el = card.querySelector(".ed");
      this.foot = card.querySelector(".foot");
      this.toastEl = card.querySelector(".toast");
      this.text = this.first = this.el.textContent.replace(/^\n|\n$/g, "");
      this.firstDone = (this.el.dataset.done || "").split(",").filter(Boolean).map(Number);
      this.done = new Set(this.firstDone);
      this.undo = [];
      this.caretLine = -1;
      this.onEnter = null;
      this.onEdit = null;
      const el = this.el;
      el.setAttribute("role", "textbox");
      el.setAttribute("aria-multiline", "true");
      el.setAttribute("spellcheck", "false");
      el.setAttribute("autocapitalize", "off");
      el.setAttribute("autocorrect", "off");
      el.contentEditable = "true";
      el.addEventListener("beforeinput", (e) => this.input(e));
      el.addEventListener("compositionstart", () => { this.composing = true; });
      el.addEventListener("compositionend", () => {
        this.composing = false;
        const at = this.caret();
        this.change([...el.children].map((l) => l.textContent).join("\n") || el.textContent, at);
      });
      el.addEventListener("keydown", (e) => {
        if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "z") {
          e.preventDefault();
          const last = this.undo.pop();
          if (last) { this.text = last[0]; this.done = last[2]; this.render(last[1]); }
        }
      });
      el.addEventListener("copy", (e) => this.copy(e));
      el.addEventListener("cut", (e) => { this.copy(e); this.replace(...this.range(), ""); });
      el.addEventListener("pointerdown", (e) => {
        const line = e.target.closest?.(".box");
        if (line && e.clientX < line.getBoundingClientRect().left + 26) {
          e.preventDefault();
          this.undo.push([this.text, this.text.length, new Set(this.done)]);
          this.toggle([...el.children].indexOf(line));
          this.render();
        }
      });
      el.addEventListener("blur", () => { this.caretLine = -1; this.render(); });
      document.addEventListener("selectionchange", () => {
        if (document.activeElement !== el || this.composing || !/https?:/.test(this.text)) return;
        const at = this.caret(), line = this.text.slice(0, at).split("\n").length - 1;
        if (getSelection().isCollapsed && line !== this.caretLine) this.render(at);
      });
      this.render();
    }

    toggle(i) {
      if (!this.done.delete(i)) this.done.add(i);
      this.onToggle?.(this.done.has(i));
    }

    offset(node, off) {
      const { el } = this;
      if (node === el) return [...el.children].slice(0, off).reduce((n, l) => n + l.textContent.length + 1, 0);
      let line = node;
      while (line && line.parentNode !== el) line = line.parentNode;
      if (!line) return this.text.length;
      let n = 0;
      for (const l of el.children) { if (l === line) break; n += l.textContent.length + 1; }
      const r = document.createRange();
      r.setStart(line, 0);
      r.setEnd(node, off);
      return n + r.toString().length;
    }

    range() {
      const s = getSelection();
      if (!s.rangeCount || !this.el.contains(s.anchorNode)) return [this.text.length, this.text.length];
      const r = s.getRangeAt(0);
      return [this.offset(r.startContainer, r.startOffset), this.offset(r.endContainer, r.endOffset)];
    }

    caret() { return this.range()[1]; }

    place(at) {
      const { el } = this;
      let i = 0, left = Math.min(at, this.text.length);
      while (left > el.children[i].textContent.length) left -= el.children[i++].textContent.length + 1;
      const walk = document.createTreeWalker(el.children[i], NodeFilter.SHOW_TEXT);
      let node, target = [el.children[i], 0];
      while ((node = walk.nextNode())) {
        target = [node, Math.min(left, node.length)];
        if (left <= node.length) break;
        left -= node.length;
      }
      getSelection().collapse(...target);
    }

    input(e) {
      if (this.composing || e.inputType === "insertCompositionText") return;
      e.preventDefault();
      const type = e.inputType;
      let [a, b] = this.range();
      if (type.startsWith("delete") && a === b) {
        const r = e.getTargetRanges()[0];
        if (r) [a, b] = [this.offset(r.startContainer, r.startOffset), this.offset(r.endContainer, r.endOffset)];
        if (a === b) { if (type.includes("Forward")) b = Math.min(b + 1, this.text.length); else a = Math.max(0, a - 1); }
        // Never delete across an earlier line by accident of the painted markup.
        if (type === "deleteContentBackward" && b - a > 2) a = b - 1;
      }
      let put = "";
      if (type === "insertParagraph" || type === "insertLineBreak") {
        const start = this.text.lastIndexOf("\n", a - 1) + 1, line = this.text.slice(start, a);
        if (this.onEnter?.(line, start, a)) return;
        put = "\n";
      } else if (type.startsWith("insert")) {
        put = e.data ?? e.dataTransfer?.getData("text/plain") ?? "";
        if (type !== "insertText") put = clean(put);
      } else if (!type.startsWith("delete")) return;
      this.replace(a, b, put);
    }

    replace(a, b, put) {
      const { text } = this, line = (at) => text.slice(0, at).split("\n").length - 1;
      const from = line(a), to = line(b), more = put.split("\n").length - 1, atStart = a === 0 || text[a - 1] === "\n";
      // Checked lines keep their check when lines above them come or go.
      const done = new Set();
      for (const i of this.done) {
        if (i < from) done.add(i);
        else if (i > to) done.add(i + more - (to - from));
        else if (atStart ? i === to : i === from) done.add(atStart ? from + more : from);
      }
      this.change(text.slice(0, a) + put + text.slice(b), a + put.length, done, put !== "");
    }

    change(text, at, done = new Set(this.done), typed = true) {
      this.undo.push([this.text, at, this.done]);
      if (this.undo.length > 200) this.undo.shift();
      this.text = text;
      this.done = done;
      if (typed) at = this.trigger(at);
      this.render(at);
      this.onEdit?.();
    }

    // In a list, "/x" typed at the end of a line checks or unchecks it and is taken out again.
    trigger(at) {
      const { text } = this, start = text.lastIndexOf("\n", at - 1) + 1, line = text.slice(start, at);
      if (start === 0 || !/^list\s*(:|\n)/i.test(text) || (at < text.length && text[at] !== "\n")) return at;
      const m = /^(\s*[^\s/#].*?)\s*\/x$/i.exec(line);
      if (!m || /https?:\S*$/.test(line)) return at;
      this.text = text.slice(0, start) + m[1] + text.slice(at);
      this.toggle(text.slice(0, start).split("\n").length - 1);
      return start + m[1].length;
    }

    // As in the app, the keyword on the first line is left out of what is copied.
    copy(e) {
      const [a, b] = this.range();
      e.preventDefault();
      const part = a === b ? this.text : this.text.slice(a, b);
      e.clipboardData.setData("text/plain", a === b || a === 0 ? part.replace(/^(math|list|sum|avg|count)(:\s*|\n|$)/i, "") : part);
    }

    // at: caret position of the person typing. ghost: position of the drawn caret in a demonstration.
    render(at = null, ghost = null) {
      const note = read(this.text, this.done), { el } = this;
      const old = [...el.children].map((l) => l.dataset?.r);
      const spot = at ?? ghost;
      this.caretLine = spot === null ? -1 : this.text.slice(0, spot).split("\n").length - 1;
      el.replaceChildren(...note.lines.map((line, i) => {
        const d = document.createElement("div");
        d.className = `ln${line.box ? " box" : ""}${line.box && line.done ? " done" : ""}`;
        d.innerHTML = paint(line, note, i === this.caretLine);
        if (line.result !== null) { d.dataset.r = line.result; if (old[i] !== line.result) d.classList.add("fresh"); }
        if (ghost !== null && i === this.caretLine) {
          d.querySelector("br")?.remove();
          const c = document.createElement("i");
          c.className = "caret";
          d.append(c);
        }
        return d;
      }));
      if (this.foot) this.foot.innerHTML = (note.foot || []).map(([k, v]) => `<span>${k}: <b>${v}</b></span>`).join(" ");
      if (at !== null && document.activeElement === el) this.place(at);
      return note;
    }

    set(text, ghost = false, done = []) { this.text = text; this.done = new Set(done); this.render(null, ghost ? text.length : null); }
    reset() { this.undo = []; this.set(this.first, false, this.firstDone); }

    toast(text) {
      if (!this.toastEl) return;
      this.toastEl.textContent = text;
      this.toastEl.classList.add("on");
      clearTimeout(this.toastT);
      this.toastT = setTimeout(() => this.toastEl.classList.remove("on"), 1600);
    }
  }

  // Pasted text loses its indents, bullets and numbering.
  const clean = (s) => s.replace(/\r\n?/g, "\n").split("\n").map((l) => l.trim().replace(/^(?:[-*•◦▪]\s+|\d+[.)]\s+)/, "")).join("\n");

  window.Bloodnote = { Note, read, calc, convert, clean, shorten, esc };
})();
