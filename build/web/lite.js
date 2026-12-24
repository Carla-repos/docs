// The docs on a phone: the same markdown as the Flutter page, as plain HTML,
// so that nobody downloads 3 MB to read a text. web/index.html chooses which
// one opens. The books and the colors of the code come from lite_data.js,
// generated from the Dart sources. test/lite_test.dart compares this parser
// with lib/docs_markdown.dart.
(async () => {
  const { books, langs, tags } = typeof LITE_DATA === 'undefined' ? require('./lite_data.js') : LITE_DATA;

  // ── markdown ─────────────────────────────────────────────
  const isFence = (l) => l.trimStart().startsWith('```');
  const fold = (s) => s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();

  function readFence(lines, at) {
    let end = at + 1;
    while (end < lines.length && !isFence(lines[end])) end++;
    return {
      info: lines[at].trim().slice(3).split('|')[0].trim(),
      code: lines.slice(at + 1, end).join('\n').replace(/^\s*\n|\s+$/g, ''),
      end,
    };
  }

  function readExample(lines, at, fallback = 'Example') {
    const f = readFence(lines, at);
    const [tag, ...rest] = f.info.split(/\s+/);
    const file = rest.filter((t) => t.startsWith('file:')).pop();
    const title = rest.filter((t) => !t.startsWith('file:')).join(' ');
    let end = f.end, output = null, next = end + 1;
    while (next < lines.length && !lines[next].trim()) next++;
    if (next < lines.length && lines[next].trim() === '```output') {
      const o = readFence(lines, next);
      output = o.code;
      end = o.end;
    }
    const lang = tags[tag.toLowerCase()] ?? tags[''];
    return [{
      lang, title: title || fallback, code: f.code, output,
      file: file ? file.slice(5) : tag ? langs[lang].label : 'text',
    }, end];
  }

  const sections = {
    __proto__: null, why: 'body', examples: 'examples', 'more examples': 'examples',
    footer: 'footer', references: 'refs', reference: 'refs',
  };

  function parse(md) {
    const drafts = [];
    let cur, section = 'body', fence = false;
    for (const raw of md.replace(/\r\n/g, '\n').split('\n')) {
      if (isFence(raw)) {
        fence = !fence;
      } else if (!fence) {
        const h1 = /^#\s+(.+?)\s*$/.exec(raw), h2 = /^##\s+(.+?)\s*$/.exec(raw);
        if (h1) {
          const id = /\s*\{#([A-Za-z0-9_-]+)\}\s*$/.exec(h1[1]);
          cur = {
            title: (id ? h1[1].slice(0, id.index) : h1[1]).trim(), id: id?.[1],
            body: [], examples: [], footer: [], refs: [],
          };
          drafts.push(cur);
          section = 'body';
          continue;
        }
        if (cur && h2) {
          const s = sections[h2[1].trim().toLowerCase()];
          if (s) section = s;
          else cur[section].push('### ' + h2[1]);
          continue;
        }
      }
      cur?.[section].push(raw);
    }
    const used = new Set();
    return drafts.map((d) => {
      const base = d.id ?? (fold(d.title).replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '') || 'entry');
      let id = base;
      for (let n = 2; used.has(id); n++) id = `${base}-${n}`;
      used.add(id);
      return build(d, id);
    });
  }

  function build(d, id) {
    const at = d.body.findIndex(isFence);
    const paras = (at < 0 ? d.body : d.body.slice(0, at)).join('\n')
      .split(/\n[ \t]*\n/).map((p) => p.trim()).filter(Boolean);
    let example = null, after = '';
    if (at >= 0) {
      const [e, end] = readExample(d.body, at);
      example = e;
      after = d.body.slice(end + 1).join('\n').trim();
    }
    const examples = [];
    let title;
    for (let i = 0; i < d.examples.length; i++) {
      const h3 = /^###\s+(.+?)\s*$/.exec(d.examples[i]);
      if (h3) title = h3[1];
      else if (isFence(d.examples[i])) {
        const [e, end] = readExample(d.examples, i, title ?? `Example ${examples.length + 1}`);
        examples.push(e);
        title = undefined;
        i = end;
      }
    }
    const refs = d.refs.map((r) => r.trim()).filter(Boolean).map((r) => {
      r = r.replace(/^[-*] /, '').trim();
      const m = /^\[([^\]]+)\]\(([^)]+)\)$/.exec(r);
      return m ? `${m[1]}|${m[2]}` : r;
    });
    return {
      id, title: d.title, why: paras[0] ?? '', before: paras.slice(1).join('\n\n'),
      example, after, examples, footer: d.footer.join('\n').trim(), refs,
    };
  }

  // A short example of Carla as a whole program, as in lib/code_view.dart.
  function fullProgram(code) {
    const mark = '-- in main\n', at = code.indexOf(mark);
    if (at < 0) return code;
    const top = code.slice(0, at).trim();
    const body = code.slice(at + mark.length).trim().split('\n').map((l) => (l.trim() ? '    ' + l : '')).join('\n');
    return `..@import("basic");\nconst io := @import("stdio");\n\n${top ? top + '\n\n' : ''}@_start\nint main = fn() {\n${body}\n    0\n}\n`;
  }

  // ── HTML ─────────────────────────────────────────────────
  const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

  const compiled = {};
  function highlight(lang, code) {
    const rules = langs[lang].rules;
    try {
      compiled[lang] ??= {
        re: new RegExp(rules.map((r) => `(${r[1]})`).join('|'), 'gm'),
        holes: rules.map((r) => r[2] && new RegExp(r[2], 'g')),
      };
    } catch {
      return esc(code); // an old Safari, without lookbehind
    }
    const { re, holes } = compiled[lang];
    let out = '', last = 0;
    for (const m of code.matchAll(re)) {
      if (!m[0]) continue;
      out += esc(code.slice(last, m.index));
      last = m.index + m[0].length;
      const i = m.findIndex((g, n) => n > 0 && g !== undefined) - 1;
      const text = holes[i] ? withHoles(m[0], holes[i]) : esc(m[0]);
      out += `<span class="${rules[i][0]}">${text}</span>`;
    }
    return out + esc(code.slice(last));
  }
  function withHoles(s, re) {
    let out = '', last = 0;
    for (const m of s.matchAll(re)) {
      if (!m[0]) continue;
      out += `${esc(s.slice(last, m.index))}<span class="special">${esc(m[0])}</span>`;
      last = m.index + m[0].length;
    }
    return out + esc(s.slice(last));
  }

  const link = (label, target, cls = '') =>
    /^https?:/.test(target)
      ? `<a ${cls} href="${esc(target)}" target="_blank" rel="noopener">${label}</a>`
      : `<a ${cls} href="/docs/${esc(target)}">${label}</a>`;

  const inline = (s) => {
    let out = '', last = 0;
    for (const m of s.matchAll(/`([^`\n]+)`|\*\*([^*\n]+)\*\*|\[([^\]\n]+)\]\(([^)\s]+)\)/g)) {
      out += esc(s.slice(last, m.index));
      last = m.index + m[0].length;
      out += m[1] ? `<code>${esc(m[1])}</code>` : m[2] ? `<strong>${esc(m[2])}</strong>` : link(esc(m[3]), m[4]);
    }
    return out + esc(s.slice(last));
  };

  const copyLabel = (code) => (code.includes('-- in main\n') ? 'Copy program' : 'Copy');
  const codeView = (e) => {
    const lines = e.code.split('\n').map((_, i) => i + 1).join('\n');
    return `<div class="code l-${e.lang}"><header><span>${esc(e.file)}</span><button data-copy>${copyLabel(e.code)}</button></header>` +
      `<pre><i aria-hidden="true">${lines}</i><code>${highlight(e.lang, e.code)}</code></pre>` +
      (e.output == null ? '' : `<pre class="out" aria-label="Output"><i aria-hidden="true">›</i><code>${esc(e.output)}</code></pre>`) + '</div>';
  };

  const cells = (l) => (l.trim().slice(1, -1).match(/(?:`[^`]*`|[^|`])+/g) ?? []).map((c) => c.trim().replaceAll('\\|', '|'));

  function prose(lines) {
    if (!lines.length) return '';
    const first = lines[0].trimStart();
    if (lines.length > 2 && lines.every((l) => l.trim().startsWith('|'))) {
      const head = cells(lines[0]);
      return `<table><tr>${head.map((c) => `<th>${inline(c)}</th>`).join('')}</tr>` +
        lines.slice(2).map((l) => {
          const row = cells(l);
          return `<tr>${head.map((_, i) => `<td>${inline(row[i] ?? '')}</td>`).join('')}</tr>`;
        }).join('') + '</table>';
    }
    if (lines.every((l) => l.trimStart().startsWith('- ')))
      return `<ul>${lines.map((l) => `<li>${inline(l.trimStart().slice(2))}</li>`).join('')}</ul>`;
    if (first.startsWith('### ')) return `<h3>${esc(first.slice(4))}</h3>` + prose(lines.slice(1));
    return `<p>${inline(lines.map((l) => l.trim()).join(' '))}</p>`;
  }

  function text(s) {
    let out = '', block = [];
    const lines = s.split('\n');
    for (let i = 0; i < lines.length; i++) {
      if (isFence(lines[i])) {
        const [e, end] = readExample(lines, i);
        out += prose(block) + codeView(e);
        block = [];
        i = end;
      } else if (lines[i].trim()) block.push(lines[i]);
      else {
        out += prose(block);
        block = [];
      }
    }
    return out + prose(block);
  }

  const chain = '<svg viewBox="0 0 24 24"><path d="M9 12h6M10 7H7a5 5 0 0 0 0 10h3M14 7h3a5 5 0 0 1 0 10h-3"/></svg>';
  const entryView = (e, i) =>
    `<section id="${esc(e.id)}"><div class="n">${String(i + 1).padStart(2, '0')}</div>` +
    `<h2>${esc(e.title)} <button data-link="${esc(e.id)}" aria-label="Copy link">${chain}</button></h2>` +
    (e.why && `<div class="why"><div class="lb">Why</div>${text(e.why)}</div>`) +
    text(e.before) + (e.example ? codeView(e.example) : '') + text(e.after) +
    (e.examples.length ? `<div class="lb">More examples</div>${e.examples.map((x) => `<div class="ex">${esc(x.title)}</div>${codeView(x)}`).join('')}` : '') +
    (e.footer && `<div class="foot">${text(e.footer)}</div>`) +
    (e.refs.length ? `<div class="lb">References</div><div class="refs">${e.refs.map((r) => {
      const [label, target] = r.split('|');
      return target ? link(`${esc(label)} ${/^http/.test(target) ? '↗' : '→'}`, target, 'class="ref"') : `<span class="ref">${esc(label)}</span>`;
    }).join('')}</div>` : '') + '</section>';

  if (typeof module !== 'undefined') {
    module.exports = { parse, fullProgram, highlight, text };
    return;
  }

  // ── page ─────────────────────────────────────────────────
  await window.LITE?.css; // never a page without its style
  const $ = (id) => document.getElementById(id);
  const root = document.documentElement;
  const css = document.createElement('style');
  css.textContent = Object.entries(langs).map(([id, l]) =>
    `.l-${id}{--l:${l.accent}}` + Object.entries(l.styles).map(([t, s]) => `.l-${id} .${t}{${s}}`).join('')).join('');
  document.head.append(css);
  document.body.innerHTML = `
<div class="bar"><button id="open" aria-label="Menu"><svg viewBox="0 0 24 24"><path d="M3 6h18M3 12h18M3 18h18"/></svg></button>
<a href="/">← Home</a><b class="g" id="name"></b>
<button id="find" aria-label="Search"><svg viewBox="0 0 24 24"><circle cx="10" cy="10" r="6"/><path d="m15 15 6 6"/></svg></button></div>
<main id="page"></main><div id="shade"></div>
<nav id="menu" aria-label="Docs"><div id="books">${books.map((b) => `<button data-book="${b.id}" style="--k:${b.color2 ?? b.color}">${esc(b.name)}</button>`).join('')}</div>
<input id="q" type="search" placeholder="Search docs…" aria-label="Search docs" autocomplete="off" autocapitalize="off" spellcheck="false">
<div id="toc"></div></nav>`;

  const sources = {}; // the text of each book
  const parsed = {};
  const loading = {};
  const load = (id) => (loading[id] ??= (async () => {
    const r = await ((window.LITE?.book === id && window.LITE.md) || fetch(`/assets/assets/docs/${id}.md`));
    if (!r.ok) throw Error(r.status);
    use(id, await r.text());
  })().catch((e) => {
    delete loading[id];
    if (window.LITE) window.LITE.md = null;
    throw e;
  }));
  function use(id, md) {
    if (md === sources[id]) return false;
    const entries = parse(md);
    if (!entries.length) return false;
    sources[id] = md;
    parsed[id] = entries;
    return true;
  }

  let book, active;

  function render() {
    $('page').innerHTML = `<h1 class="g">${esc(book.name)}</h1><p>${esc(book.subtitle)}</p>${parsed[book.id].map(entryView).join('')}`;
    toc();
  }
  function toc() {
    $('toc').innerHTML = parsed[book.id].map((e, i) =>
      `<a href="/docs/${book.id}/${esc(e.id)}" data-n="${String(i + 1).padStart(2, '0')}">${esc(e.title)}</a>`).join('');
    mark(active);
  }
  function mark(id) {
    active = id;
    for (const a of $('toc').children) a.classList?.toggle('on', a.getAttribute('href') === `/docs/${book.id}/${id}`);
  }
  function goTo(id) {
    const el = id && $(id);
    if (!el) return scrollTo(0, 0);
    el.scrollIntoView();
    // the fonts may arrive later and change the heights above
    document.fonts?.ready.then(() => active === id && Math.abs(scrollY - y) < 2 && el.scrollIntoView());
    const y = scrollY;
  }

  async function open(id, entry) {
    book = books.find((b) => b.id === id) ?? books[0];
    root.style.cssText = `--c:${book.color};--c2:${book.color2 ?? book.color};--a:${book.color2 ?? book.color}`;
    document.title = `${book.name} docs`;
    $('name').textContent = book.name;
    for (const b of $('books').children) b.classList.toggle('on', b.dataset.book === book.id);
    const now = book;
    if (!parsed[now.id]) {
      $('page').innerHTML = `<h1 class="g">${esc(now.name)}</h1><p>${esc(now.subtitle)}</p><p>Loading…</p>`;
      $('toc').innerHTML = '';
    }
    try {
      await load(now.id);
    } catch {
      if (book === now) $('page').innerHTML += '<p>These docs could not be loaded. <a href="">Try again</a></p>';
      return;
    }
    if (book !== now) return; // another one was opened meanwhile
    active = parsed[now.id].some((e) => e.id === entry) ? entry : parsed[now.id][0].id;
    render();
    goTo(active === entry ? entry : null);
    setTimeout(() => refresh(now), 1500);
  }

  // The docs on GitHub, if they are newer than the ones of the site.
  const checked = new Set();
  async function refresh(b) {
    if (checked.has(b.id) || /^(localhost|127\.)/.test(location.hostname)) return;
    checked.add(b.id);
    try {
      const r = await fetch(`https://raw.githubusercontent.com/carla-repos/docs/main/assets/docs/${b.id}.md`);
      if (!r.ok || !use(b.id, await r.text()) || book !== b) return;
      const y = $(active)?.getBoundingClientRect().top;
      render();
      if (scrollY > 0 && y !== undefined && $(active)) scrollBy(0, $(active).getBoundingClientRect().top - y);
    } catch {}
  }

  const menu = (on) => {
    root.classList.toggle('open', on);
    if (on) $('toc').querySelector('.on')?.scrollIntoView({ block: 'center' });
  };

  function follow(path) {
    const [, id, entry] = /^\/docs\/([^/]+)(?:\/([^/]+))?/.exec(path) ?? [];
    menu(false);
    $('q').value = '';
    history.pushState(null, '', path);
    if (id === book.id && parsed[id]) {
      toc();
      mark(entry ?? parsed[id][0].id);
      goTo(entry);
    } else open(id, entry);
  }

  async function copy(s, done) {
    done();
    try {
      await navigator.clipboard.writeText(s);
    } catch {}
  }

  addEventListener('click', (ev) => {
    const t = ev.target.closest('a,button,#shade');
    if (!t) return;
    if (t.id === 'open') menu(true);
    else if (t.id === 'shade') menu(false);
    else if (t.id === 'find') {
      menu(true);
      $('q').focus();
    } else if (t.dataset.book) follow(`/docs/${t.dataset.book}`);
    else if ('copy' in t.dataset) {
      const code = t.closest('.code').querySelector('code').textContent, label = copyLabel(code);
      copy(fullProgram(code), () => {
        t.textContent = 'Copied';
        t.classList.add('ok');
        setTimeout(() => {
          t.textContent = label;
          t.classList.remove('ok');
        }, 2000);
      });
    } else if (t.dataset.link) {
      const old = t.innerHTML;
      copy(`${location.origin}/docs/${book.id}/${t.dataset.link}`, () => {
        t.textContent = '✓';
        setTimeout(() => (t.innerHTML = old), 1500);
      });
    } else if (t.getAttribute('href')?.startsWith('/docs/') && !ev.ctrlKey && !ev.metaKey) {
      ev.preventDefault();
      follow(t.getAttribute('href'));
    }
  });
  addEventListener('keydown', (e) => e.key === 'Escape' && menu(false));
  addEventListener('popstate', () => {
    const [, id, entry] = /^\/docs\/([^/]+)(?:\/([^/]+))?/.exec(location.pathname) ?? [];
    if (id) open(id, entry);
    else location.reload();
  });

  // the entry being read, in the menu and in the address
  let waiting = false, urlTimer;
  addEventListener('scroll', () => {
    if (waiting) return;
    waiting = true;
    requestAnimationFrame(() => {
      waiting = false;
      let cur;
      for (const s of document.querySelectorAll('section')) {
        if (s.getBoundingClientRect().top > 150) break;
        cur = s.id;
      }
      cur ??= document.querySelector('section')?.id;
      if (!cur || cur === active) return;
      if ($('q').value) active = cur;
      else mark(cur);
      clearTimeout(urlTimer);
      urlTimer = setTimeout(() => history.replaceState(null, '', `/docs/${book.id}/${active}`), 250);
    });
  }, { passive: true });

  // ── search ───────────────────────────────────────────────
  $('q').addEventListener('focus', () => books.forEach((b) => load(b.id).catch(() => {})));
  $('q').addEventListener('input', async () => {
    const q = fold($('q').value.trim()), words = q.match(/[a-z0-9_]+/g);
    if (!words) return toc();
    await Promise.allSettled(books.map((b) => load(b.id)));
    if (fold($('q').value.trim()) !== q) return;
    const hits = [];
    for (const b of books) for (const e of parsed[b.id] ?? []) {
      const title = fold(e.title);
      const body = (e.why + ' ' + e.before + ' ' + e.after + ' ' + e.footer).replace(/\[([^\]]+)\]\([^)]+\)/g, '$1').replace(/`|\*\*|^###? |\|[ -]*(?=\|)|\|/gm, '').replace(/\s+/g, ' ');
      const low = fold(body);
      let score = title.startsWith(q) ? 20 : title.includes(q) ? 8 : 0;
      if (!words.every((w) => {
        const inTitle = title.includes(w), at = low.search(new RegExp('\\b' + w));
        score += (inTitle ? 8 : 0) + (at >= 0 ? 2 : 0);
        return inTitle || at >= 0;
      })) continue;
      const at = Math.max(0, low.search(new RegExp('\\b' + words[0])) - 50);
      hits.push([score, `<a class="hit" style="--k:${b.color2 ?? b.color}" href="/docs/${b.id}/${esc(e.id)}"><small>${esc(b.name)}</small>${esc(e.title)}<em>${at ? '…' : ''}${esc(body.slice(at, at + 160))}</em></a>`]);
    }
    hits.sort((a, b) => b[0] - a[0]);
    $('toc').innerHTML = `<p>${hits.length ? `${hits.length} result${hits.length > 1 ? 's' : ''}` : 'No results'}</p>` + hits.slice(0, 40).map((h) => h[1]).join('');
    $('toc').scrollTop = 0;
  });

  const [, id, entry] = /^\/docs\/([^/]+)(?:\/([^/]+))?/.exec(location.pathname) ?? [];
  history.scrollRestoration = 'manual';
  open(id, entry);
})();
