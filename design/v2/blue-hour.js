/* Varq v2 · Blue hour — shared data, icons and screen builders */
document.body.insertAdjacentHTML("afterbegin", `<svg width="0" height="0" style="position:absolute" aria-hidden="true">
  <symbol id="i-search" viewBox="0 0 24 24"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5 20 20"/></symbol>
  <symbol id="i-plus" viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></symbol>
  <symbol id="i-lock" viewBox="0 0 24 24"><rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5"/></symbol>
  <symbol id="i-chev" viewBox="0 0 24 24"><path d="m7 10 5 5 5-5"/></symbol>
  <symbol id="i-right" viewBox="0 0 24 24"><path d="m10 7 5 5-5 5"/></symbol>
  <symbol id="i-back" viewBox="0 0 24 24"><path d="m14.5 6-6 6 6 6"/></symbol>
  <symbol id="i-book" viewBox="0 0 24 24"><path d="M4 5.5h5.5A2.5 2.5 0 0 1 12 8v11a2 2 0 0 0-2-2H4zM20 5.5h-5.5A2.5 2.5 0 0 0 12 8v11a2 2 0 0 1 2-2h6z"/></symbol>
  <symbol id="i-sidebar" viewBox="0 0 24 24"><rect x="3.5" y="5" width="17" height="14" rx="2.5"/><path d="M9.5 5v14"/></symbol>
  <symbol id="i-sidebar-r" viewBox="0 0 24 24"><rect x="3.5" y="5" width="17" height="14" rx="2.5"/><path d="M14.5 5v14"/></symbol>
  <symbol id="i-pen" viewBox="0 0 24 24"><path d="m14.5 5.5 4 4L9 19H5v-4z"/><path d="M4 21h16"/></symbol>
  <symbol id="i-note" viewBox="0 0 24 24"><path d="M5 4.5h14v10l-5 5H5z"/><path d="M14 19.5v-5h5"/></symbol>
  <symbol id="i-sort" viewBox="0 0 24 24"><path d="M7 5v14M4 16l3 3 3-3M17 19V5M14 8l3-3 3 3"/></symbol>
  <symbol id="i-gear" viewBox="0 0 24 24"><circle cx="12" cy="12" r="3"/><path d="M12 3v2.2M12 18.8V21M3 12h2.2M18.8 12H21M5.6 5.6l1.6 1.6M16.8 16.8l1.6 1.6M5.6 18.4l1.6-1.6M16.8 7.2l1.6-1.6"/></symbol>
  <symbol id="i-grid" viewBox="0 0 24 24"><rect x="4" y="4" width="7" height="7" rx="1.5"/><rect x="13" y="4" width="7" height="7" rx="1.5"/><rect x="4" y="13" width="7" height="7" rx="1.5"/><rect x="13" y="13" width="7" height="7" rx="1.5"/></symbol>
  <symbol id="i-slider" viewBox="0 0 24 24"><path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/></symbol>
  <symbol id="i-x" viewBox="0 0 24 24"><path d="M7 7l10 10M17 7 7 17"/></symbol>
  <symbol id="i-copy" viewBox="0 0 24 24"><rect x="8" y="8" width="11" height="11" rx="2"/><path d="M5 15V6a1 1 0 0 1 1-1h9"/></symbol>
  <symbol id="i-cards" viewBox="0 0 24 24"><rect x="5" y="7" width="14" height="12" rx="2"/><path d="M8 4h8"/></symbol>
  <symbol id="i-warn" viewBox="0 0 24 24"><path d="M12 4 21 19H3z"/><path d="M12 10v4M12 16.5v.5"/></symbol>
  <symbol id="i-assist" viewBox="0 0 24 24"><path d="M5 5h14v10H10l-5 4z"/><path d="M9 9.5h6M9 12h4"/></symbol>
  <symbol id="i-clock" viewBox="0 0 24 24"><circle cx="12" cy="12" r="8"/><path d="M12 8v4l3 2"/></symbol>
  <symbol id="i-check" viewBox="0 0 24 24"><path d="m6 12.5 4 4 8-9"/></symbol>
  <symbol id="i-down" viewBox="0 0 24 24"><path d="M12 4v12M7 11l5 5 5-5M5 20h14"/></symbol>
</svg>`);

