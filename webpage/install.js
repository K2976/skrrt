// The practice installer: drag the icon onto the folder, or just press it.
{
  const disk = document.getElementById("disk");
  const icon = disk.querySelector(".drag"), folder = disk.querySelector(".folder");
  const result = disk.querySelector(".result"), ask = result.textContent;
  const calm = matchMedia("(prefers-reduced-motion: reduce)");
  let from = null, moved = false, busy = false;

  const middle = (el) => {
    const box = el.getBoundingClientRect();
    return [box.left + box.width / 2, box.top + box.height / 2];
  };
  const gap = () => {
    const [ax, ay] = middle(icon.firstElementChild), [bx, by] = middle(folder.firstElementChild);
    return [bx - ax, by - ay];
  };
  const glide = (frames, duration, easing) =>
    icon.animate(frames, { duration: calm.matches ? 0 : duration, easing, fill: "forwards" }).finished;

  async function install() {
    busy = true;
    const here = icon.style.transform || "translate(0px, 0px)";
    const base = here.match(/-?[\d.]+/g).map(Number), [dx, dy] = gap();
    const inside = `translate(${base[0] + dx}px, ${base[1] + dy}px)`;
    folder.classList.add("near");
    await glide({ transform: [here, inside] }, moved ? 160 : 620, "cubic-bezier(.5,-.2,.3,1)");
    await glide({ transform: [`${inside} scale(1)`, `${inside} scale(0)`] }, 240, "ease-in");
    folder.classList.remove("near");
    if (!calm.matches) {
      folder.animate({ transform: ["none", "scale(1.16, .84)", "scale(.94, 1.08)", "none"] }, { duration: 420, easing: "ease-out" });
    }
    result.textContent = "Done. On your Mac it is the same move.";
    setTimeout(() => {
      icon.style.transform = "";
      icon.getAnimations().forEach((animation) => animation.cancel());
      if (!calm.matches) icon.animate({ transform: ["scale(0)", "scale(1.1)", "none"] }, { duration: 380, easing: "ease-out" });
      result.textContent = ask;
      busy = false;
    }, 2600);
  }

  icon.addEventListener("pointerdown", (event) => {
    if (busy || event.button) return;
    from = [event.clientX, event.clientY];
    moved = false;
    icon.setPointerCapture(event.pointerId);
  });
  icon.addEventListener("pointermove", (event) => {
    if (!from) return;
    const x = event.clientX - from[0], y = event.clientY - from[1];
    moved ||= Math.hypot(x, y) > 6;
    if (!moved) return;
    icon.style.transform = `translate(${x}px, ${y}px)`;
    folder.classList.toggle("near", Math.hypot(...gap()) < 75);
  });
  const release = () => {
    if (!from) return;
    from = null;
    if (!moved) return;
    if (folder.classList.contains("near")) return install();
    const here = icon.style.transform;
    icon.style.transform = "";
    if (!calm.matches) icon.animate({ transform: [here, "none"] }, { duration: 450, easing: "cubic-bezier(.3,1.5,.5,1)" });
  };
  icon.addEventListener("pointerup", release);
  icon.addEventListener("pointercancel", release);
  // A plain press works too, which also covers the keyboard.
  icon.addEventListener("click", () => {
    if (!busy && !moved) install();
    moved = false;
  });
}
