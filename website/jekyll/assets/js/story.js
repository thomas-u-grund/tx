"use strict";
// The walk-through on the landing page, after the one on nwcommands.org: seven steps, one short headline and one
// command each, one picture that carries over. It plays once when it comes into view.
// put(key, ...) creates an element or moves the one with that key; whatever a frame does not mention fades out.
(function () {
  const box = document.getElementById("story");
  if (!box) return;
  const stage = box.querySelector(".stage"), say = box.querySelector(".wsay"), code = box.querySelector(".wcmd");
  const dots = [...box.querySelectorAll(".wdots button")], again = box.querySelector(".again");
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const items = new Map();
  let W = 0, H = 0, X = 0, Y = 0, used, timers = [], at = 0, done = false, seen = false;

  function put(key, o) {
    let el = items.get(key);
    const fresh = !el;
    if (fresh) { el = document.createElement("span"); items.set(key, el); stage.append(el); }
    used.add(key);
    el.className = "it " + (o.cls || "");
    if (o.text !== undefined && el.textContent !== String(o.text)) el.textContent = o.text;
    el.style.fontSize = o.size ? o.size + "em" : "";
    el.style.width = o.w !== undefined ? o.w + "px" : "";
    el.style.height = o.h !== undefined ? o.h + "px" : "";
    el.style.color = o.color || "";
    el.style.background = o.bg || "";
    el.style.transitionDelay = (o.delay || 0) + "ms";
    const shift = ") translate(" + (o.left ? "0" : "-50%") + ",-50%)";
    if (fresh) {
      const from = o.from || [o.x, o.y];
      el.style.transform = "translate(" + from[0] + "px," + from[1] + "px" + shift;
      el.style.opacity = 0;
      el.getBoundingClientRect();
    }
    el.style.transform = "translate(" + o.x + "px," + o.y + "px" + shift + (o.turn ? " rotate(" + o.turn + "deg)" : "");
    el.style.opacity = o.op === undefined ? 1 : o.op;
    return el;
  }
  // the picture has the right-hand side; on narrow screens the lower part. (X, Y) is its centre.
  function area() {
    W = stage.clientWidth; H = stage.clientHeight;
    const narrow = W < 640;
    const left = narrow ? 0 : W * .4;
    X = (left + W) / 2; Y = narrow ? H * .67 : H * .5;
    return {narrow, w: W - left, h: narrow ? H * .6 : H, left, top: narrow ? H * .4 : 0};
  }
  // words side by side within a width, wrapping and centred on (X, y)
  function flow(words, y, size, gap, wide, cls) {
    const probe = document.createElement("span");
    probe.className = "it " + (cls || "chip"); probe.style.fontSize = size + "em"; stage.append(probe);
    const widths = words.map(w => { probe.textContent = w; return probe.offsetWidth; });
    const line = probe.offsetHeight + 12; probe.remove();
    const rows = [[]]; let filled = 0;
    widths.forEach((w, i) => {
      if (filled + w > wide && rows[rows.length - 1].length) { rows.push([]); filled = 0; }
      rows[rows.length - 1].push(i); filled += w + gap;
    });
    const out = [];
    rows.forEach((r, k) => {
      let x = X - (r.reduce((s, i) => s + widths[i], 0) + gap * (r.length - 1)) / 2;
      r.forEach(i => { out[i] = [x + widths[i] / 2, y + (k - (rows.length - 1) / 2) * line]; x += widths[i] + gap; });
    });
    return out;
  }

  const sentence = "fellow citizens of the senate and of the house of representatives".split(" ");
  const stop = new Set(["of", "the", "and"]);
  const key = i => "w" + i;
  const counts = [["people", 592], ["government", 575], ["us", 507]];
  const sides = [["democracy", 1, 1], ["spirit", 1, .6], ["law", -1, .85], ["congress", -1, .55]];
  // Flesch reading ease of the speeches, averaged by period, and the slope of regress tx_flesch year
  const periods = [["1789–1836", 24], ["1837–1884", 35], ["1885–1932", 41], ["1933–1980", 59], ["1981–2025", 60]];

  // tx annotate, entities() on this sentence gives these
  const named = "President Washington spoke to the Senate in New York".split(" ");
  const names = [["person: Washington", [1]], ["organisation: Senate", [5]], ["place: New York", [7, 8]]];

  // what each of the 60 speeches is mainly about, as llama3.1 (8B) coded it on 2 January 2027 (u, w, e, i), 1789 first
  const about = "uuuuuuwuuuuuuuuuuuuuuuuuuuueeuuiuiiieuiiiiwiuiiiiuuiuiiuiiiu";
  const topics = {u: ["Union and government", "#0b5d1e", "#fff"], i: ["Ideals", "#a8e6a0", "#14141c"], e: ["Economy", "#e3a008", "#14141c"], w: ["War", "#b4442c", "#fff"]};
  function tiles(a, coded) {
    const cols = 10, gap = 4, tw = Math.min((a.w * .92 - gap * (cols - 1)) / cols, 52), th = 30;
    const x0 = X - (cols * tw + gap * (cols - 1)) / 2 + tw / 2, y0 = Y - 112;
    ask(6, "What is each speech mainly about?");
    [...about].forEach((c, i) => {
      const year = 1789 + 4 * i;
      put("t" + i, {cls: "tile", text: String(year), x: x0 + (i % cols) * (tw + gap), y: y0 + Math.floor(i / cols) * (th + gap), w: tw, h: th,
        bg: coded ? topics[c][1] : "#e4e4e8", color: coded ? topics[c][2] : "#5d5d6b", delay: coded ? i * 25 : i * 8});
    });
    if (!coded) return;
    const ly = y0 + 6 * (th + gap) + 14;
    [["u", -.24, 0], ["i", .24, 0], ["e", -.24, 1], ["w", .24, 1]].forEach(([c, x, row]) => {
      const n = [...about].filter(k => k === c).length;
      put("key" + c, {cls: "party", size: a.narrow ? .85 : undefined, text: "■ " + topics[c][0] + " " + n, color: c === "i" ? "#3d8b37" : topics[c][1], x: X + x * a.w * (a.narrow && x < 0 ? .85 : 1), y: ly + row * 30, delay: 1500});
    });
    put("answer", {cls: "lab strong", text: "Government at first. Since 1945, mostly ideals.", x: X, y: ly + 68, delay: 2400});
    if (!a.narrow) put("local", {cls: "lab", size: .85, text: "The AI model read all 60 on your own computer.", x: X, y: ly + 92, delay: 2700});
  }

  // every picture says what it asks (above) and what comes out (below)
  const ask = (k, text) => put("ask" + k, {cls: "lab strong", text, x: X, y: Y - 170});
  const answer = (k, text, delay) => put("ans" + k, {cls: "lab strong", text, x: X, y: Y + 165, delay});

  // each step: headline, command, length, and frames [time in ms, drawing]
  const steps = [
    {say: "Start with text.", code: "tx webuse inaugural, clear", len: 3600, frames: [
      [0, a => {
        ask(1, "What do presidents say on taking office?");
        answer(1, "60 speeches, 1789 to 2025.", 1600);
        const cw = Math.min(a.w * .86, 440);
        put("card", {cls: "card", x: X, y: Y, w: cw, h: Math.min(a.h * .6, 250)});
        put("who", {cls: "who", text: "Washington, 1789", x: X, y: Y - Math.min(a.h * .6, 250) * .3, delay: 300});
        const p = flow(sentence, Y + 14, 1.2, 7, cw - 60, "plain");
        sentence.forEach((w, i) => put(key(i), {cls: "plain", text: w, size: 1.2, x: p[i][0], y: p[i][1], delay: 500 + i * 90}));
      }]]},
    {say: "Cut it into words.", code: "tx token, name(words) ///\n    stopwords(english)", len: 4600, frames: [
      [0, a => {
        ask(2, "Which words carry the meaning?");
        const p = flow(sentence, Y, 1.3, 14, a.w * .86);
        sentence.forEach((w, i) => put(key(i), {cls: "chip" + (stop.has(w) ? " quiet" : ""), text: w, size: 1.3, x: p[i][0], y: p[i][1], delay: i * 50}));
      }],
      [2300, a => {
        ask(2, "Which words carry the meaning?");
        answer(2, "Words like “of” and “the” are dropped.", 900);
        const keep = sentence.map((w, i) => [w, i]).filter(k => !stop.has(k[0]));
        const q = flow(keep.map(k => k[0]), Y, 1.3, 14, a.w * .7);
        keep.forEach((k, n) => put(key(k[1]), {cls: "chip", text: k[0], size: 1.3, x: q[n][0], y: q[n][1], delay: 300}));
      }]]},
    {say: "Find the names.", code: "tx annotate, tokens(words) ///\n    entities(names)", len: 4200, frames: [
      [0, a => {
        ask(3, "Who and where is mentioned?");
        const p = flow(named, Y - 30, 1.3, 12, a.w * .86);
        const marked = new Set(names.flatMap(n => n[1]));
        named.forEach((w, i) => put("n" + i, {cls: "chip quiet", text: w, size: 1.3, x: p[i][0], y: p[i][1], delay: i * 50}));
        timers.push(setTimeout(() => named.forEach((w, i) => {
          if (marked.has(i) && items.has("n" + i)) put("n" + i, {cls: "chip", text: w, size: 1.3, x: p[i][0], y: p[i][1]});
        }), 900));
        names.forEach((n, k) => put("kind" + k, {cls: "lab strong", text: n[0], x: X, y: Y + 60 + k * 34, delay: 1200 + k * 250}));
      }]]},
    {say: "Count them.", code: "tx freq, dtm(m) top(3)", len: 4000, frames: [
      [0, a => {
        ask(4, "Which words come up most?");
        answer(4, "People and government, across all 60.", 1700);
        const x0 = a.left + a.w * .34, max = a.w * .48;
        counts.forEach((c, i) => {
          const y = Y + (i - 1) * 64, w = max * c[1] / 592;
          put("lab" + i, {cls: "lab", text: c[0], size: 1.15, x: a.left + a.w * .18, y});
          put("bar" + i, {cls: "bar", x: x0, y, w: 0, h: 30, left: true});
          timers.push(setTimeout(() => { if (items.has("bar" + i)) put("bar" + i, {cls: "bar", x: x0, y, w, h: 30, left: true}); }, 250 + i * 200));
          put("num" + i, {cls: "num", text: c[1], x: x0 + w + 12, y, left: true, delay: 900 + i * 200});
        });
      }]]},
    {say: "See who says what.", code: 'tx keyness, dtm(m) by(party) ///\n    target("Democratic") ///\n    reference("Republican")', len: 4200, frames: [
      [0, a => {
        ask(5, "Which words set the two parties apart?");
        answer(5, "Democrats say democracy, Republicans law.", 1500);
        const rank = {"1": 0, "-1": 0}, top = Y - 100;
        put("dem", {cls: "party", text: "Democrats", color: "#0b5d1e", x: X + a.w * .22, y: top});
        put("rep", {cls: "party", text: "Republicans", color: "#3f3f4a", x: X - a.w * .22, y: top});
        sides.forEach((s, i) => {
          const k = rank[s[1]]++;
          put("side" + i, {cls: "chip " + (s[1] > 0 ? "dem" : "rep"), text: s[0], size: .8 + s[2] * 1.1, x: X + s[1] * a.w * .22, y: top + 70 + k * 68, delay: 200 + i * 180});
        });
      }]]},
    {say: "Let an AI model read them.", code: "tx llm code, provider(ollama) ///\n    model(llama3.1:8b-instruct-q4_0) ///\n    codebook(about.txt) generate(about) ///\n    categories(union war economy ideals)", len: 6000, frames: [
      [0, a => tiles(a, false)],
      [1400, a => tiles(a, true)]]},
    {say: "Then test it.", code: "tx stats, flesch\n. regress tx_flesch year", len: 6000, frames: [
      [0, a => {
        const x0 = a.left + a.w * (a.narrow ? .34 : .32), max = a.w * (a.narrow ? .46 : .5);
        put("q", {cls: "lab strong", text: "Did the speeches get easier to read?", x: X, y: Y - 170});
        periods.forEach((r, i) => {
          const y = Y - 128 + i * 38, w = max * r[1] / 60, late = 300 + i * 300;
          put("lab" + i, {cls: "lab", text: r[0], x: x0 - 12 - a.w * (a.narrow ? .3 : .22), y, left: true, delay: late});
          put("bar" + i, {cls: "bar", x: x0, y, w, h: 22, left: true, delay: late});
          put("num" + i, {cls: "num", text: r[1], x: x0 + w + 10, y, left: true, delay: late + 200});
        });
        put("truth", {cls: "lab strong", text: "Yes: about 20 points per century.", x: X, y: Y + 70, delay: 2200});
      }]]}
  ];

  function frame(step, k) {
    const a = area();
    used = new Set();
    step.frames[k][1](a);
    items.forEach((el, id) => {
      if (used.has(id)) return;
      items.delete(id);
      el.style.transitionDelay = "0ms"; el.style.opacity = 0;
      setTimeout(() => el.remove(), 600);
    });
  }
  // plays step i; with auto, the following ones too. still: draw its last frame only.
  function show(i, auto, frameNo) {
    at = i;
    const step = steps[at];
    timers.forEach(clearTimeout); timers = [];
    done = false; box.classList.remove("done", "end");
    dots.forEach((d, n) => { d.classList.remove("on"); d.classList.toggle("past", n < at); });
    void box.offsetWidth; dots[at].classList.add("on");
    if (say.textContent !== step.say) { say.textContent = step.say; say.classList.remove("in"); void say.offsetWidth; say.classList.add("in"); }
    code.textContent = step.code;
    // each command leads to its reference page, as everywhere on the site
    code.innerHTML = code.innerHTML.replace(/\btx (llm code|[a-z]+)/g, (m, c) => '<a class="cmdlink" href="reference/' + c.split(" ")[0] + '.html">' + m + "</a>");
    box.classList.toggle("held", !auto);
    box.style.setProperty("--len", step.len + "ms");
    const last = step.frames.length - 1;
    if (still || frameNo !== undefined) return frame(step, frameNo === undefined ? last : Math.min(frameNo, last));
    frame(step, 0);
    step.frames.slice(1).forEach((f, k) => timers.push(setTimeout(() => frame(step, k + 1), f[0])));
    if (auto) timers.push(setTimeout(() => {
      if (at < steps.length - 1) show(at + 1, true);
      else finish();
    }, step.len));
  }

  // the closing page: what it is and how to get it
  function finish() {
    done = true; timers.forEach(clearTimeout); timers = [];
    dots.forEach(d => { d.classList.remove("on"); d.classList.add("past"); });
    items.forEach((el, id) => { items.delete(id); el.style.opacity = 0; setTimeout(() => el.remove(), 600); });
    box.classList.add("done", "held", "end");
  }

  const toggle = box.querySelector(".codetoggle");
  toggle.addEventListener("click", () => {
    const open = box.classList.toggle("showcode");
    toggle.setAttribute("aria-expanded", open);
    toggle.textContent = open ? "Hide the Stata code" : "Show the Stata code";
  });
  dots.forEach((d, n) => d.addEventListener("click", () => show(n, !still)));
  again.addEventListener("click", () => show(0, !still));
  // #story-4 opens at step 4, #story-4-1 at its first frame
  const link = location.hash.match(/^#story-([1-9])(?:-([1-9]))?$/);
  let started = false;
  new IntersectionObserver(es => {
    seen = es[0].isIntersecting;
    if (!seen) { if (!done) timers.forEach(clearTimeout); return; }
    if (link) { if (!started && link[1] === "9") finish(); else if (!started) show(link[1] - 1, false, link[2] === undefined ? undefined : link[2] - 1); }
    else if (!started) show(0, !still);
    else if (!done) show(at, !still);
    started = true;
  }, {threshold: 0.35}).observe(box);
  let resize;
  addEventListener("resize", () => { clearTimeout(resize); resize = setTimeout(() => { if (started && stage.clientWidth !== W) show(at, false); }, 200); });
})();