/* ---------------------------------------------------------------- data */
const BOOKS = [
  ["monsoon", "Notes on a Monsoon", "Ila Deshmukh", 24, true],
  ["cartographer", "The Compass and the Cartographer", "Tomás Ferreira", 41],
  ["paper-lanterns", "Paper Lanterns", "Kenji Watanabe", 73],
  ["weight-of-water", "The Weight of Water", "Amara Okonkwo", "done"],
  [null, "Western Ghats Rainfall, 1901–2020", "S. Kulkarni and R. Iyer", 12, false, "PDF"],
  ["cold-coast", "Field Notes from a Cold Coast", "Ewan MacLeod", 88],
  ["small-machines", "A Grammar of Small Machines", "O. V. Lindqvist", 33],
  ["jali", "Jali", "Priya Raghunathan", "new"],
  ["nightjar", "Nightjar", "D. K. Bhatt", 55, true],
  ["collected-weather", "Collected Weather", "Hana Suzuki", 9],
  ["long-afternoon", "The Long Afternoon", "Sofia Marchetti", "new"],
  ["ninth-gate", "The Ninth Gate of the Garden", "Reza Mirza", "new"],
  ["indigo-alphabet", "An Indigo Alphabet", "Meera Joshi", "done"],
];

const ico = (id, cls = "") => `<svg class="ico ${cls}"><use href="#i-${id}"/></svg>`;
const traffic = '<div class="traffic" data-system><i></i><i></i><i></i></div>';
const statusbar = (dark) => `<div class="statusbar" data-system style="position:absolute;inset:0 0 auto 0;color:${dark ? "#F6F1E7" : "#1C2348"}"><span class="tnum">Mon 21 Dec&nbsp;&nbsp;21:47</span><span class="sb-right">
  <svg width="17" height="12" viewBox="0 0 17 12"><path d="M8.5 2.2c2.4 0 4.6.9 6.2 2.5l1.1-1.1A10.2 10.2 0 0 0 8.5.6 10.2 10.2 0 0 0 1.2 3.6l1.1 1.1A8.6 8.6 0 0 1 8.5 2.2Zm0 3.3c1.5 0 2.9.6 3.9 1.6l1.1-1.1a7 7 0 0 0-10 0l1.1 1.1c1-1 2.4-1.6 3.9-1.6Zm0 3.3c.6 0 1.2.2 1.6.7L8.5 11 6.9 9.5c.4-.5 1-.7 1.6-.7Z" fill="currentColor"/></svg>
  <span class="tnum" style="font-size:13px">64%</span>
  <svg width="27" height="13" viewBox="0 0 27 13"><rect x=".5" y=".5" width="23" height="12" rx="3.5" fill="none" stroke="currentColor" opacity=".45"/><rect x="2" y="2" width="13" height="9" rx="2" fill="currentColor"/><path d="M25 4.5v4c.8-.3 1.4-1.1 1.4-2s-.6-1.7-1.4-2Z" fill="currentColor" opacity=".5"/></svg>
</span></div><div class="home-bar" data-system style="color:${dark ? "#F6F1E7" : "#1C2348"}"></div>`;

const phonebar = (dark) => `<div class="pbar" data-system style="color:${dark ? "#F6F1E7" : "#1C2348"}"><span class="tnum">21:47</span><span class="island"></span><span class="sb-right">
  <svg width="17" height="12" viewBox="0 0 17 12"><path d="M8.5 2.2c2.4 0 4.6.9 6.2 2.5l1.1-1.1A10.2 10.2 0 0 0 8.5.6 10.2 10.2 0 0 0 1.2 3.6l1.1 1.1A8.6 8.6 0 0 1 8.5 2.2Zm0 3.3c1.5 0 2.9.6 3.9 1.6l1.1-1.1a7 7 0 0 0-10 0l1.1 1.1c1-1 2.4-1.6 3.9-1.6Zm0 3.3c.6 0 1.2.2 1.6.7L8.5 11 6.9 9.5c.4-.5 1-.7 1.6-.7Z" fill="currentColor"/></svg>
  <svg width="27" height="13" viewBox="0 0 27 13"><rect x=".5" y=".5" width="23" height="12" rx="3.5" fill="none" stroke="currentColor" opacity=".45"/><rect x="2" y="2" width="15" height="9" rx="2" fill="currentColor"/><path d="M25 4.5v4c.8-.3 1.4-1.1 1.4-2s-.6-1.7-1.4-2Z" fill="currentColor" opacity=".5"/></svg>
</span></div><div class="home-bar" data-system style="width:140px;color:${dark ? "#F6F1E7" : "#1C2348"}"></div>`;

