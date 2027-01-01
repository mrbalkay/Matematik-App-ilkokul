// Matematik Macerası sitesi: çerezsiz ziyaret onayı ve girişteki balon oyunu. Kişisel veri göndermez.
(function () {
  'use strict';
  var no = document.currentScript && document.currentScript.getAttribute('data-n');
  if (no && navigator.sendBeacon) navigator.sendBeacon('/z', new URLSearchParams({ n: no }));

  var sahne = document.querySelector('[data-sahne]');
  if (!sahne) return;
  var soru = sahne.querySelector('.soru'), soz = sahne.querySelector('[data-soz]');
  var balonlar = Array.prototype.slice.call(sahne.querySelectorAll('.balon'));
  var sorular = [[5, '+', 3], [9, '−', 2], [4, '+', 6], [3, '×', 4], [12, '−', 5], [7, '+', 8], [6, '×', 3], [20, '÷', 4]];
  var sira = 0, bitti = false;

  function cevap(s) {
    return s[1] === '+' ? s[0] + s[2] : s[1] === '−' ? s[0] - s[2] : s[1] === '×' ? s[0] * s[2] : s[0] / s[2];
  }
  function kur() {
    var s = sorular[sira % sorular.length], c = cevap(s), secenek = [c, c - 1, c + 1, c + 2];
    for (var i = 3; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1)), t = secenek[i];
      secenek[i] = secenek[j]; secenek[j] = t;
    }
    soru.textContent = s[0] + ' ' + s[1] + ' ' + s[2];
    balonlar.forEach(function (b, k) {
      b.dataset.sayi = secenek[k];
      b.querySelector('span').textContent = secenek[k];
      b.className = b.className.replace(/ (patladi|sallandi)/g, '');
      b.disabled = false;
    });
    sahne.classList.remove('sevincli');
    bitti = false;
  }
  balonlar.forEach(function (b) {
    b.addEventListener('click', function () {
      if (bitti) return;
      var c = cevap(sorular[sira % sorular.length]), n = Number(b.dataset.sayi);
      if (n !== c) {
        b.classList.remove('sallandi');
        void b.offsetWidth;
        b.classList.add('sallandi');
        soz.textContent = n < c ? 'Az kaldı! Biraz daha büyük bir sayı ara.' : 'Az kaldı! Biraz daha küçük bir sayı ara.';
        return;
      }
      bitti = true;
      b.classList.add('patladi');
      sahne.classList.add('sevincli');
      soz.textContent = 'Harika, doğru buldun!';
      setTimeout(function () {
        sira++;
        kur();
        soz.textContent = 'Sıradaki soru hazır.';
      }, 1900);
    });
  });
})();
