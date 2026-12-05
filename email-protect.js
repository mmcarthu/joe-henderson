document.querySelectorAll(".protected-email").forEach(function (link) {
  const local = link.dataset.local;
  const domain = [link.dataset.domain, link.dataset.tld].join(".");
  link.addEventListener("click", function (event) {
    event.preventDefault();
    window.location.href = ["mailto:", local, "@", domain].join("");
  });
});