/* ---------------------------------------------------------------- library */
function rail({ empty = false, on = "all", counts = {}, week = true } = {}) {
  const c = (k, n) => empty ? 0 : (counts[k] ?? n);
  const r = (key, icon, label, n) => `<div class="row${on === key ? " on" : ""}">${icon ? ico(icon, "sm") : ""}${label} <span class="n tnum">${n}</span></div>`;
  return `<aside class="rail">
    <div class="sys">${traffic}</div>
    <div class="wordmark">Varq</div>
    <h4>Shelves</h4>
    ${r("all", "book", "All books", c("all", 14))}
    ${r("reading", "clock", "Reading", c("reading", 8))}
    ${r("notstarted", "cards", "Not started", c("notstarted", 4))}
    ${r("finished", "check", "Finished", c("finished", 2))}
    <h4>Collections <span class="add" title="New collection">${ico("plus","sm")}</span></h4>
    ${empty ? `<div class="row" style="color:var(--ink-3)">No collections yet</div>` : `
    ${r("monsoon", null, "Monsoon reading", c("monsoon", 3))}
    ${r("comics", null, "Comics", c("comics", 2))}
    ${r("research", null, "Research", c("research", 4))}
    ${r("private", "lock", "Private", c("private", 2))}`}
    ${empty || !week ? "" : `<div class="week">
      <svg viewBox="0 0 200 64" aria-hidden="true">
        <path d="M8 60 A92 52 0 0 1 192 60" fill="none" stroke="currentColor" stroke-opacity=".5" stroke-width="1.5" stroke-dasharray="2 5"/>
        <path d="M8 60 A92 52 0 0 1 134 11.6" fill="none" stroke="var(--sun)" stroke-width="2.5"/>
        <circle cx="134" cy="11.6" r="7" fill="var(--sun)"/><path d="M0 60 H200" stroke="currentColor" stroke-opacity=".6"/>
      </svg>
      <div class="v tnum">4 h 12 m</div>
      <div class="s">read this week, mostly after 21:00</div>
    </div>`}
  </aside>`;
}

function card(b, i, { hover = -1 } = {}) {
  const [slug, t, a, p, priv, fmt] = b;
  const pct = p === "done" ? 100 : p === "new" ? 0 : p;
  const st = p === "new" ? `<div class="st new">New</div>` : p === "done" ? `<div class="st">Finished</div>` : `<div class="st tnum">${p}%</div>`;
  const cover = slug ? `<img src="covers/${slug}.svg" alt="">`
    : `<div class="typeset"><div class="tt">${t}</div><div class="ta">${a}</div><div class="tf">${fmt}</div></div>`;
  return `<div class="book${i === hover ? " hover" : ""}">
    <div class="cv">${cover}${priv ? `<span class="lockbadge" title="Private">${ico("lock","sm")}</span>` : ""}</div>
    <div class="bar3"><b style="width:${pct}%"></b></div>
    <div class="t">${t}</div><div class="a">${a}</div>${st}</div>`;
}

function library({ hover = -1, extra = "", pad = false } = {}) {
  return `<div class="app">${rail()}
  <main class="lib">
    <div class="bar">
      ${pad ? `<span class="tb">${ico("sidebar")}</span>` : ""}
      <span class="crumb">All books<span class="tnum">14</span></span>
      <div class="search">${ico("search","sm")}Search titles and authors</div>
      <span class="tb">${ico("sort","sm")}Recently read</span>
      <span class="tb solid">${ico("plus","sm")}Add${ico("chev","sm")}</span>
    </div>
    <section class="sky">
      <div class="sun"></div>
      <div class="copy">
        <div class="when">Last read yesterday at 23:04</div>
        <h1>The Salt Road</h1>
        <div class="by">Nadia Farouk, translated by Leila Haddad</div>
        <p class="line">Chapter 11, The harbour road. <b>Page 214 of 346</b>, 62% read, about 3 h 40 m left.</p>
        <div class="acts"><span class="cta">${ico("book","sm")}Continue on page 214</span><span class="ghost">Contents</span></div>
      </div>
      <img class="now" src="covers/salt-road.svg" alt="">
    </section>
    <div class="horizon"></div>
    <div class="landpart">
      <div class="shelf-head"><h3>On the shelf</h3><span class="tnum">13 more</span></div>
      <div class="shelf" data-scrolls>${BOOKS.map((b, i) => card(b, i, { hover })).join("")}</div>
    </div>
    ${extra}
  </main></div>`;
}

