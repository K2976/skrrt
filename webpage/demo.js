// The same table the app uses: one rule, one VPN state, one result.
function outcome(rule, vpnOn) {
  if (rule === "Block") return { road: "blocked", text: "No connections at all" };
  if (rule === "VPN") {
    return vpnOn
      ? { road: "tunnel", text: "Goes through the VPN" }
      : { road: "closed", text: "No internet until the VPN is back" };
  }
  return { road: "open", text: vpnOn ? "Skips the VPN, uses normal Wi-Fi" : "Uses normal Wi-Fi" };
}

if (typeof module !== "undefined") {
  module.exports = { outcome };
} else {
  const demo = document.getElementById("demo");
  demo.addEventListener("change", () => {
    const vpnOn = demo.elements.vpn.checked;
    for (const row of demo.querySelectorAll("fieldset")) {
      const { road, text } = outcome(row.querySelector("input:checked").value, vpnOn);
      const result = row.querySelector("output");
      row.dataset.road = road;
      // Only touch rows that changed, so screen readers do not repeat the rest.
      if (result.textContent !== text) result.textContent = text;
    }
  });
}
