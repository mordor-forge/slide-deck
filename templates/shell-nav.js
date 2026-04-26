(function () {
  "use strict";

  var sections = document.querySelectorAll("section");
  var svgs = document.querySelectorAll("svg[data-marpit-svg]");
  var total = sections.length;
  if (total === 0) return;

  // --- Hide Marp's on-screen controls ---
  var style = document.createElement("style");
  style.textContent =
    ".bespoke-marp-osc{display:none!important}" +
    "@keyframes sd-fadeUp{from{opacity:0;transform:translateY(16px)}to{opacity:1;transform:translateY(0)}}" +
    "svg.bespoke-marp-active section>*{animation:sd-fadeUp .4s ease both}" +
    "svg.bespoke-marp-active section>:nth-child(2){animation-delay:.05s}" +
    "svg.bespoke-marp-active section>:nth-child(3){animation-delay:.1s}" +
    "svg.bespoke-marp-active section>:nth-child(4){animation-delay:.15s}" +
    "svg.bespoke-marp-active section>:nth-child(5){animation-delay:.2s}" +
    "svg.bespoke-marp-active section>:nth-child(6){animation-delay:.25s}" +
    "svg.bespoke-marp-active section>:nth-child(7){animation-delay:.3s}" +
    "svg.bespoke-marp-active section>:nth-child(8){animation-delay:.35s}";
  document.head.appendChild(style);

  // --- Notes panel ---
  var notesPanel = document.createElement("div");
  notesPanel.id = "sd-notes-panel";
  notesPanel.style.cssText =
    "position:fixed;bottom:48px;right:16px;width:360px;max-height:50vh;" +
    "overflow-y:auto;background:rgba(24,24,27,0.95);color:#f4f4f5;" +
    "font:14px/1.5 system-ui,sans-serif;padding:16px 20px;border-radius:8px;" +
    "box-shadow:0 4px 24px rgba(0,0,0,0.4);z-index:9999;display:none;" +
    "white-space:pre-wrap;word-wrap:break-word;";
  document.body.appendChild(notesPanel);

  // --- Progress indicator ---
  var controls = document.createElement("div");
  controls.id = "sd-controls";
  controls.style.cssText =
    "position:fixed;bottom:0;left:50%;transform:translateX(-50%);" +
    "background:rgba(24,24,27,0.85);color:#a1a1aa;font:12px/1 system-ui,sans-serif;" +
    "padding:8px 20px;border-radius:8px 8px 0 0;z-index:9998;" +
    "display:flex;align-items:center;gap:16px;user-select:none;";

  var hintSpan = document.createElement("span");
  hintSpan.textContent = "\u2190 \u2192 h/l j/k \u00b7 N for notes";

  var counterSpan = document.createElement("span");
  counterSpan.style.fontVariantNumeric = "tabular-nums";

  controls.appendChild(hintSpan);
  controls.appendChild(counterSpan);
  document.body.appendChild(controls);

  // --- Track active slide ---
  function getActiveIndex() {
    for (var i = 0; i < svgs.length; i++) {
      if (svgs[i].classList.contains("bespoke-marp-active")) return i;
    }
    return 0;
  }

  function updateUI() {
    var idx = getActiveIndex();
    counterSpan.textContent = (idx + 1) + " / " + total;

    var notes = sections[idx].getAttribute("data-notes");
    notesPanel.textContent = notes || "(no notes for this slide)";
  }

  // Observe bespoke-marp-active class changes on SVG wrappers
  var observer = new MutationObserver(updateUI);
  svgs.forEach(function (svg) {
    observer.observe(svg, { attributes: true, attributeFilter: ["class"] });
  });

  // --- Vim keys + notes toggle ---
  document.addEventListener("keydown", function (e) {
    if (e.altKey || e.ctrlKey || e.metaKey) return;

    var synth = null;
    switch (e.key) {
      case "h":
        synth = "ArrowLeft";
        break;
      case "l":
        synth = "ArrowRight";
        break;
      case "j":
        synth = "ArrowDown";
        break;
      case "k":
        synth = "ArrowUp";
        break;
      case "n":
      case "N":
        e.preventDefault();
        notesPanel.style.display =
          notesPanel.style.display === "none" ? "block" : "none";
        return;
    }

    if (synth) {
      e.preventDefault();
      document.dispatchEvent(
        new KeyboardEvent("keydown", { key: synth, code: synth, bubbles: true })
      );
    }
  });

  // --- Initialize ---
  updateUI();
})();