/* ---------------------------------------------------------------- reader */
const TEXT_A = `
  <h2><small>CHAPTER 11</small>The harbour road</h2>
  <p class="first">By the time the carts reached the harbour road the salt had begun to sing. Ilyas heard it first: a dry whisper under the canvas, like sand poured slowly from one palm into another. His grandmother had told him that salt remembered the sea it came from and grew restless near water, and he had laughed, because he was nine and everything she said sounded like a story.</p>
  <p>He was not laughing now. The road ran along the cliff for a mile before it dropped to the quay, and the wind off the water pushed at the carts until the mules leaned into it with their ears flat. Below, <mark class="y" data-system>the boats were coming in on the evening tide, their sails the colour of weak tea.</mark><span class="notepin">1</span></p>
  <p>“Keep to the inside,” his uncle said, without turning. He had not spoken since the well at Tamra, and his voice came out rough, as if it had been folded and put away too long.</p>`;
const TEXT_B = `
  <p>Ilyas did not know what that meant, so he did what he always did with things he did not understand: he folded the sentence small and kept it, to open later, when he was older and the world had explained itself.</p>
  <p>The harbour master’s house stood at the bottom of the hill, whitewashed, <span class="pencil">with a blue door that had been painted so many times it had lost its corners.<span class="palette pal-inline" data-float data-system><span class="c on"><i style="background:#F6E65C"></i></span><span class="c"><i style="background:#E6AA5A"></i></span><span class="c"><i style="background:#92E66B"></i></span><span class="c"><i style="background:#FF7EB6"></i></span><span class="div"></span><span class="lbl">${ico("note","sm")}Note</span><span class="lbl">${ico("assist","sm")}Explain</span><span class="lbl">${ico("copy","sm")}Copy</span></span></span> A woman sat on the step shelling peas into her lap. She looked at the carts, and then at the sky, and then at Ilyas, as if the three of them were part of the same sum.</p>
  <p>“You’re late,” she said. “The salt came by sea this year.”</p>
  <p>His uncle stopped the first cart. For a long moment nobody moved, not the mules, not the men, not the woman with her peas, and Ilyas understood that something had ended on this road that had been going on for longer than anyone could remember, and that he had been there to see it.</p>
  <p>The sea, unbothered, went on bringing in the boats.</p>`;

function readerTop({ title = "The Salt Road · The harbour road", on = "", pad = false } = {}) {
  const t = (id, label, key, inner) => `<span class="tool${on === key ? " on" : ""}" title="${label}">${inner || ico(id)}</span>`;
  return `<div class="rtop">
    ${pad ? "" : traffic}
    <span class="back">${ico("back","sm")}Library</span>
    <span class="title">${title}</span>
    <div class="tools">
      ${t("sidebar", "Contents, highlights and notes (⌘T)", "contents")}
      ${t("", "Text and page (Aa)", "aa", '<span class="aa">Aa</span>')}
      ${t("pen", "Highlight or note", "annotate")}
      ${t("assist", "Assistant", "assist", ico("assist") + "Assistant")}
    </div>
  </div>`;
}

function readerPage({ one = false, banner = "", fit = false } = {}) {
  return `<div class="page">
    ${banner}
    <div class="rhead"><span>The Salt Road</span><span>Chapter 11 · The harbour road</span></div>
    <div class="cols${one ? " one" : ""}" data-scrolls data-bleed>${TEXT_A}${fit ? TEXT_B.split("</p>")[0] + "</p>" : TEXT_B}</div>
    <div class="rfoot tnum"><span>Page 214 of 346</span><span class="track"><b></b><i></i></span><span>62% · about 3 h 40 m left</span></div>
  </div>`;
}

