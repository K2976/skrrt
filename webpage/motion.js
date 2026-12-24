// All movement on the home page. Without this file, or with Reduce Motion on,
// the page simply shows the finished picture.
if (document.documentElement.classList.contains("motion")) {
  const clamp = (n) => Math.min(1, Math.max(0, n));
  const find = (selector) => document.querySelector(selector);

  /* 1. The car drives in, drifts through the turn and lays the tyre mark.
     The road is a line, a quarter circle and a line, as drawn in index.html. */
  const LINE = 2480, RADIUS = 120, ARC = (RADIUS * Math.PI) / 2, END = LINE + ARC + 138;
  const skid = find(".skid svg"), car = find("#car-hero"), ink = find("#ink path");
  let driving = false;

  function pointAt(distance) {
    if (distance < LINE) return [distance - 2600, 64, 0];
    if (distance > LINE + ARC) return [0, 184 + distance - LINE - ARC, 90];
    const angle = (distance - LINE) / RADIUS;
    return [RADIUS * (Math.sin(angle) - 1), 184 - RADIUS * Math.cos(angle), (angle * 180) / Math.PI];
  }

  function puff(layer, x, y, size = 1) {
    const smoke = document.createElementNS("http://www.w3.org/2000/svg", "circle");
    smoke.setAttribute("r", 15 * size);
    layer.append(smoke);
    const at = (dx, dy, grow) => `translate(${x + dx * size}px, ${y + dy * size}px) scale(${grow})`;
    smoke.animate(
      [
        { transform: at(0, 0, 0.5), opacity: 0.85 },
        { transform: at(Math.random() * 60 - 10, -20 - Math.random() * 45, 2.2 + Math.random() * 1.6), opacity: 0 },
      ],
      { duration: 900 + Math.random() * 500, easing: "cubic-bezier(.2,.7,.3,1)" },
    ).onfinish = () => smoke.remove();
  }

  function drive() {
    if (driving) return;
    driving = true;
    const scale = skid.getBoundingClientRect().height / 322;
    const start = Math.max(0, END - (skid.getBoundingClientRect().left / scale + 350));
    let began, lastPuff = 0;
    requestAnimationFrame(function frame(now) {
      began ??= now;
      const time = clamp((now - began) / 2100);
      const distance = start + (END - start) * (1 - (1 - time) ** 2.3);
      const [x, y, heading] = pointAt(distance);
      const drift = 30 * Math.sin(Math.PI * clamp((distance - LINE + 90) / (ARC + 190)));
      // Turning around the front wheels makes the back slide out.
      car.setAttribute("transform", `translate(${x} ${y}) rotate(${heading}) translate(58 0) rotate(${drift}) translate(-58 0)`);
      car.style.setProperty("--brake", distance > LINE - 420 ? 1 : 0);
      ink.style.strokeDashoffset = END - distance;
      skid.style.visibility = "visible";
      if (drift > 4 && now - lastPuff > 42) {
        lastPuff = now;
        const back = ((heading + drift) * Math.PI) / 180;
        for (const side of [-34, 34]) {
          puff(find("#smoke"), x - 70 * Math.cos(back) - side * Math.sin(back), y - 70 * Math.sin(back) + side * Math.cos(back));
        }
      }
      if (time < 1) return requestAnimationFrame(frame);
      driving = false;
    });
    // The window gives a little when the car slides under it.
    find(".window").animate(
      { transform: ["none", "translateY(9px) rotate(0.25deg)", "translateY(-3px)", "none"] },
      { duration: 620, delay: 1450, easing: "ease-out" },
    );
  }
  document.fonts.ready.then(drive);
  car.addEventListener("click", drive);

  /* 2. The small roads in the demo. Each trip plays once, after a change. */
  const demo = find("#demo"), rows = [...demo.querySelectorAll("fieldset")];
  const shown = new Map(rows.map((row) => [row, row.dataset.road]));

  async function trip(row, delay = 0) {
    const small = row.querySelector(".mini"), gate = row.querySelector(".gate"), tunnel = row.querySelector(".tunnel");
    for (const part of [small, gate, tunnel]) part.getAnimations().forEach((a) => a.cancel());
    const kind = row.dataset.road, stop = getComputedStyle(small).left;
    row.classList.toggle("arriving", kind === "tunnel");

    if (kind === "tunnel") {
      // Stop where the tunnel hides the car and its plate, change there, drive out.
      const plate = parseFloat(getComputedStyle(small, "::before").width) || 0;
      const inside = tunnel.offsetLeft + (tunnel.offsetWidth - small.offsetWidth + (plate && plate + 20)) / 2 + "px";
      const enter = small.animate({ left: ["-3rem", inside] }, { duration: 750, delay, fill: "both", easing: "cubic-bezier(.4,.1,.5,1)" });
      if (!(await enter.finished.catch(() => null))) return; // a newer trip took over
      row.classList.remove("arriving");
      const flash = { background: "#ffc21a", color: "#000" }, dark = { background: "#000", color: "#ffc21a" };
      tunnel.animate([dark, flash, dark, flash, dark], { duration: 460 });
      small.animate({ left: [inside, stop] }, { duration: 850, delay: 300, fill: "backwards", easing: "cubic-bezier(.5,0,.25,1)" });
      enter.cancel();
      return;
    }

    const free = kind === "open";
    small.animate({ left: ["-3rem", stop] }, {
      duration: free ? 1250 : 700,
      delay,
      fill: "backwards",
      easing: free ? "cubic-bezier(.45,.05,.3,1)" : "cubic-bezier(.2,.8,.3,1.12)",
    });
    if (!free) {
      gate.animate(
        { rotate: ["0deg", "0deg", "9deg", "-5deg", "2deg", "0deg"] },
        { duration: 1000, delay },
      );
    }
  }
  demo.addEventListener("change", () => {
    let turn = 0;
    for (const row of rows) {
      if (shown.get(row) === row.dataset.road) continue;
      shown.set(row, row.dataset.road);
      trip(row, 90 * turn++);
    }
  });
  for (const row of rows) {
    row.addEventListener("pointerenter", (event) => {
      if (event.pointerType === "mouse" && !row.querySelector(".mini").getAnimations().length) trip(row);
    });
  }

  /* 3. Things that move once, when they first come into view. */
  const watcher = new IntersectionObserver((entries) => {
    for (const { isIntersecting, target } of entries) {
      if (!isIntersecting) continue;
      watcher.unobserve(target);
      target.classList.add("seen");
      if (target === demo) rows.forEach((row, i) => trip(row, 250 + 160 * i));
    }
  }, { threshold: 0.35 });
  document.querySelectorAll("h2, .choices div, .signs li, #disk, #demo").forEach((el) => watcher.observe(el));

  /* 4. The car on the dark road follows the scroll. It brakes when you stop. */
  const road = find("#how"), lane = find(".lane"), steps = road.querySelectorAll("li");
  let idle, waiting = false;
  function follow() {
    waiting = false;
    const box = road.getBoundingClientRect();
    const done = clamp((innerHeight * 0.85 - box.top) / (box.height + innerHeight * 0.35));
    lane.style.setProperty("--done", done);
    steps.forEach((step, i) => step.classList.toggle("ahead", done < 0.12 + i * 0.3));
  }
  addEventListener("scroll", () => {
    lane.style.setProperty("--brake", 0);
    clearTimeout(idle);
    idle = setTimeout(() => lane.style.setProperty("--brake", 1), 140);
    if (!waiting) requestAnimationFrame(follow);
    waiting = true;
  }, { passive: true });
  addEventListener("resize", follow);
  follow();

  /* 5. The car at the end of the page. It drives to the pointer, slides when it
     turns, and the letters make room for it. */
  const field = find("#play"), sheet = field.querySelector("canvas"), pen = sheet.getContext("2d");
  const toy = field.querySelector(".car"), dust = field.querySelector(".smoke");
  const word = field.querySelector(".loud"), letters = [...word.children];
  const LIFE = 9000; // how long a tyre mark stays, in ms
  const auto = { x: -160, y: 0, vx: 0, vy: 0, heading: 0 };
  let size = 0.5, goal = null, spin = 0, spun = null, marks = [], wheels = null;
  let running = false, visible = false, before = 0, lastDust = 0, shape = null, stretch = null;

  // Width of every letter at its narrowest and widest, so the word can always
  // fill the same line while single letters grow and shrink.
  function measure() {
    const box = field.getBoundingClientRect(), dots = Math.min(2, devicePixelRatio);
    size = clamp(box.width / 1500) * 0.32 + 0.24;
    sheet.width = box.width * dots;
    sheet.height = box.height * dots;
    pen.setTransform(dots, 0, 0, dots, 0, 0);
    for (const letter of letters) letter.style.cssText = "";
    const at = (width) => letters.map((letter) => {
      letter.style.fontStretch = width + "%";
      return letter.getBoundingClientRect().width;
    });
    const narrow = at(50), wide = at(150);
    for (const letter of letters) letter.style.cssText = "";
    const line = word.getBoundingClientRect();
    shape = { narrow, wide, full: letters.reduce((sum, el) => sum + el.getBoundingClientRect().width, 0), top: line.top - box.top, height: line.height };
    const rest = letters.map((el) => (parseFloat(getComputedStyle(el).fontStretch) - 50) / 100);
    stretch = { rest, now: stretch?.now ?? [...rest] };
  }

  const near = (angle) => Math.atan2(Math.sin(angle), Math.cos(angle));

  function move(dt, now) {
    let slide = 0;
    if (spin > 0) {
      // A donut: a tight circle with the nose pointing in.
      spin -= dt;
      const angle = spun.angle + (spun.time - spin) * 7.2, reach = 105 * size;
      const x = spun.x + Math.cos(angle) * reach, y = spun.y + Math.sin(angle) * reach;
      auto.vx = (x - auto.x) / dt;
      auto.vy = (y - auto.y) / dt;
      auto.heading += near(angle + Math.PI / 2 + 0.6 - auto.heading) * Math.min(1, dt * 14);
      auto.x = x;
      auto.y = y;
      slide = 400;
      if (spin <= 0) goal = null;
    } else {
      const dx = goal ? goal.x - auto.x : 0, dy = goal ? goal.y - auto.y : 0, far = Math.hypot(dx, dy);
      const speed = Math.hypot(auto.vx, auto.vy), go = far > 80 * size;
      if (go) {
        const turn = near(Math.atan2(dy, dx) - auto.heading), most = 7 * clamp(speed / 160 + 0.35) * dt;
        auto.heading += Math.max(-most, Math.min(most, turn));
      }
      const cos = Math.cos(auto.heading), sin = Math.sin(auto.heading);
      let ahead = auto.vx * cos + auto.vy * sin, aside = auto.vy * cos - auto.vx * sin;
      if (go) ahead += 3600 * size * dt;
      ahead *= Math.exp(-(go ? (far < 260 * size ? 4.5 : 1.9) : 7) * dt);
      aside *= Math.exp(-(go ? 3.4 : 8) * dt);
      auto.vx = ahead * cos - aside * sin;
      auto.vy = ahead * sin + aside * cos;
      auto.x += auto.vx * dt;
      auto.y += auto.vy * dt;
      slide = Math.abs(aside) + (go ? 0 : Math.max(0, ahead - 120));
    }

    const cos = Math.cos(auto.heading), sin = Math.sin(auto.heading);
    const rear = [-34, 34].map((side) => [auto.x + (-62 * cos - side * sin) * size, auto.y + (-62 * sin + side * cos) * size]);
    if (wheels && slide > 70 * size) {
      rear.forEach(([x, y], i) => marks.push([...wheels[i], x, y, now, Math.min(1, slide / (260 * size))]));
      if (marks.length > 1100) marks.splice(0, marks.length - 1100);
    }
    wheels = rear;
    if (slide > 230 * size && now - lastDust > 55) {
      lastDust = now;
      for (const [x, y] of rear) puff(dust, x, y, size * 1.3);
    }
    toy.style.visibility = "visible";
    toy.style.setProperty("--brake", goal || spin > 0 ? 0 : 1);
    toy.setAttribute("transform", `translate(${auto.x} ${auto.y}) scale(${size}) rotate(${(auto.heading * 180) / Math.PI})`);
  }

  function draw(now) {
    pen.clearRect(0, 0, sheet.width, sheet.height);
    marks = marks.filter((mark) => now - mark[4] < LIFE);
    pen.strokeStyle = "#ffc21a";
    // First the rubber, then a groove down the middle of it.
    for (const [mode, width] of [["source-over", 27], ["destination-out", 3]]) {
      pen.globalCompositeOperation = mode;
      pen.lineWidth = width * size;
      for (const [x1, y1, x2, y2, time, dark] of marks) {
        // A little overlap, so no gaps show between two pieces.
        const long = Math.hypot(x2 - x1, y2 - y1) || 1, ex = ((x2 - x1) / long) * 0.8, ey = ((y2 - y1) / long) * 0.8;
        pen.globalAlpha = mode === "source-over" ? dark * Math.min(1, (LIFE - now + time) / 2500) : 1;
        pen.beginPath();
        pen.moveTo(x1 - ex, y1 - ey);
        pen.lineTo(x2 + ex, y2 + ey);
        pen.stroke();
      }
    }
    pen.globalCompositeOperation = "source-over";
  }

  function shapeLetters(dt) {
    const { narrow, wide, full, top, height } = shape;
    const close = clamp(1.25 - Math.abs(auto.y - top - height / 2) / height); // 1 on the word, 0 far away
    const left = word.offsetLeft;
    let edge = 0;
    const pull = letters.map((letter, i) => {
      const width = narrow[i] + (wide[i] - narrow[i]) * stretch.now[i], middle = left + edge + width / 2;
      edge += width;
      return Math.exp(-(((auto.x - middle) / (full * 0.13)) ** 2)) * close;
    });
    // Find how wide the other letters may be for the word to keep its length.
    const wish = (base) => pull.map((p, i) => clamp((stretch.rest[i] + base) * (1 - close) + base * close + p * 1.5));
    let low = -2, high = 2;
    for (let round = 0; round < 14; round++) {
      const middle = (low + high) / 2;
      const sum = wish(middle).reduce((total, t, i) => total + narrow[i] + (wide[i] - narrow[i]) * t, 0);
      if (sum > full) high = middle;
      else low = middle;
    }
    const aim = wish(low), lean = Math.max(-16, Math.min(16, auto.vx / 45)), ease = 1 - Math.exp(-13 * dt);
    letters.forEach((letter, i) => {
      stretch.now[i] += (aim[i] - stretch.now[i]) * ease;
      letter.style.fontStretch = 50 + stretch.now[i] * 100 + "%";
      letter.style.transform = `scaleY(${1 - 0.3 * pull[i]}) skewX(${-lean * pull[i]}deg)`;
    });
    return Math.max(...aim.map((t, i) => Math.abs(t - stretch.now[i])));
  }

  function play(now) {
    const dt = Math.min(0.033, (now - before) / 1000 || 0.016);
    before = now;
    move(dt, now);
    draw(now);
    const unsettled = shapeLetters(dt);
    const resting = Math.hypot(auto.vx, auto.vy) < 3 && spin <= 0 && unsettled < 0.004;
    if (visible && !(resting && !marks.length)) return requestAnimationFrame(play);
    running = false;
  }
  function wake() {
    if (running || !visible || !shape) return;
    running = true;
    before = performance.now();
    requestAnimationFrame(play);
  }
  function donut() {
    if (spin > 0) return;
    // Keep the whole circle on the yellow.
    const room = 190 * size, box = field.getBoundingClientRect();
    const x = Math.max(room, Math.min(box.width - room, auto.x));
    const y = Math.max(room, Math.min(box.height - room, auto.y));
    const angle = Math.atan2(auto.y - y, auto.x - x) || auto.heading - Math.PI / 2;
    spun = { x, y, angle, time: 2.1 };
    spin = spun.time;
    wheels = null;
    wake();
  }

  field.addEventListener("pointermove", (event) => {
    const box = field.getBoundingClientRect();
    goal = { x: event.clientX - box.left, y: event.clientY - box.top };
    wake();
  });
  field.addEventListener("pointerleave", () => (goal = null));
  field.addEventListener("click", (event) => {
    if (!event.target.closest("a, button")) donut();
  });
  find("#donut").addEventListener("click", donut);

  document.fonts.ready.then(() => {
    measure();
    let first = true;
    new ResizeObserver(() => {
      measure();
      wake();
    }).observe(field);
    new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      if (visible && first && shape) {
        // It shows what it can do before you touch it.
        first = false;
        auto.y = shape.top + shape.height * 0.62;
        auto.x = -160 * size;
        goal ??= { x: field.clientWidth * 0.8, y: auto.y };
      }
      wake();
    }, { threshold: 0.45 }).observe(word);
  });
}
