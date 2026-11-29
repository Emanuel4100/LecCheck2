// LecCheck's website: the theme button, the platform's download button, and the newest
// release's files from update.json (the same file the apps' update check reads).
(function () {
  'use strict';

  var MANIFEST = 'https://raw.githubusercontent.com/Emanuel4100/LecCheck2/altstore/update.json';

  /** 'android', 'windows', 'linux', 'apple' (iPhone, iPad, Mac) or 'unknown'. */
  function detectPlatform(platform, ua) {
    platform = platform || '';
    ua = ua || '';
    if (/android/i.test(platform) || /android/i.test(ua)) return 'android';
    if (/windows/i.test(platform) || /windows nt/i.test(ua)) return 'windows';
    // iPadOS asks for the desktop site and says it's a Mac.
    if (/ios|mac/i.test(platform) || /iphone|ipad|ipod|macintosh|mac os x/i.test(ua)) {
      return 'apple';
    }
    if (/chrome ?os/i.test(platform) || /\bCrOS\b/.test(ua)) return 'unknown';
    if (/linux/i.test(platform) || /linux|x11/i.test(ua)) return 'linux';
    return 'unknown';
  }

  /** The release to offer: stable once there is one, otherwise the newest beta. */
  function pickRelease(manifest) {
    if (!manifest || typeof manifest !== 'object') return null;
    var r = manifest.stable || manifest.beta;
    return r && typeof r.version === 'string' ? r : null;
  }

  /** 28897151 → "28.9 MB", with a no-break space. */
  function formatSize(bytes) {
    return typeof bytes === 'number' && bytes > 0 ? (bytes / 1e6).toFixed(1) + '\u00a0MB' : '';
  }

  /** "2026-11-18" → "Nov 18, 2026". */
  function formatDate(day) {
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(day || '');
    if (!m) return '';
    try {
      return new Intl.DateTimeFormat('en', { dateStyle: 'medium', timeZone: 'UTC' })
        .format(new Date(Date.UTC(+m[1], +m[2] - 1, +m[3])));
    } catch (e) {
      return day;
    }
  }

  function isBeta(version) {
    return version.indexOf('-') !== -1;
  }

  if (typeof module === 'object' && module.exports) {
    module.exports = { detectPlatform: detectPlatform, pickRelease: pickRelease,
      formatSize: formatSize, formatDate: formatDate, isBeta: isBeta };
  }
  if (typeof document === 'undefined') return;

  var root = document.documentElement;
  function $(selector) { return document.querySelector(selector); }
  function $$(selector) { return Array.prototype.slice.call(document.querySelectorAll(selector)); }

  // Theme: the system's, until the button picks the other one. Picking the system's
  // own again forgets the choice.
  var darkQuery = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
  function systemDark() { return !!(darkQuery && darkQuery.matches); }
  function isDark() {
    var t = root.dataset.theme;
    return t ? t === 'dark' : systemDark();
  }
  function showTheme() {
    var dark = isDark();
    var button = $('#theme');
    if (button) button.setAttribute('aria-label', dark ? 'Switch to light mode' : 'Switch to dark mode');
    $$('meta[name="theme-color"]').forEach(function (meta) {
      meta.setAttribute('content', dark ? '#0e1013' : '#ffffff');
    });
  }
  function setTheme(dark) {
    var stored = null;
    if (dark === systemDark()) {
      delete root.dataset.theme;
    } else {
      stored = dark ? 'dark' : 'light';
      root.dataset.theme = stored;
    }
    try {
      if (stored) localStorage.setItem('theme', stored);
      else localStorage.removeItem('theme');
    } catch (e) {}
    showTheme();
  }

  var LABELS = {
    android: 'Download for Android',
    windows: 'Download for Windows',
    linux: 'Download for Linux',
  };
  var FILES = { android: 'androidArm64', windows: 'windows', linux: 'flatpakref' };
  var platform = detectPlatform(
    navigator.userAgentData && navigator.userAgentData.platform,
    navigator.userAgent
  );

  function el(tag, className, text) {
    var e = document.createElement(tag);
    if (className) e.className = className;
    if (text) e.textContent = text;
    return e;
  }

  function setUpButton() {
    var big = $('#big');
    if (platform === 'apple') {
      big.hidden = true;
      $('#not-here').hidden = false;
    } else if (LABELS[platform]) {
      $('#big-label').textContent = LABELS[platform];
      big.dataset.file = FILES[platform];
      // Until update.json arrives: the releases page, or the Flatpak (it's on this site).
      big.href = platform === 'linux' ? 'leccheck.flatpakref' : 'https://github.com/Emanuel4100/LecCheck2/releases';
      // The menu offers the other platforms.
      $$('.menu-list [data-platform="' + platform + '"]').forEach(function (a) { a.hidden = true; });
    }
    var card = $('.dl[data-card="' + platform + '"]');
    if (card) card.classList.add('detected');
  }

  function showRelease(r) {
    // Links: only https ones from the manifest.
    $$('[data-file]').forEach(function (a) {
      var url = r[a.dataset.file];
      if (typeof url === 'string' && /^https:\/\//.test(url)) a.href = url;
    });

    var size = r.size || {};
    var sha = r.sha256 || {};
    var date = formatDate(r.date);
    var beta = isBeta(r.version);

    // Under the big button: "Version 2.0.0-beta.22 [Beta] · Nov 18, 2026 · 28.9 MB".
    var line = $('#version');
    line.textContent = '';
    line.appendChild(document.createTextNode('Version ' + r.version + ' '));
    if (beta) line.appendChild(el('span', 'badge', 'Beta'));
    var extra = [date];
    if (FILES[platform]) extra.push(formatSize(size[FILES[platform]]));
    extra = extra.filter(Boolean);
    if (extra.length) line.appendChild(document.createTextNode(' · ' + extra.join(' · ')));
    line.hidden = false;

    var lead = $('#download-lead');
    lead.textContent = '';
    lead.appendChild(document.createTextNode('LecCheck ' + r.version + ' '));
    if (beta) {
      lead.appendChild(el('span', 'badge', 'Beta'));
      lead.appendChild(document.createTextNode(' '));
    }
    lead.appendChild(document.createTextNode(
      (date ? 'came out on ' + date + '. ' : '') +
      'Each app tells you about updates and installs them itself.'));

    $$('[data-meta]').forEach(function (e) {
      var s = formatSize(size[e.dataset.meta]);
      if (e.tagName === 'SPAN') {
        e.textContent = s ? ' (' + s + ')' : '';
      } else {
        e.textContent = [r.version, s].filter(Boolean).join(' · ');
      }
    });

    $$('[data-sum]').forEach(function (code) {
      var sum = sha[code.dataset.sum];
      if (typeof sum === 'string' && /^[0-9a-f]{64}$/.test(sum)) {
        code.textContent = sum;
        code.closest('.sums').hidden = false;
      } else {
        code.parentNode.hidden = true;
      }
    });

    if (!beta) $('#faq-beta').hidden = true;
  }

  function setUpMenu() {
    var menu = $('#others');
    document.addEventListener('click', function (e) {
      if (menu.open && !menu.contains(e.target)) menu.open = false;
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && menu.open) {
        menu.open = false;
        menu.querySelector('summary').focus();
      }
    });
    $$('.menu-list a').forEach(function (a) {
      a.addEventListener('click', function () { menu.open = false; });
    });
  }

  function setUpCopy() {
    $$('[data-copy-from]').forEach(function (button) {
      button.addEventListener('click', function () {
        var source = document.getElementById(button.dataset.copyFrom);
        var text = source.textContent.trim();
        function done(ok) {
          button.textContent = ok ? 'Copied' : 'Select and copy';
          setTimeout(function () { button.textContent = 'Copy'; }, 1600);
        }
        function select() {
          var range = document.createRange();
          range.selectNodeContents(source);
          var selection = window.getSelection();
          selection.removeAllRanges();
          selection.addRange(range);
          done(false);
        }
        try {
          navigator.clipboard.writeText(text).then(function () { done(true); }, select);
        } catch (e) {
          select();
        }
      });
    });
  }

  function start() {
    showTheme();
    $('#theme').addEventListener('click', function () { setTheme(!isDark()); });
    if (darkQuery && darkQuery.addEventListener) darkQuery.addEventListener('change', showTheme);
    setUpButton();
    setUpMenu();
    setUpCopy();
    fetch(MANIFEST, { cache: 'no-store' })
      .then(function (response) {
        if (!response.ok) throw new Error('HTTP ' + response.status);
        return response.json();
      })
      .then(function (manifest) {
        var r = pickRelease(manifest);
        if (r) showRelease(r);
      })
      .catch(function () {
        // The links stay on the releases page.
      });
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
})();