const AA_POP = `<div class="pop" data-float style="top:50px; right:128px; --arrow:120px">
  <div class="lbl">Page</div>
  <div class="tones">
    <div><i style="background:#F5EFE3;color:#2E2717">Aa</i>Paper</div>
    <div class="on"><i style="background:#F0E6D2;color:#2E2717">Aa</i>Sepia</div>
    <div><i style="background:#1B2246;color:#E9E4D8">Aa</i>Night</div>
  </div>
  <div class="lbl">Typeface</div>
  <div class="seg2"><span class="ny on">New York</span><span class="geo">Georgia</span></div>
  <div class="lbl">Size <span class="tnum">19 pt</span></div>
  <div class="slider"><span class="a1">A</span><span class="tr"><b style="width:45%"></b><i style="left:45%"></i></span><span class="a2">A</span></div>
  <div class="lbl">Line spacing</div>
  <div class="seg2"><span>Compact</span><span class="on">Comfortable</span><span>Airy</span></div>
  <div class="lbl">Margins <span>Medium</span></div>
  <div class="slider"><span style="font:400 12px/1 var(--sf)">Narrow</span><span class="tr"><b style="width:55%"></b><i style="left:55%"></i></span><span style="font:400 12px/1 var(--sf)">Wide</span></div>
  <div class="lbl">Layout</div>
  <div class="seg2"><span>Single page</span><span class="on">Two-page spread</span></div>
  <div class="fine">Changes apply to this book as you make them. Defaults live in Settings › Reading.</div>
</div>`;

const HL_SIDE = `<aside class="side left">
  <div class="seg"><span>Contents</span><span class="on">Highlights<em>9</em></span><span>Notes<em>3</em></span></div>
  <div class="chips" data-system>
    <span class="chip on">All</span><span class="chip"><i data-system class="dot y"></i>Yellow 4</span><span class="chip"><i data-system class="dot s"></i>Saffron 2</span><span class="chip"><i data-system class="dot g"></i>Green 2</span><span class="chip"><i data-system class="dot p"></i>Pink 1</span>
  </div>
  <div class="hlist">
    <div class="hgroup"><span class="cur">Chapter 11 · The harbour road</span><span>2</span></div>
    <div class="hitem on"><i data-system class="dot y"></i><div><q>the boats were coming in on the evening tide, their sails the colour of weak tea.</q><div class="meta tnum">Page 214 · Today, 21:31</div><div class="note">Tea-coloured sails again, the same image as the prologue.</div></div></div>
    <div class="hitem"><i data-system class="dot s"></i><div><q>The road was older than the salt it carried, and it remembered every cart.</q><div class="meta tnum">Page 209 · Tue 15 Dec</div></div></div>
    <div class="hgroup"><span>Chapter 10 · Customs</span><span>3</span></div>
    <div class="hitem"><i data-system class="dot g"></i><div><q>Every border is a rumour until someone is stopped at it.</q><div class="meta tnum">Page 188 · Sat 12 Dec</div></div></div>
    <div class="hitem"><i data-system class="dot p"></i><div><q>She counted the coins twice, the second time out loud, so the coins would know.</q><div class="meta tnum">Page 181 · Sat 12 Dec</div><div class="note">Counting as ritual. Compare with Okonkwo, ch. 4.</div></div></div>
  </div>
  <div class="side-foot">${ico("cards","sm")}Review one at a time<span class="sp">${ico("right","sm")}</span></div>
</aside>`;

const TOC_SIDE = `<aside class="side left">
  <div class="seg"><span class="on">Contents</span><span>Highlights<em>9</em></span><span>Notes<em>3</em></span></div>
  <div class="toc tnum">
    <div class="ti">Prologue <span class="pg">1</span></div>
    <div class="ti">8 · The ledger <span class="pg">142</span></div>
    <div class="ti">9 · A borrowed direction <span class="pg">157</span></div>
    <div class="ti">10 · Customs <span class="pg">176</span></div>
    <div class="ti on">11 · The harbour road <span class="pg">203</span></div>
    <div class="ti sub">The well at Tamra <span class="pg">203</span></div>
    <div class="ti sub">Weak tea <span class="pg">211</span></div>
    <div class="ti sub">The blue door <span class="pg">216</span></div>
    <div class="ti">12 · What the tide keeps <span class="pg">225</span></div>
    <div class="ti">13 · Salt and sugar <span class="pg">248</span></div>
    <div class="ti">14 · The second crossing <span class="pg">266</span></div>
  </div>
</aside>`;

