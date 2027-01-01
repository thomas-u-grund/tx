"use strict";
document.addEventListener("click", function (e) {
  const b = e.target.closest("button.copy");
  if (!b) return;
  navigator.clipboard.writeText(b.dataset.copy).then(
    function () { const t = b.textContent; b.textContent = "Copied"; setTimeout(function () { b.textContent = t; }, 1500); },
    function () { b.textContent = "Select and copy by hand"; });
});

// plain command boxes get a copy button too
document.querySelectorAll("pre.plain").forEach(function (pre) {
  const b = document.createElement("button");
  b.type = "button"; b.className = "copy"; b.textContent = "Copy";
  b.dataset.copy = pre.textContent.split("\n").map(l => l.replace(/^\. /, "")).join("\n").trim();
  const box = document.createElement("div");
  box.className = "plainbox";
  pre.before(box); box.append(pre, b);
});

// "On this page"
(function () {
  if (document.body.classList.contains("home")) return;
  const heads = [...document.querySelectorAll(".main-content main h2[id], .main-content main h2")].filter((h, i, a) => a.indexOf(h) === i && h.id);
  if (heads.length < 3) return;
  const nav = document.createElement("nav");
  nav.className = "rail";
  nav.innerHTML = "<b>On this page</b>";
  heads.forEach(function (h) {
    const a = document.createElement("a");
    a.href = "#" + h.id; a.textContent = h.textContent.trim();
    nav.append(a);
  });
  document.body.append(nav);
  const place = function () {
    const right = document.querySelector(".main-content").getBoundingClientRect().right;
    nav.style.display = innerWidth - right >= 200 ? "block" : "none";
    nav.style.left = right + 16 + "px";
    nav.style.width = Math.min(220, innerWidth - right - 28) + "px";
  };
  addEventListener("resize", place); place();
  const mark = function () {
    let on = 0;
    heads.forEach((h, i) => { if (h.getBoundingClientRect().top < 140) on = i; });
    nav.querySelectorAll("a").forEach((a, i) => a.classList.toggle("on", i === on));
  };
  addEventListener("scroll", mark, {passive: true}); mark();
})();

// landing page: falling words; every third column is words of the US inaugural addresses, the others terms of text analysis
(function () {
  const c = document.getElementById("rain");
  if (!c) return;
  const x = c.getContext("2d"), still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const list = ("token tokenizer corpus document vocabulary stopword stemming lemma ngram bigram trigram collocation " +
    "concordance kwic dtm tfidf bm25 zipf entropy keyness loglikelihood chi2 pmi dispersion readability " +
    "flesch lexical ttr lda stm ctm biterm coherence perplexity wordfish wordscores scaling embedding " +
    "vector cosine word2vec transformer attention encoder bert gguf finetune zeroshot prompt llm ner pos " +
    "tagger parser dependency treebank sentiment polarity lexicon dictionary codebook kappa alpha " +
    "precision recall f1 accuracy crossval bayes logit lasso svm softmax cluster kmeans dendrogram " +
    "network centrality similarity jaccard levenshtein shingle dedup ocr unicode utf8 regex normalise " +
    "hyphenation syllable anova ppi dsl bootstrap gibbs variational dirichlet prior posterior likelihood " +
    "gradient epoch seed holdout goldset annotate").split(" ");
  // frequent words of the inaugural addresses, as in the word cloud further down
  const said = ("people government us nation world great states country america american peace freedom liberty justice " +
    "constitution union congress citizens law democracy spirit hope war power public nations history duty " +
    "together free today new").split(" ");
  const ROW = 19, from = a => () => a[Math.random() * a.length | 0], terms = from(list), speech = from(said);
  let W, H, cw, cols = [], rows = 0, last = 0, textEdge = 0, seen = true;
  function size() {
    const r = c.getBoundingClientRect(), d = window.devicePixelRatio || 1;
    W = r.width; H = r.height; c.width = W * d; c.height = H * d; x.setTransform(d, 0, 0, d, 0, 0);
    const n = Math.max(3, Math.round(W / 96));
    cw = W / n; rows = Math.ceil(H / ROW) + 1;
    textEdge = document.querySelector(".hero-text").getBoundingClientRect().right - r.left;
    cols = Array.from({length: n}, (_, i) => (i % 3 === 2 ? speech : terms)).map(pick => ({
      pick, words: Array.from({length: rows}, pick), hot: new Map(),
      drops: [0, 1].map(k => ({y: Math.random() * rows + k * rows * 0.6, v: 3 + Math.random() * 8, len: 9 + Math.random() * 16 | 0}))
    }));
  }
  function draw(dt, now) {
    x.clearRect(0, 0, W, H);
    x.textAlign = "center";
    cols.forEach((col, i) => {
      const cx = (i + 0.5) * cw;
      // quieter behind the headline, so that it stays easy to read
      const quiet = W < 900 ? 0.28 : cx < textEdge ? 0.2 : cx < textEdge + 160 ? 0.2 + 0.8 * (cx - textEdge) / 160 : 1;
      const lit = new Array(rows).fill(0), head = new Set();
      for (const p of col.drops) {
        p.y += p.v * dt;
        if (p.y - p.len > rows) { p.y = -Math.random() * rows * 0.5; p.v = 3 + Math.random() * 8; }
        const top = Math.floor(p.y);
        head.add(top);
        for (let k = 0; k < p.len; k++) if (top - k >= 0 && top - k < rows) lit[top - k] = Math.max(lit[top - k], 1 - k / p.len);
      }
      if (Math.random() < dt * 4) col.words[Math.random() * rows | 0] = col.pick();
      if (Math.random() < dt * 0.25) col.hot.set(Math.random() * rows | 0, now + 1600);
      for (let j = 0; j < rows; j++) {
        const hot = col.hot.get(j) > now;
        x.font = (hot || head.has(j) ? "700 " : "400 ") + "13px ui-monospace, Menlo, Consolas, monospace";
        x.fillStyle = hot ? "#ffffff" : head.has(j) ? "#d8ffd8" : "#00e038";
        x.globalAlpha = quiet * (hot ? 1 : 0.09 + 0.8 * lit[j]);
        x.fillText(col.words[j], cx, j * ROW + 14);
      }
    });
    x.globalAlpha = 1;
  }
  function tick(now) {
    if (seen && now - last > 45) { draw(Math.min(0.1, (now - last) / 1000), now); last = now; }
    requestAnimationFrame(tick);
  }
  addEventListener("resize", () => { size(); if (still) draw(0, 0); });
  new IntersectionObserver(e => { seen = e[0].isIntersecting; }).observe(c);
  size(); draw(0, 0);
  if (!still) requestAnimationFrame(tick);
})();

// code boxes: the button says what a click will do
document.querySelectorAll("details.codebox").forEach(d => {
  const s = d.querySelector("summary");
  d.addEventListener("toggle", () => { s.textContent = d.open ? "Hide the Stata code" : "Show the Stata code"; });
});
