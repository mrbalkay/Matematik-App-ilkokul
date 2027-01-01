// Menü düğmesi ve grafik ipucu. Betik kapalıyken de bütün sayfalar çalışır; veri göndermez.
document.addEventListener('DOMContentLoaded', function () {
  'use strict';
  var dugme = document.querySelector('.menu-ac'), menu = document.getElementById('menu');
  function ac(acik) {
    menu.classList.toggle('acik', acik);
    dugme.setAttribute('aria-expanded', String(acik));
  }
  if (dugme && menu) {
    dugme.addEventListener('click', function () { ac(!menu.classList.contains('acik')); });
    document.addEventListener('click', function (e) {
      if (menu.classList.contains('acik') && !menu.contains(e.target) && !dugme.contains(e.target)) ac(false);
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && menu.classList.contains('acik')) { ac(false); dugme.focus(); }
    });
  }

  var kutu = document.createElement('div');
  kutu.className = 'ipucu-kutu';
  kutu.hidden = true;
  document.body.appendChild(kutu);
  function goster(e) {
    var g = e.target.closest && e.target.closest('[data-ipucu]');
    kutu.hidden = !g;
    if (!g) return;
    kutu.textContent = g.getAttribute('data-ipucu');
    var b = kutu.getBoundingClientRect();
    kutu.style.left = Math.max(8, Math.min(e.clientX + 14, innerWidth - b.width - 8)) + 'px';
    kutu.style.top = Math.max(8, e.clientY - b.height - 12) + 'px';
  }
  document.addEventListener('pointermove', goster);
  document.addEventListener('pointerdown', goster);
});
