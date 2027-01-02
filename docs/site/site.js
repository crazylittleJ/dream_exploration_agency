(function () {
  var root = document.documentElement, titles = { zh: 'D.E.A. 夢境探索事務所', en: 'D.E.A. Dream Exploration Agency' };
  root.classList.add('js');

  // 語言切換：記住選擇，網址也能帶 ?lang=en
  function set(l, save) {
    root.dataset.lang = l; root.lang = l === 'en' ? 'en' : 'zh-Hant-TW'; document.title = titles[l];
    document.querySelectorAll('.lang button').forEach(function (b) { b.setAttribute('aria-pressed', String(b.dataset.set === l)); });
    if (save) { try { localStorage.setItem('dea-lang', l); } catch (e) {} var u = new URL(location.href); u.searchParams.set('lang', l); history.replaceState(null, '', u); }
  }
  document.querySelectorAll('.lang button').forEach(function (b) { b.addEventListener('click', function () { set(b.dataset.set, true); }); });
  set(root.dataset.lang, false);

  // 街燈：捲到哪一段，就點亮哪一盞
  var lit = document.querySelectorAll('.lit');
  if ('IntersectionObserver' in window) {
    var o = new IntersectionObserver(function (es) { es.forEach(function (e) { if (e.isIntersecting) { e.target.classList.add('on'); o.unobserve(e.target); } }); }, { rootMargin: '0px 0px -28% 0px' });
    lit.forEach(function (s) { o.observe(s); });
  } else lit.forEach(function (s) { s.classList.add('on'); });

  // 影片進入畫面才載入；偏好減少動態時不自動播放
  var v = document.querySelector('video');
  if (v && 'IntersectionObserver' in window && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
    new IntersectionObserver(function (es) { if (es[0].isIntersecting) { var p = v.play(); if (p) p.catch(function () {}); } else v.pause(); }, { threshold: .35 }).observe(v);
  }

  // 下載按鈕：補上版本與大小；還沒有公開版本時改連到 Releases 頁面
  var api = 'https://api.github.com/repos/crazylittleJ/dream_exploration_agency/releases/latest', page = 'https://github.com/crazylittleJ/dream_exploration_agency/releases';
  fetch(api).then(function (r) { if (r.status === 404) return null; if (!r.ok) throw 0; return r.json(); }).then(function (rel) {
    document.querySelectorAll('.btn[data-file]').forEach(function (b) {
      var a = rel && rel.assets.find(function (x) { return x.name === b.dataset.file; }), s = b.querySelector('small');
      if (a) { b.href = a.browser_download_url; s.textContent = rel.tag_name + ' · ' + Math.round(a.size / 1e6) + ' MB'; }
      else { b.href = page; s.innerHTML = '<span class="zh">即將提供</span><span class="en">Coming soon</span>'; }
    });
  }).catch(function () {});
})();
