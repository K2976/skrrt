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

  function puff(x, y) {
    const smoke = document.createElementNS("http://www.w3.org/2000/svg", "circle");
    smoke.setAttribute("r", 15);
    find("#smoke").append(smoke);
    const at = (dx, dy, size) => `translate(${x + dx}px, ${y + dy}px) scale(${size})`;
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
          puff(x - 70 * Math.cos(back) - side * Math.sin(back), y - 70 * Math.sin(back) + side * Math.cos(back));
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

  function trip(row, delay = 0) {
    const small = row.querySelector(".mini"), gate = row.querySelector(".gate");
    if (small.getAnimations().length) small.getAnimations().forEach((a) => a.cancel());
    const stop = getComputedStyle(small).left;
    const free = row.dataset.road === "open" || row.dataset.road === "tunnel";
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
  document.querySelectorAll("h2, .choices div, .loud, #demo").forEach((el) => watcher.observe(el));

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
}