const ASSIST_SIDE = `<aside class="side right">
  <div class="panel-h">${ico("assist","sm")}Assistant <small>· on this Mac</small><span class="x">${ico("x","sm")}</span></div>
  <div class="asst-acts">
    <span class="on">Explain selection</span><span>Simplify</span><span>Summarize</span><span>Questions to discuss</span><span>Explain this page</span><span>Recap chapter 11</span>
  </div>
  <div class="result">
    <div class="src">“Keep to the inside … The road was older than the salt it carried, and it remembered every cart.”</div>
    <h5>Explain</h5>
    <p>The uncle means two things at once. Practically: stay away from the cliff edge, where the wind is pushing the carts.</p>
    <p>Figuratively, he is treating the road as a witness. It has carried generations of traders before them, and now, with the salt arriving by sea, it is about to lose its purpose. The line sets up the ending of the chapter.</p>
    <div class="fine">Made with Apple Intelligence on this Mac. Nothing left the device.</div>
    <div class="row2"><span class="pbtn">${ico("note","sm")}Save as note</span><span class="pbtn">${ico("copy","sm")}Copy</span></div>
  </div>
</aside>`;

function reader({ tone = "sepia", on = "", left = "", right = "", one = false, extra = "", banner = "", pad = false, mode = "day", fit = false } = {}) {
  const grid = left && right ? "with-both" : left ? "with-left" : right ? "with-right" : "";
  return `${readerTop({ on, pad })}
  <div class="rbody ${grid}">${left}${readerPage({ one, banner, fit })}${right}</div>${extra}`;
}

/* ---------------------------------------------------------------- frames */
const FRAMES = [];
const frame = (o) => FRAMES.push(o);

/* ---------------------------------------------------------------- render */
function renderFrames(host) {
  for (const f of FRAMES) {
    const sec = document.createElement("section");
    sec.className = "dir"; sec.id = f.id;
    const isPad = f.cls.includes("pad");
    sec.innerHTML = `<div class="frame-label">${f.title} · ${f.sub}</div>
      <section class="screen ${f.cls}" data-name="${f.id}" data-chrome="none"${f.dense ? " data-dense" : ""}>${f.html}${isPad ? statusbar(f.darkTop || (f.status && f.cls.includes("night"))) : ""}${f.phone ? phonebar(f.cls.includes("night") || f.cls.includes("tone-night")) : ""}</section>
      <ul class="fixes">${f.fixes.map((x, i) => `<li><b class="n">${i + 1}</b><span><span class="tag ${x[0]}">${x[1]}</span>${x[2]}</span></li>`).join("")}</ul>`;
    host.append(sec);
    const scr = sec.querySelector(".screen");
    if (!navigator.webdriver) for (const [x, y, n] of f.pins || []) scr.insertAdjacentHTML("beforeend", `<span class="pin" style="left:${x}%;top:${y}%">${n}</span>`);
  }
}

/* minis: scaled clones (before/after, storyboards) */
function fillMinis(minis) {
  for (const el of document.querySelectorAll("[data-mini]")) {
    el.innerHTML = minis[el.dataset.mini];
    const m = el.firstElementChild;
    m.querySelectorAll(".traffic").forEach((t) => t.setAttribute("data-system", ""));
    if (el.classList.contains("mframe2")) {
      const fit = () => { m.style.transform = `scale(${el.clientWidth / 1440})`; };
      new ResizeObserver(fit).observe(el); fit();
    } else {
      m.style.height = "660px";
    }
  }
}

/* Gui / normal browser: scale frames to fit. Shooter (webdriver) sees native size. */
function finishPage() {
  if (!navigator.webdriver) {
    const fit = () => {
      const avail = document.documentElement.clientWidth - 96;
      for (const s of document.querySelectorAll(".screen")) {
        const w = s.offsetWidth + (s.classList.contains("pad") || s.classList.contains("phone") ? 56 : 0);
        s.style.zoom = Math.min(1, avail / w);
      }
    };
    addEventListener("resize", fit); fit();
  } else {
    document.querySelector(".compare")?.closest("section")?.remove();
    document.querySelector(".sheet-head")?.remove();
    document.querySelector(".toc-nav")?.remove();
    for (const l of document.querySelectorAll(".frame-label, .fixes, .page-links")) l.remove();
  }
}
