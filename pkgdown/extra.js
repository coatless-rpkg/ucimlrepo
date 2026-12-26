// Two things that GitHub does with the README and pkgdown does not.
(function () {
  // The light switch sets `data-bs-theme` on <html>, but a <picture> only reacts
  // to the setting of the system. Take the light and the dark source from each
  // <picture> and show the one that matches the switch. Articles use extra.css.
  function collectPictures() {
    document.querySelectorAll("picture").forEach(function (picture) {
      var img = picture.querySelector("img");
      var source = picture.querySelector('source[media*="prefers-color-scheme"]');
      if (!img || !source) return;
      img.dataset.themeLight = img.getAttribute("src");
      img.dataset.themeDark = source.getAttribute("srcset");
      source.remove();
    });
  }

  function matchTheme() {
    var dark = document.documentElement.getAttribute("data-bs-theme") === "dark";
    document.querySelectorAll("img[data-theme-light]").forEach(function (img) {
      var src = dark ? img.dataset.themeDark : img.dataset.themeLight;
      if (img.getAttribute("src") !== src) img.setAttribute("src", src);
    });
  }

  // A quote that starts with [!NOTE] or the like is a box on GitHub. pkgdown
  // prints the marker, so make the box here.
  function boxNotes() {
    document.querySelectorAll("blockquote").forEach(function (quote) {
      var first = quote.querySelector("p");
      var marker = first && first.textContent.match(/^\s*\[!([A-Z]+)\]\s*$/);
      if (!marker) return;
      var kind = marker[1].toLowerCase();
      quote.classList.add("readme-note", "readme-note-" + kind);
      first.className = "readme-note-title";
      first.textContent = kind.charAt(0).toUpperCase() + kind.slice(1);
    });
  }

  function init() {
    boxNotes();
    collectPictures();
    matchTheme();
    new MutationObserver(matchTheme).observe(document.documentElement, {
      attributes: true,
      attributeFilter: ["data-bs-theme"],
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }
})();
