/* The graphs on the landing page build themselves when they come into view.
   Without this script, or with reduced motion, the finished graphs are simply shown. */
(function () {
  "use strict";
  if (!window.IntersectionObserver || !document.body.animate) return;
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

  var SVG = "http://www.w3.org/2000/svg";
  var ease = "cubic-bezier(.2,.8,.2,1)";
  function all(el, sel) { return Array.prototype.slice.call(el.querySelectorAll(sel)); }
  function num(el, a) { return parseFloat(el.getAttribute(a)); }
  /* a group of its own, so that moving an element never disturbs its own transform */
  function wrap(el) {
    var g = document.createElementNS(SVG, "g");
    g.style.transformBox = "fill-box";
    g.style.transformOrigin = "center";
    el.parentNode.insertBefore(g, el);
    g.appendChild(el);
    return g;
  }
  function move(el, from, delay, duration) {
    return el.animate([from, { opacity: 1, translate: "0px 0px", scale: "1" }],
      { delay: delay, duration: duration || 700, easing: ease, fill: "both" });
  }

  /* each maker returns { play: fn -> list of animations, idle: fn (optional) } */
  var makers = {
    cloud: function (fig, centre) {
      var box = fig.querySelector("svg").viewBox.baseVal;
      var words = all(fig, "svg text").map(function (t) {
        return { g: wrap(t), t: t, size: parseFloat(t.style.fontSize) || 0, x: num(t, "x"), y: num(t, "y") };
      });
      words.sort(function (a, b) { return b.size - a.size; });
      words.forEach(function (w) {
        w.g.addEventListener("mouseenter", function () {
          words.forEach(function (o) { o.t.style.opacity = o === w ? 1 : 0.18; });
        });
        w.g.addEventListener("mouseleave", function () {
          words.forEach(function (o) { o.t.style.opacity = 1; });
        });
      });
      return {
        play: function () {
          return words.map(function (w, i) {
            var from = { opacity: 0, translate: "0px 0px", scale: "0.1" };
            if (centre && w.size < 150 * 2 || centre && w.t.textContent !== "Democratic" && w.t.textContent !== "Republican") {
              from = { opacity: 0, translate: (box.width / 2 - w.x) + "px " + (box.height / 2 - w.y) + "px", scale: "0.3" };
            }
            return move(w.g, from, centre ? 150 + i * 22 : i * 24, centre ? 1100 : 600);
          });
        },
        idle: function () {
          var w = words[Math.floor(Math.random() * words.length)];
          w.g.animate([{ scale: "1" }, { scale: "1.25" }, { scale: "1" }], { duration: 900, easing: "ease-in-out" });
        }
      };
    },

    /* dots leave the zero line for their positions, then their intervals open */
    scale: function (fig) {
      var zero = all(fig, "svg text").filter(function (t) { return t.textContent === "0"; })[0];
      var x0 = zero ? num(zero, "x") : fig.querySelector("svg").viewBox.baseVal.width / 2;
      var dots = all(fig, "svg circle");
      var rows = dots.map(function (c) { return num(c, "cy"); })
        .filter(function (y, i, a) { return a.indexOf(y) === i; })
        .sort(function (a, b) { return a - b; });
      var colours = dots.map(function (c) { return (c.getAttribute("style").match(/fill:(#\w+)/) || [])[1]; });
      var whiskers = all(fig, "svg line").filter(function (l) {
        var s = l.getAttribute("style");
        return colours.some(function (c) { return c && s.indexOf("stroke:" + c) === 0; });
      });
      var d = dots.map(function (c) { return { g: wrap(c), x: num(c, "cx"), row: rows.indexOf(num(c, "cy")) }; });
      var w = whiskers.map(function (l) {
        var y = num(l, "y1"), row = 0;
        rows.forEach(function (r, i) { if (Math.abs(r - y) < Math.abs(rows[row] - y)) row = i; });
        return { g: wrap(l), row: row };
      });
      return {
        play: function () {
          return d.map(function (p) {
            return move(p.g, { opacity: 0, translate: (x0 - p.x) + "px 0px", scale: "1" }, p.row * 70, 1100);
          }).concat(w.map(function (l) {
            return move(l.g, { opacity: 0, translate: "0px 0px", scale: "0" }, 900 + l.row * 70, 500);
          }));
        }
      };
    },

    /* documents start in a heap and find their neighbours */
    map: function (fig) {
      var box = fig.querySelector("svg").viewBox.baseVal;
      var dots = all(fig, "svg circle").filter(function (c) { return num(c, "cy") < box.height * 0.88; });
      var labels = all(fig, "svg text").filter(function (t) { return /fill:#(0b5d1e|3f3f4a)/i.test(t.getAttribute("style")); });
      var moving = [], seed = 7;
      function random() { seed = (seed * 16807) % 2147483647; return seed / 2147483647; }
      var points = {};
      dots.forEach(function (c) {
        var x = num(c, "cx"), y = num(c, "cy"), key = x + " " + y;
        if (!points[key]) points[key] = { x: x, y: y, dx: box.width * (0.35 + 0.3 * random()) - x, dy: box.height * (0.3 + 0.35 * random()) - y };
        moving.push({ g: wrap(c), p: points[key] });
      });
      var names = labels.map(function (t) {
        var x = num(t, "x"), y = num(t, "y"), best = null, far = Infinity;
        Object.keys(points).forEach(function (k) {
          var p = points[k], dist = Math.pow(p.x - x, 2) + Math.pow(p.y - y, 2);
          if (dist < far) { far = dist; best = p; }
        });
        return { g: wrap(t), p: best };
      });
      return {
        play: function () {
          return moving.map(function (m, i) {
            return m.g.animate([
              { opacity: 0, translate: m.p.dx + "px " + m.p.dy + "px" },
              { opacity: 1, translate: m.p.dx + "px " + m.p.dy + "px", offset: 0.2 },
              { opacity: 1, translate: "0px 0px" }
            ], { duration: 2400, easing: "ease-in-out", fill: "both" });
          }).concat(names.map(function (n, i) {
            return move(n.g, { opacity: 0, translate: "0px 0px", scale: "1" }, 2300 + i * 30, 300);
          }));
        }
      };
    },

    bars: function (fig) {
      var rows = all(fig, ".fr").map(function (r) {
        return { bar: r.querySelector("i"), n: r.querySelector("b"), value: parseInt(r.querySelector("b").textContent, 10) };
      });
      var run = 0;
      return {
        play: function () {
          var me = ++run;
          return rows.map(function (r, i) {
            var delay = i * 450, start = null;
            r.n.textContent = "0";
            function count(now) {
              if (me !== run) return;
              if (start === null) start = now + delay;
              var f = Math.max(0, Math.min(1, (now - start) / 900));
              r.n.textContent = Math.round(r.value * (1 - Math.pow(1 - f, 3)));
              if (f < 1) requestAnimationFrame(count);
            }
            requestAnimationFrame(count);
            return r.bar.animate([{ width: "0%" }, { width: r.bar.style.width }],
              { delay: delay, duration: 900, easing: ease, fill: "backwards" });
          });
        }
      };
    },

    /* a small working picture of the coding page: a message, a key press, the next one */
    coder: function (fig) {
      // sentences from US inaugural addresses, as they stand there
      var cases = [
        ["We wish peace, but we wish the peace of justice, the peace of righteousness.", 0],
        ["We are stricken by no plague of locusts.", 1],
        ["Our international policy is always to promote peace.", 0],
        ["We know that self-government is difficult.", 1],
        ["These resources are amply sufficient to bring the war to an honorable issue.", 0],
        ["We must act, knowing that our work will be imperfect.", 1]
      ];
      fig.innerHTML = '<div class="coder" role="img" aria-label="The coding page: one sentence, two category keys, progress">' +
        '<div class="chead"><b>Hand coding</b><span class="ccount"></span></div><div class="cbar"><i></i></div>' +
        '<p class="cmsg"></p><div class="ckeys"><span><kbd>1</kbd> war or peace</span><span><kbd>2</kbd> other</span></div></div>';
      var msg = fig.querySelector(".cmsg"), keys = all(fig, ".ckeys span"), bar = fig.querySelector(".cbar i"),
        count = fig.querySelector(".ccount"), i = 0, done = 41, timer = null;
      function show() {
        msg.textContent = cases[i][0];
        count.textContent = done + " of 300 coded";
        bar.style.width = (done / 3) + "%";
        keys.forEach(function (k) { k.classList.remove("hit"); });
        msg.animate([{ opacity: 0, translate: "30px 0px" }, { opacity: 1, translate: "0px 0px" }], { duration: 350, easing: ease });
      }
      function step() {
        keys[cases[i][1]].classList.add("hit");
        timer = setTimeout(function () {
          i = (i + 1) % cases.length;
          done = done < 299 ? done + 1 : 41;
          show();
          timer = setTimeout(step, 1500);
        }, 500);
      }
      return {
        play: function () { clearTimeout(timer); show(); timer = setTimeout(step, 1500); return []; },
        stop: function () { clearTimeout(timer); }
      };
    },

    /* the commands are typed, the results appear line by line */
    type: function (fig) {
      var text = fig.textContent, timer = null;
      var lines = text.split("\n");
      return {
        play: function () {
          clearTimeout(timer);
          fig.style.minHeight = fig.offsetHeight + "px";
          var out = [], n = 0, c = 0;
          fig.textContent = "";
          (function next() {
            if (n >= lines.length) return;
            var line = lines[n], command = line.indexOf(". ") === 0;
            if (command && c < line.length) {
              c += 1;
              fig.textContent = out.concat(line.slice(0, c)).join("\n");
              timer = setTimeout(next, 28);
            } else {
              out.push(line); n += 1; c = 0;
              fig.textContent = out.join("\n");
              timer = setTimeout(next, command ? 450 : 170);
            }
          })();
          return [];
        },
        stop: function () { clearTimeout(timer); fig.textContent = text; }
      };
    }
  };
  makers.split = function (fig) { return makers.cloud(fig, true); };

  all(document, "[data-live]").forEach(function (fig) {
    var thing = makers[fig.getAttribute("data-live")](fig), running = [], idle = null, on = false;
    var holds = fig.querySelector("svg") || fig.classList.contains("found");
    if (holds) fig.style.visibility = "hidden";
    function stop() {
      on = false;
      clearInterval(idle);
      running.forEach(function (a) { a.cancel(); });
      running = [];
      if (thing.stop) thing.stop();
      if (holds) fig.style.visibility = "hidden";
    }
    function play() {
      stop();
      on = true;
      fig.style.visibility = "";
      running = thing.play();
      if (thing.idle) idle = setInterval(function () { if (!document.hidden) thing.idle(); }, 1400);
    }
    /* start when a third is in view; wind back only once it has left the screen */
    new IntersectionObserver(function (e) {
      var seen = e[e.length - 1];
      if (seen.intersectionRatio >= 0.35 && !on) play();
      else if (!seen.isIntersecting && on) stop();
    }, { threshold: [0, 0.35] }).observe(fig);
    fig.addEventListener("click", play);
  });
})();
