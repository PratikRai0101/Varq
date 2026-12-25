/* Varq — Blue hour. Interactive Mac + iPad prototype. */
(() => {
  'use strict';

  /* ---------------------------------------------------------------- icons */
  document.body.insertAdjacentHTML('afterbegin', `<svg width="0" height="0" style="position:absolute" aria-hidden="true">
    <symbol id="i-search" viewBox="0 0 24 24"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5 20 20"/></symbol>
    <symbol id="i-plus" viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></symbol>
    <symbol id="i-minus" viewBox="0 0 24 24"><path d="M5 12h14"/></symbol>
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
    <symbol id="i-trash" viewBox="0 0 24 24"><path d="M5 7h14M9 7V5h6v2M7 7l1 13h8l1-13M10 11v5M14 11v5"/></symbol>
  </svg>`);

  const ico = (id, cls = '') => `<svg class="ico ${cls}" aria-hidden="true"><use href="#i-${id}"/></svg>`;
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];
  const cap = (s) => s.charAt(0).toUpperCase() + s.slice(1);
  const traffic = '<div class="traffic" data-system><i></i><i></i><i></i></div>';
  const COLOR_NAMES = { y: 'Yellow', s: 'Saffron', g: 'Green', p: 'Pink' };
  const COLOR_DOTS = { y: '#F6E65C', s: '#E6AA5A', g: '#92E66B', p: '#FF7EB6' };
  const COLOR_BG = {
    y: 'rgba(246,230,92,.55)',
    s: 'rgba(230,170,90,.5)',
    g: 'rgba(146,230,107,.45)',
    p: 'rgba(255,126,182,.38)',
  };
  const COLOR_ORDER = ['y', 's', 'g', 'p'];

  /* ---------------------------------------------------------------- data */
  const BOOKS = [
    {
      id: 'salt-road', slug: 'salt-road', title: 'The Salt Road', author: 'Nadia Farouk, translated by Leila Haddad',
      shortAuthor: 'Nadia Farouk', format: 'EPUB', pct: 62, page: 214, pages: 346,
      chapter: 'Chapter 11 · The harbour road', added: '2 Dec', addedOrder: 12, collections: ['monsoon'],
      desc: "A boy travels with his uncle's salt caravan along the coast road in the last season before the salt comes by sea. A short novel about the end of a trade, told in the order he remembers it.",
    },
    {
      id: 'monsoon', slug: 'monsoon', title: 'Notes on a Monsoon', author: 'Ila Deshmukh',
      shortAuthor: 'Ila Deshmukh', format: 'EPUB', pct: 24, page: 50, pages: 208,
      chapter: 'Chapter 4 · First rain', added: '28 Nov', addedOrder: 9, collections: ['monsoon'],
    },
    {
      id: 'paper-lanterns', slug: 'paper-lanterns', title: 'Paper Lanterns', author: 'Kenji Watanabe',
      shortAuthor: 'Kenji Watanabe', format: 'EPUB', pct: 73, page: 210, pages: 288,
      chapter: 'Chapter 9 · The river at dusk', added: '1 Dec', addedOrder: 11, collections: [],
    },
    {
      id: 'cartographer', slug: 'cartographer', title: 'The Compass and the Cartographer', author: 'Tomás Ferreira',
      shortAuthor: 'Tomás Ferreira', format: 'EPUB', pct: 41, page: 169, pages: 412,
      chapter: 'Chapter 6 · The map room', added: '19 Nov', addedOrder: 6, collections: ['research'],
    },
    {
      id: 'collected-weather', slug: 'collected-weather', title: 'Collected Weather', author: 'Hana Suzuki',
      shortAuthor: 'Hana Suzuki', format: 'EPUB', pct: 9, page: 16, pages: 176,
      chapter: 'Chapter 1 · Low pressure', added: '5 Dec', addedOrder: 15, collections: ['monsoon'],
    },
    {
      id: 'rainfall', slug: null, coverTone: 'alt2', title: 'Western Ghats Rainfall, 1901–2020', author: 'S. Kulkarni and R. Iyer',
      shortAuthor: 'S. Kulkarni', format: 'PDF', pct: 12, page: 14, pages: 212,
      chapter: 'Chapter 3 · Onset and withdrawal', added: '3 Dec', addedOrder: 13, collections: ['research'],
    },
    {
      id: 'nightjar', slug: 'nightjar', title: 'Nightjar', author: 'D. K. Bhatt',
      shortAuthor: 'D. K. Bhatt', format: 'CBZ', pct: 55, page: 12, pages: 32,
      chapter: 'Issue 01', added: '22 Nov', addedOrder: 7, collections: ['comics'],
    },
    {
      id: 'cold-coast', slug: 'cold-coast', title: 'Field Notes from a Cold Coast', author: 'Ewan MacLeod',
      shortAuthor: 'Ewan MacLeod', format: 'EPUB', pct: 88, page: 174, pages: 198,
      chapter: 'Chapter 12 · The light', added: '25 Nov', addedOrder: 8, collections: ['monsoon'],
    },
    {
      id: 'small-machines', slug: 'small-machines', title: 'A Grammar of Small Machines', author: 'O. V. Lindqvist',
      shortAuthor: 'O. V. Lindqvist', format: 'EPUB', pct: 33, page: 100, pages: 304,
      chapter: 'Chapter 5 · Levers', added: '17 Nov', addedOrder: 5, collections: ['research'],
    },
    {
      id: 'weight-of-water', slug: 'weight-of-water', title: 'The Weight of Water', author: 'Amara Okonkwo',
      shortAuthor: 'Amara Okonkwo', format: 'EPUB', pct: 100, page: 264, pages: 264,
      chapter: 'Chapter 18 · Low tide', added: '1 Nov', addedOrder: 4, collections: [],
    },
    {
      id: 'indigo-alphabet', slug: 'indigo-alphabet', title: 'An Indigo Alphabet', author: 'Meera Joshi',
      shortAuthor: 'Meera Joshi', format: 'EPUB', pct: 100, page: 64, pages: 64,
      chapter: 'Chapter 26 · Z is for zero', added: '12 Nov', addedOrder: 3, collections: [],
    },
    {
      id: 'jali', slug: 'jali', title: 'Jali', author: 'Priya Raghunathan',
      shortAuthor: 'Priya Raghunathan', format: 'EPUB', pct: 0, page: 1, pages: 120,
      chapter: 'Essay 2 · Light through stone', added: '6 Dec', addedOrder: 16, collections: ['research'],
    },
    {
      id: 'ninth-gate', slug: 'ninth-gate', title: 'The Ninth Gate of the Garden', author: 'Reza Mirza',
      shortAuthor: 'Reza Mirza', format: 'EPUB', pct: 0, page: 1, pages: 384,
      chapter: 'Chapter 1 · The first gate', added: '30 Nov', addedOrder: 10, collections: [],
    },
    {
      id: 'long-afternoon', slug: 'long-afternoon', title: 'The Long Afternoon', author: 'Sofia Marchetti',
      shortAuthor: 'Sofia Marchetti', format: 'EPUB', pct: 0, page: 1, pages: 240,
      chapter: 'Chapter 1 · The house', added: '28 Oct', addedOrder: 2, collections: [],
    },
    {
      id: 'tin-roofs', slug: 'tin-roofs', title: 'The Tin Roofs', author: 'S. Rao',
      shortAuthor: 'S. Rao', format: 'CBZ', pct: 0, page: 1, pages: 24,
      chapter: 'Issue 01', added: '4 Dec', addedOrder: 14, collections: ['comics'],
    },
    {
      id: 'blue-door', slug: null, coverTone: 'alt2', title: 'The Blue Door', author: 'Anonymous',
      shortAuthor: 'Anonymous', format: 'EPUB', pct: 47, page: 103, pages: 220,
      chapter: 'Chapter 7 · The blue door', added: '14 Nov', addedOrder: 3, collections: ['private'], private: true,
    },
    {
      id: 'monsoon-letters', slug: null, coverTone: 'alt', title: 'Monsoon Letters', author: 'Anonymous',
      shortAuthor: 'Anonymous', format: 'EPUB', pct: 0, page: 1, pages: 180,
      chapter: 'Chapter 1 · June', added: '9 Nov', addedOrder: 2, collections: ['private'], private: true,
    },
  ];

  const SHELF_VIEWS = [
    { id: 'all', label: 'All books', icon: 'book' },
    { id: 'reading', label: 'Reading', icon: 'clock' },
    { id: 'notstarted', label: 'Not started', icon: 'cards' },
    { id: 'finished', label: 'Finished', icon: 'check' },
  ];
  const SORT_LABELS = { recent: 'Recently read', title: 'Title A–Z', author: 'Author', added: 'Date added' };
  const SORT_OPTIONS = [
    ['recent', 'Recently read'],
    ['title', 'Title A–Z'],
    ['author', 'Author A–Z'],
    ['added', 'Date added'],
  ];

  const SALT_TOC = [
    { t: 'Prologue', pg: 1 },
    { t: '8 · The ledger', pg: 142 },
    { t: '9 · A borrowed direction', pg: 157 },
    { t: '10 · Customs', pg: 176 },
    { t: '11 · The harbour road', pg: 203 },
    { t: 'The well at Tamra', pg: 203, sub: true },
    { t: 'Weak tea', pg: 211, sub: true },
    { t: 'The blue door', pg: 216, sub: true },
    { t: '12 · What the tide keeps', pg: 225 },
    { t: '13 · Salt and sugar', pg: 248 },
    { t: '14 · The second crossing', pg: 266 },
  ];

  const SALT_HTML = `
    <h2><small>CHAPTER 11</small>The harbour road</h2>
    <p class="first">By the time the carts reached the harbour road the salt had begun to sing. Ilyas heard it first: a dry whisper under the canvas, like sand poured slowly from one palm into another. His grandmother had told him that salt remembered the sea it came from and grew restless near water, and he had laughed, because he was nine and everything she said sounded like a story.</p>
    <p>He was not laughing now. The road ran along the cliff for a mile before it dropped to the quay, and the wind off the water pushed at the carts until the mules leaned into it with their ears flat. Below, <mark class="y" data-hl="h1">the boats were coming in on the evening tide, their sails the colour of weak tea.</mark><button class="notepin" data-action="note-pin" data-hl="h1" aria-label="Open note on this highlight">1</button></p>
    <p>“Keep to the inside,” his uncle said, without turning. He had not spoken since the well at Tamra, and his voice came out rough, as if it had been folded and put away too long.</p>
    <p><mark class="s" data-hl="h2">The road was older than the salt it carried, and it remembered every cart.</mark> Ilyas did not know what that meant, so he did what he always did with things he did not understand: he folded the sentence small and kept it, to open later, when he was older and the world had explained itself.</p>
    <p>The harbour master’s house stood at the bottom of the hill, whitewashed, with a blue door that had been painted so many times it had lost its corners. A woman sat on the step shelling peas into her lap. She looked at the carts, and then at the sky, and then at Ilyas, as if the three of them were part of the same sum.</p>
    <p>“You’re late,” she said. “The salt came by sea this year.”</p>
    <p>His uncle stopped the first cart. For a long moment nobody moved, not the mules, not the men, not the woman with her peas, and Ilyas understood that something had ended on this road that had been going on for longer than anyone could remember, and that he had been there to see it.</p>
    <p><mark class="s" data-hl="h6">The sea, unbothered, went on bringing in the boats.</mark></p>`;

  const EXCERPT_TEXT = {
    monsoon: [
      'The rain did not arrive so much as lean against the house, all at once, as if it had been waiting behind the hills for someone to say the word.',
      'For weeks the veranda had been a place of small negotiations: a chair moved out of the sun, a cloth over the dust, the dog refusing to sleep anywhere the roof had a new seam. Then the first drops struck the tiles like gravel and everyone stopped talking.',
      'Ayya stood in the doorway with a cup of tea going cold in her hands. “There,” she said. “Now it’s a monsoon.”',
    ],
    'paper-lanterns': [
      'The lanterns were lit at dusk, one by one along the river wall, until the water had a second sky in it.',
      'Kenji watched the boy crouch with a taper in his hand, steady as a heron. The paper had been folded that morning and still held the crease of someone’s thumbnail. When the candle caught, the whole lantern seemed to breathe.',
      '“They’ll be down by the bridge by ten,” the boy said. “They always are.”',
    ],
    cartographer: [
      'In the map room the light was the colour of old brass, and the charts lay open under it like things waiting to be believed.',
      'Tomás found the coast where he had left it, half a finger from the edge of the paper. The ink had faded to the brown of weak tea. Someone had written <i>Here be dragons</i> in the margin and later crossed it out, which he thought was the most honest thing in the room.',
      'The compass on the table did not point north. It pointed at the window, and the window looked out on the river.',
    ],
    jali: [
      'A jali is not a window. A window asks to be opened; a jali asks you to stay a while and watch the light arrive in pieces.',
      'The stone screens of the old houses were cut so precisely that the afternoon came through them as a pattern on the floor, moving with the sun and with the wind. Nothing was hidden. Everything was shown in part.',
    ],
    genericA: [
      'The house was quiet in the way houses are just before something changes. Outside, the lane held its breath.',
      'She had come back for the small things: a cup with a chip in the rim, the key that no longer opened anything, a photograph taken before she was old enough to remember being in it.',
      'The light moved across the floor and stopped at her shoes. For a while she let it stay there.',
    ],
    genericB: [
      'At the edge of town the road gave up its name and became a direction. The fields on either side were the colour of tea after the bag has been left too long.',
      'A man was walking ahead of her with a bundle of cane over one shoulder. He did not look back, and she did not catch up, and for a mile they kept the same pace.',
      'Later she would remember this as the beginning of the journey, though nothing had begun yet.',
    ],
  };

  const DOCS = {
    'salt-road': {
      pageHtml: null,
      highlights: [
        { id: 'h1', color: 'y', quote: 'the boats were coming in on the evening tide, their sails the colour of weak tea.', page: 214, chapter: 'Chapter 11 · The harbour road', date: 'Today, 21:31', note: 'Tea-coloured sails again, the same image as the prologue. Is the sea the thing being described all along?' },
        { id: 'h2', color: 's', quote: 'The road was older than the salt it carried, and it remembered every cart.', page: 214, chapter: 'Chapter 11 · The harbour road', date: 'Today, 21:18', note: null },
        { id: 'h5', color: 'y', quote: 'Salt remembers the sea it came from and grows restless near water.', page: 203, chapter: 'Chapter 11 · The harbour road', date: 'Thu 10 Dec', note: 'Grandmother’s warning — check whether it returns in ch. 14.' },
        { id: 'h6', color: 's', quote: 'The sea, unbothered, went on bringing in the boats.', page: 220, chapter: 'Chapter 11 · The harbour road', date: 'Tue 8 Dec', note: null },
        { id: 'h3', color: 'g', quote: 'Every border is a rumour until someone is stopped at it.', page: 188, chapter: 'Chapter 10 · Customs', date: 'Sat 12 Dec', note: null },
        { id: 'h4', color: 'p', quote: 'She counted the coins twice, the second time out loud, so the coins would know.', page: 181, chapter: 'Chapter 10 · Customs', date: 'Sat 12 Dec', note: 'Counting as ritual. Compare with Okonkwo, ch. 4.' },
      ],
    },
  };

  const DOCS_SEQ = { n: 100 };
  let hlSeq = 100;
  let colSeq = 0;
  let activePalette = null;

  const state = {
    screen: 'library',
    view: 'all',
    search: '',
    sort: 'recent',
    privateUnlocked: false,
    railOpen: false,
    previewOverride: null,
    focusSearch: false,
    ui: {
      addMenu: false,
      sortMenu: false,
      importOpen: false,
      settingsOpen: false,
      touchIdOpen: false,
      newCollection: false,
    },
    prefs: {
      theme: 'auto',
      pageTone: 'auto',
      typeface: 'ny',
      size: 19,
      spacing: 'comfortable',
      margin: 'medium',
      layout: 'spread',
      comicDir: 'ltr',
      comicPages: 'spread',
    },
    collections: [
      { id: 'monsoon', name: 'Monsoon reading' },
      { id: 'comics', name: 'Comics' },
      { id: 'research', name: 'Research' },
      { id: 'private', name: 'Private', private: true },
    ],
    reader: null,
    pdf: null,
    comic: null,
  };

  /* ---------------------------------------------------------------- helpers */
  const bookById = (id) => BOOKS.find((b) => b.id === id);
  const isPrivate = (b) => !!b.private;
  const publicBooks = () => BOOKS.filter((b) => !b.private);
  const privateBooks = () => BOOKS.filter((b) => b.private);
  const getDoc = (id) => {
    if (!DOCS[id]) DOCS[id] = { pageHtml: null, highlights: [] };
    return DOCS[id];
  };
  const viewLabel = (id) => {
    const s = SHELF_VIEWS.find((v) => v.id === id);
    if (s) return s.label;
    if (id === 'private') return 'Private';
    const c = state.collections.find((c) => c.id === id);
    return c ? c.name : 'All books';
  };
  const booksInView = (id) => {
    if (id === 'all') return publicBooks();
    if (id === 'reading') return publicBooks().filter((b) => b.pct > 0 && b.pct < 100);
    if (id === 'notstarted') return publicBooks().filter((b) => !b.pct);
    if (id === 'finished') return publicBooks().filter((b) => b.pct >= 100);
    return BOOKS.filter((b) => (b.collections || []).includes(id));
  };
  const viewCount = (id) => booksInView(id).length;
  const sortTitle = (t) => t.replace(/^(a|an|the)\s+/i, '');
  const sortBooks = (list, mode) => {
    const arr = [...list];
    if (mode === 'title') arr.sort((a, b) => sortTitle(a.title).localeCompare(sortTitle(b.title), 'en', { sensitivity: 'base' }));
    else if (mode === 'author') arr.sort((a, b) => (a.shortAuthor || a.author).localeCompare(b.shortAuthor || b.author, 'en', { sensitivity: 'base' }) || sortTitle(a.title).localeCompare(sortTitle(b.title)));
    else if (mode === 'added') arr.sort((a, b) => b.addedOrder - a.addedOrder);
    return arr;
  };
  const statusOf = (b) => {
    if (!b.pct) return { kind: 'new', label: 'New', pct: 0 };
    if (b.pct >= 100) return { kind: 'done', label: 'Finished', pct: 100 };
    return { kind: 'reading', label: b.pct + '%', pct: b.pct };
  };
  const shortChapter = (label) => {
    if (!label) return '';
    const i = label.indexOf('·');
    return (i >= 0 ? label.slice(i + 1) : label).trim();
  };
  const chapterNumber = (label) => {
    const m = /(\d+)/.exec(label || '');
    return m ? m[1] : '1';
  };
  const parseChapter = (label) => {
    const parts = (label || '').split('·').map((s) => s.trim()).filter(Boolean);
    if (parts.length > 1) return { num: parts[0].toUpperCase(), title: parts.slice(1).join(' · ') };
    return { num: 'CHAPTER 1', title: label || 'Chapter 1' };
  };
  const coverHtml = (b, small = false) => {
    if (b.slug) return `<img src="covers/${b.slug}.svg" alt="">`;
    return `<div class="typeset ${b.coverTone || ''}${small ? ' sm' : ''}"><div class="tt">${esc(b.title)}</div><div class="ta">${esc(b.shortAuthor || b.author)}</div><div class="tf">${esc(b.format)}</div></div>`;
  };

  const mq = window.matchMedia('(prefers-color-scheme: dark)');
  const isNight = () => {
    if (state.prefs.theme === 'night') return true;
    if (state.prefs.theme === 'day') return false;
    return mq.matches;
  };

  /* ---------------------------------------------------------------- device logic */
  function getDevice() {
    const qp = new URLSearchParams(location.search);
    const embed = qp.get('embed') === '1';
    const narrow = window.innerWidth <= 1366 && window.innerHeight >= 600 && window.innerHeight >= window.innerWidth * 0.6;
    let type;
    let native = false;
    let framed = false;
    const forcedParam = qp.get('device');
    if (forcedParam === 'mac' || forcedParam === 'ipad' || forcedParam === 'ipad-p') type = forcedParam;
    else if (narrow) {
      type = window.innerHeight > window.innerWidth * 1.02 ? 'ipad-p' : 'ipad';
      native = true;
    } else if (state.previewOverride) type = state.previewOverride;
    else type = 'mac';
    const ipad = type !== 'mac';
    const portrait = type === 'ipad-p';
    if (ipad) {
      if (native) framed = false;
      else if (window.innerWidth > 1366 && (state.previewOverride || (forcedParam && forcedParam !== 'mac'))) framed = true;
      else if (window.innerWidth > 1366) framed = true;
      else native = true;
    }
    const dims = type === 'ipad' ? { w: 1210, h: 834 } : type === 'ipad-p' ? { w: 834, h: 1210 } : null;
    return { type, ipad, portrait, framed, native, dims, embed };
  }

  function applyStage(dev) {
    const stage = $('#stage');
    const device = $('#device');
    const cap = $('#device-caption');
    if (!stage || !device) return;
    stage.className = 'stage' + (dev.framed ? ' framed' : '') + (dev.native ? ' native' : '');
    if (dev.framed && dev.dims) {
      device.style.width = dev.dims.w + 'px';
      device.style.height = dev.dims.h + 'px';
      const k = Math.min((window.innerWidth - 76) / (dev.dims.w + 28), (window.innerHeight - 96) / (dev.dims.h + 28), 1);
      device.style.transform = `scale(${k})`;
      if (cap) cap.textContent = `iPad Pro 11″ · ${dev.portrait ? 'portrait' : 'landscape'} · ${dev.dims.w} × ${dev.dims.h}`;
    } else {
      device.style.width = '100%';
      device.style.height = '100%';
      device.style.transform = 'none';
    }
  }

  function chromeFor(dev, night) {
    if (!dev.ipad) return '';
    let ink;
    if (state.screen === 'comic') ink = '#F6F1E7';
    else if (state.screen === 'reader') ink = state.reader && state.reader.tone === 'night' ? '#E9E4D8' : '#2E2717';
    else if (state.screen === 'pdf') ink = night ? '#E9E4D8' : '#2E2717';
    else ink = night ? '#F6F1E7' : '#1C2348';
    return `<div class="statusbar" data-system style="color:${ink}"><span class="tnum">Mon 21 Dec&nbsp;&nbsp;21:47</span><span class="sb-right">
      <svg width="17" height="12" viewBox="0 0 17 12" aria-hidden="true"><path d="M8.5 2.2c2.4 0 4.6.9 6.2 2.5l1.1-1.1A10.2 10.2 0 0 0 8.5.6 10.2 10.2 0 0 0 1.2 3.6l1.1 1.1A8.6 8.6 0 0 1 8.5 2.2Zm0 3.3c1.5 0 2.9.6 3.9 1.6l1.1-1.1a7 7 0 0 0-10 0l1.1 1.1c1-1 2.4-1.6 3.9-1.6Zm0 3.3c.6 0 1.2.2 1.6.7L8.5 11 6.9 9.5c.4-.5 1-.7 1.6-.7Z" fill="currentColor"/></svg>
      <span class="tnum" style="font-size:13px">64%</span>
      <svg width="27" height="13" viewBox="0 0 27 13" aria-hidden="true"><rect x=".5" y=".5" width="23" height="12" rx="3.5" fill="none" stroke="currentColor" opacity=".45"/><rect x="2" y="2" width="13" height="9" rx="2" fill="currentColor"/><path d="M25 4.5v4c.8-.3 1.4-1.1 1.4-2s-.6-1.7-1.4-2Z" fill="currentColor" opacity=".5"/></svg>
    </span></div><div class="home-bar" data-system style="color:${ink}"></div>`;
  }

  /* ---------------------------------------------------------------- toast */
  let toastTimer = null;
  function toast(msg) {
    const el = $('#toast');
    if (!el) return;
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('show'), 2200);
  }

  /* ---------------------------------------------------------------- library data helpers */
  function searchData() {
    const q = state.search.trim().toLowerCase();
    if (!q) return { titles: [], authors: [], privateMatch: 0, total: 0 };
    const pub = publicBooks();
    const titles = pub.filter((b) => b.title.toLowerCase().includes(q));
    const authors = pub.filter((b) => !titles.includes(b) && (b.author.toLowerCase().includes(q) || (b.shortAuthor || '').toLowerCase().includes(q)));
    const priv = privateBooks().filter((b) => b.title.toLowerCase().includes(q) || b.author.toLowerCase().includes(q));
    return { titles, authors, privateMatch: state.privateUnlocked ? 0 : priv.length, total: titles.length + authors.length };
  }
  function searchResultCount() { return searchData().total; }

  function markText(text, q) {
    const safe = esc(text);
    if (!q) return safe;
    const qq = q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    try {
      return safe.replace(new RegExp(qq, 'ig'), (m) => `<u>${m}</u>`);
    } catch (e) { return safe; }
  }

  function crumbContent() {
    if (state.search.trim()) {
      return `Search<span class="count tnum">${searchResultCount()}</span>`;
    }
    const label = viewLabel(state.view);
    const icon = state.view === 'private' ? ico('lock', 'sm') : '';
    return `${icon}<span>${esc(label)}</span><span class="count tnum">${viewCount(state.view)}</span>`;
  }

  /* ---------------------------------------------------------------- library render */
  function railHtml() {
    const railRows = SHELF_VIEWS.map((v) => {
      const on = state.view === v.id && !state.search.trim();
      return `<button class="row${on ? ' on' : ''}" data-action="set-view" data-view="${v.id}" ${on ? 'aria-current="true"' : ''}>${ico(v.icon, 'sm')}<span>${esc(v.label)}</span><span class="n tnum">${viewCount(v.id)}</span></button>`;
    }).join('');
    const cols = state.collections.filter((c) => !c.private).map((c) => {
      const on = state.view === c.id && !state.search.trim();
      return `<button class="row${on ? ' on' : ''}" data-action="set-view" data-view="${c.id}" ${on ? 'aria-current="true"' : ''}><span>${esc(c.name)}</span><span class="n tnum">${viewCount(c.id)}</span></button>`;
    }).join('');
    const priv = state.collections.find((c) => c.private);
    const privOn = state.view === 'private' && !state.search.trim();
    return `<aside class="rail${state.railOpen ? ' open' : ''}" aria-label="Library">
      <div class="sys">${traffic}</div>
      <div class="brandrow">
        <button class="wordmark" data-action="open-settings" title="Settings (⌘,)">Varq</button>
        <button class="rail-gear" data-action="open-settings" aria-label="Settings" title="Settings (⌘,)">${ico('gear', 'sm')}</button>
      </div>
      <h4>Shelves</h4>
      ${railRows}
      <h4>Collections<button class="add" data-action="open-newcol" title="New collection" aria-label="New collection">${ico('plus', 'sm')}</button></h4>
      ${cols}
      ${priv ? `<button class="row${privOn ? ' on' : ''}" data-action="set-view" data-view="private" ${privOn ? 'aria-current="true"' : ''}>${ico('lock', 'sm')}<span>Private</span><span class="n tnum">${viewCount('private')}</span></button>` : ''}
      <div class="week">
        <svg viewBox="0 0 200 64" aria-hidden="true">
          <path d="M8 60 A92 52 0 0 1 192 60" fill="none" stroke="currentColor" stroke-opacity=".5" stroke-width="1.5" stroke-dasharray="2 5"/>
          <path d="M8 60 A92 52 0 0 1 134 11.6" fill="none" stroke="var(--sun)" stroke-width="2.5"/>
          <circle cx="134" cy="11.6" r="7" fill="var(--sun)"/><path d="M0 60 H200" stroke="currentColor" stroke-opacity=".6"/>
        </svg>
        <div class="v tnum">4 h 12 m</div>
        <div class="s">read this week, mostly after 21:00</div>
      </div>
    </aside>`;
  }

  function addMenuHtml() {
    if (!state.ui.addMenu) return '';
    return `<div class="menu add-menu" role="menu">
      <button class="mi" role="menuitem" data-action="open-import">${ico('plus', 'sm')}<span>Add books…</span><span class="kbd">⌘O</span></button>
      <button class="mi" role="menuitem" data-action="open-import">${ico('down', 'sm')}<span>Add a folder…</span><span class="kbd">⇧⌘O</span></button>
    </div>`;
  }
  function sortMenuHtml() {
    if (!state.ui.sortMenu) return '';
    return `<div class="menu sort-menu" role="menu">
      ${SORT_OPTIONS.map(([id, label]) => `<button class="mi${state.sort === id ? ' on' : ''}" role="menuitemradio" aria-checked="${state.sort === id}" data-action="set-sort" data-sort="${id}"><span style="width:16px;display:inline-block">${state.sort === id ? '✓' : ''}</span><span>${label}</span></button>`).join('')}
    </div>`;
  }

  function barHtml(dev) {
    const isPrivateView = state.view === 'private' && !state.search.trim();
    const locked = isPrivateView && !state.privateUnlocked;
    const sidebarBtn = dev.portrait ? `<button class="sidebar-btn" data-action="toggle-rail" aria-label="Show shelves and collections">${ico('sidebar')}</button>` : '';
    if (locked) {
      return `<div class="bar">
        ${sidebarBtn}
        <span class="crumb" id="crumb-main">${crumbContent()}</span>
        <span class="bar-spacer"></span>
        <div class="bar-actions">
          <div class="anchor"><button class="tb solid" data-action="toggle-add" aria-haspopup="menu" aria-expanded="${state.ui.addMenu}">${ico('plus', 'sm')}Add${ico('chev', 'sm')}</button>${addMenuHtml()}</div>
        </div>
      </div>`;
    }
    return `<div class="bar">
      ${sidebarBtn}
      <span class="crumb" id="crumb-main">${crumbContent()}</span>
      <span class="bar-spacer"></span>
      ${isPrivateView ? '' : `<div class="search">${ico('search', 'sm')}<input id="search-input" type="text" placeholder="Search titles and authors" value="${esc(state.search)}" autocomplete="off" spellcheck="false" aria-label="Search titles and authors"><button class="clear" data-action="clear-search" aria-label="Clear search" ${state.search ? '' : 'hidden'}>${ico('x', 'sm')}</button></div>`}
      <div class="bar-actions">
        ${isPrivateView ? '' : `<div class="anchor"><button class="tb sort-btn" data-action="toggle-sort" aria-haspopup="menu" aria-expanded="${state.ui.sortMenu}" title="Sort">${ico('sort', 'sm')}<span class="lbl">${SORT_LABELS[state.sort]}</span></button>${sortMenuHtml()}</div>`}
        ${state.view === 'private' && state.privateUnlocked ? `<button class="tb" data-action="lock-private">${ico('lock', 'sm')}<span class="lbl">Lock</span></button>` : ''}
        <div class="anchor"><button class="tb solid" data-action="toggle-add" aria-haspopup="menu" aria-expanded="${state.ui.addMenu}">${ico('plus', 'sm')}Add${ico('chev', 'sm')}</button>${addMenuHtml()}</div>
      </div>
    </div>`;
  }

  function bookCard(b, { lockBadge = false } = {}) {
    const st = statusOf(b);
    const badge = (b.private || lockBadge) ? `<span class="lockbadge" aria-hidden="true">${ico('lock', 'sm')}</span>` : '';
    return `<button class="book" data-action="open-book" data-id="${b.id}" aria-label="${esc(b.title)} by ${esc(b.author)}">
      <span class="cv">${coverHtml(b)}${badge}</span>
      <span class="bar3"><b style="width:${st.pct}%"></b></span>
      <span class="t">${esc(b.title)}</span>
      <span class="a">${esc(b.author)}</span>
      <span class="st${st.kind === 'new' ? ' new' : ''}">${st.label}</span>
    </button>`;
  }

  function heroHtml() {
    return `<section class="sky">
      <div class="sun"></div>
      <div class="copy">
        <div class="when">Last read yesterday at 23:04</div>
        <h1>The Salt Road</h1>
        <div class="by">Nadia Farouk, translated by Leila Haddad</div>
        <p class="line">Chapter 11, The harbour road. <b>Page 214 of 346</b>, 62% read, about 3 h 40 m left.</p>
        <div class="acts">
          <button class="cta" data-action="open-book" data-id="salt-road">${ico('book', 'sm')}Continue on page 214</button>
          <button class="ghost" data-action="open-book" data-id="salt-road" data-sidebar="contents">Contents</button>
        </div>
      </div>
      <button class="now-btn" data-action="open-book" data-id="salt-road" aria-label="Continue reading The Salt Road"><img src="covers/salt-road.svg" alt=""></button>
    </section>
    <div class="horizon"></div>`;
  }

  function miniSkyHtml(label, n, kind) {
    return `<section class="sky mini">
      <div class="sun"></div>
      <div class="copy">
        <div class="when">${kind} · ${n} ${n === 1 ? 'book' : 'books'}</div>
        <h1>${esc(label)}</h1>
      </div>
    </section>
    <div class="horizon"></div>`;
  }

  function renderShelfBody() {
    const view = state.view;
    const isPriv = view === 'private';
    const books = sortBooks(booksInView(view), state.sort);
    const showHero = !isPriv && ['all', 'reading', 'monsoon'].includes(view) && books.some((b) => b.id === 'salt-road');
    const label = viewLabel(view);
    if (showHero) {
      const shelfBooks = books.filter((b) => b.id !== 'salt-road');
      return `${heroHtml()}
        <div class="landpart">
          <div class="shelf-head"><h3>On the shelf</h3><span class="tnum">${shelfBooks.length} more</span></div>
          <div class="shelf-scroll"><div class="shelf">${shelfBooks.map((b) => bookCard(b)).join('')}</div></div>
        </div>`;
    }
    const kind = isPriv ? 'Collection' : (SHELF_VIEWS.some((v) => v.id === view) ? 'Shelf' : 'Collection');
    const shelfHtml = books.length
      ? `<div class="shelf-scroll solo-scroll"><div class="shelf">${books.map((b) => bookCard(b, { lockBadge: isPriv })).join('')}</div></div>`
      : `<div class="collection-empty">
          <div class="glyph" style="width:120px;height:60px;position:relative;overflow:hidden;margin-bottom:6px"><i style="position:absolute;left:20px;top:20px;width:80px;height:80px;border-radius:50%;background:var(--sun);display:block"></i><b style="position:absolute;left:0;right:0;bottom:0;height:1px;background:var(--ink-3);display:block"></b></div>
          <h3>Nothing in ${esc(label)} yet</h3>
          <p>Add books to this collection from a book’s menu, or drag a cover onto it in the sidebar.</p>
          <div class="acts"><button class="cta" data-action="open-import">${ico('plus', 'sm')}Add books…</button></div>
        </div>`;
    return `${miniSkyHtml(label, books.length, kind)}<div class="landpart">${shelfHtml}</div>`;
  }

  function renderLockedBody() {
    const n = viewCount('private');
    return `<div class="lockwrap">
      <div class="locksun"><i>${ico('lock')}</i><b></b></div>
      <h2>Private books are locked</h2>
      <p>${n} books are in here. They’re also hidden from All books, search, the hero and Recently read until you open them with Touch ID.</p>
      <div class="acts">
        <button class="cta" data-action="show-touchid">Show with Touch ID</button>
        <button class="ghost" data-action="show-touchid">Use password</button>
      </div>
    </div>`;
  }

  function renderSearchBody() {
    const data = searchData();
    const q = state.search.trim();
    if (!data.total) {
      return `<div class="empty">
        <div class="glyph"><i></i><b></b></div>
        <div class="big">No books match “${esc(q)}”</div>
        <p>Search looks at titles and authors in your library. Check the spelling, or try an author’s surname.</p>
        <div class="acts">
          <button class="cta" data-action="clear-search">Clear search</button>
          <button class="ghost" data-action="open-import">Add books… <span style="color:var(--ink-3)">⌘O</span></button>
        </div>
        ${data.privateMatch ? `<div class="hint" style="margin-top:18px;background:var(--field)">${ico('lock', 'sm')}${data.privateMatch} ${data.privateMatch === 1 ? 'match is' : 'matches are'} in Private and ${data.privateMatch === 1 ? "isn't" : "aren't"} shown.<button class="lnk" data-action="search-private">Show with Touch ID</button></div>` : ''}
      </div>`;
    }
    const row = (b) => {
      const st = statusOf(b);
      const stClass = st.kind === 'new' ? 'st new' : 'st tnum';
      const stText = st.kind === 'new' ? 'New' : st.kind === 'done' ? 'Finished' : `${b.pct}%${b.page ? ` · page ${b.page}` : ''}`;
      return `<button class="rhit" data-action="open-book" data-id="${b.id}">
        <span class="cv">${coverHtml(b, true)}</span>
        <span><span class="t">${markText(b.title, q)}</span><span class="a" style="display:block">${markText(b.author, q)}</span></span>
        <span class="${stClass}">${stText}</span>
      </button>`;
    };
    const privateHint = data.privateMatch
      ? `<div class="hint">${ico('lock', 'sm')}${data.privateMatch} ${data.privateMatch === 1 ? 'match is' : 'matches are'} in Private and ${data.privateMatch === 1 ? "isn't" : "aren't"} shown.<button class="lnk" data-action="search-private">Show with Touch ID</button></div>`
      : '';
    return `<div class="results-wrap"><div class="results">
      ${data.titles.length ? `<div class="rgroup">TITLES · ${data.titles.length}</div>${data.titles.map(row).join('')}` : ''}
      ${data.authors.length ? `<div class="rgroup">AUTHORS · ${data.authors.length}</div>${data.authors.map(row).join('')}` : ''}
      ${privateHint}
    </div></div>`;
  }

  function renderLibraryBody() {
    if (state.search.trim()) return renderSearchBody();
    if (state.view === 'private' && !state.privateUnlocked) return renderLockedBody();
    return renderShelfBody();
  }

  function importPopoverHtml() {
    const row = (cls, inner) => `<div class="irow"><span class="st ${cls}">${inner[0]}</span><div>${inner[1]}</div></div>`;
    return `<div class="imp" role="dialog" aria-label="Adding files">
      <h4>Adding 6 files</h4>
      <div class="sum">3 added · 1 copying · 2 couldn’t be added</div>
      ${row('ok', [ico('check', 'sm'), `<div class="fn">Salt and Stone.epub</div><div class="why">Added to All books</div>`])}
      ${row('ok', [ico('check', 'sm'), `<div class="fn">Field Atlas.pdf · Nightjar 02.cbz</div><div class="why">Added to All books</div>`])}
      ${row('', [`<span class="spin"></span>`, `<div class="fn">Rivers of the Deccan.pdf</div><div class="why tnum">Copying into your library… 64% of 310 MB</div><div class="prog"><b></b></div>`])}
      ${row('bad', [ico('warn', 'sm'), `<div class="fn">Monsoon Letters.epub</div><div class="why">This file is damaged, so Varq couldn’t read it. Try downloading it again.</div><span class="lnk">Show in Finder</span>`])}
      ${row('info', [ico('x', 'sm'), `<div class="fn">The Tin Roofs.mobi</div><div class="why">MOBI isn’t supported. Varq reads EPUB, PDF and CBZ.</div>`])}
      <div class="foot">Originals stay where they are.<button class="tb solid" data-action="close-import">Hide</button></div>
    </div>`;
  }

  /* ---------------------------------------------------------------- overlays: touch id / settings / new collection */
  function touchIdHtml() {
    return `<div class="touchid-scrim" data-action="close-touchid"></div>
      <div class="touchid" role="dialog" aria-modal="true" aria-label="Show private books">
        <button class="fp-btn" data-action="unlock-private" aria-label="Unlock with Touch ID" title="Unlock with Touch ID">
          <svg class="fp" viewBox="0 0 56 56" fill="none" stroke="#FF3B5C" stroke-width="2.4" stroke-linecap="round"><path d="M14 22a15 15 0 0 1 28 0M10 30a19 19 0 0 1 2-10M46 20a19 19 0 0 1 1 14M19 40c-2-4-3-8-3-12a12 12 0 0 1 24 0v3M28 28v6c0 5 2 9 5 12M22 44c-1-3-2-7-2-12a8 8 0 0 1 16 0M40 36c0 3-1 6-2 8M33 30v2"/></svg>
        </button>
        <b>Varq</b>Varq wants to show your private books.<div class="small">Touch ID or enter your password to allow this.</div>
        <div class="btns"><button data-action="unlock-private">Use Password…</button><button data-action="close-touchid">Cancel</button></div>
      </div>`;
  }

  function settingsHtml() {
    const p = state.prefs;
    const seg = (key, options) => `<span class="sseg">${options.map(([v, label]) => `<button class="${p[key] === v ? 'on' : ''}" data-action="set-pref" data-key="${key}" data-value="${v}">${label}</button>`).join('')}</span>`;
    const toneBtn = (val, bg, label) => `<button class="${p.pageTone === val ? 'on' : ''}" data-action="set-pref" data-key="pageTone" data-value="${val}" style="background:${bg}" title="${label}" aria-label="${label}"></button>`;
    return `<div class="modal-scrim" data-action="close-settings"></div>
      <div class="settings-card" role="dialog" aria-modal="true" aria-label="Settings">
        <div class="settings-head"><h3>Settings</h3><button class="x" data-action="close-settings" aria-label="Close settings">${ico('x', 'sm')}</button></div>
        <div class="settings-body">
          <div class="sgroup"><h5>Appearance</h5><div class="sbox">
            <div class="srow"><span class="k">Theme<small>Follow the system, or choose Day or Blue hour.</small></span>${seg('theme', [['auto', 'System'], ['day', 'Day'], ['night', 'Blue hour']])}</div>
          </div></div>
          <div class="sgroup"><h5>Reading defaults</h5><div class="sbox">
            <div class="srow"><span class="k">Page tone<small>Auto uses Sepia in Day and Night in Blue hour.</small></span>
              <span class="mini-tones">${toneBtn('auto', 'linear-gradient(90deg, #F0E6D2 0 50%, #1B2246 50% 100%)', 'Auto')}${toneBtn('paper', '#F5EFE3', 'Paper')}${toneBtn('sepia', '#F0E6D2', 'Sepia')}${toneBtn('night', '#1B2246', 'Night')}</span></div>
            <div class="srow"><span class="k">Typeface</span>${seg('typeface', [['ny', 'New York'], ['geo', 'Georgia']])}</div>
            <div class="srow"><span class="k">Text size</span>
              <span class="sslider"><span style="font:400 13px/1 var(--ny)">A</span><input class="range" type="range" min="16" max="24" step="1" value="${p.size}" data-pref-range="size" aria-label="Default text size"><span style="font:400 17px/1 var(--ny)">A</span><span class="val" id="pref-size-val">${p.size} pt</span></span></div>
            <div class="srow"><span class="k">Line spacing</span>${seg('spacing', [['compact', 'Compact'], ['comfortable', 'Comfortable'], ['airy', 'Airy']])}</div>
            <div class="srow"><span class="k">Margins</span>${seg('margin', [['narrow', 'Narrow'], ['medium', 'Medium'], ['wide', 'Wide']])}</div>
            <div class="srow"><span class="k">Layout</span>${seg('layout', [['single', 'Single'], ['spread', 'Spread']])}</div>
          </div></div>
          <div class="sgroup"><h5>Comics</h5><div class="sbox">
            <div class="srow"><span class="k">Reading direction</span>${seg('comicDir', [['ltr', 'Left to right'], ['rtl', 'Right to left']])}</div>
            <div class="srow"><span class="k">Pages</span>${seg('comicPages', [['single', 'Single'], ['spread', 'Two-page spread']])}</div>
          </div></div>
        </div>
      </div>`;
  }

  function newCollectionHtml() {
    return `<div class="modal-scrim" data-action="close-newcol"></div>
      <div class="settings-card small" role="dialog" aria-modal="true" aria-label="New collection">
        <div class="settings-head"><h3>New collection</h3><button class="x" data-action="close-newcol" aria-label="Close">${ico('x', 'sm')}</button></div>
        <div class="newcol-body">
          <label class="sr-only" for="newcol-input">Collection name</label>
          <input class="text-input" id="newcol-input" placeholder="Collection name" autocomplete="off" spellcheck="false">
          <div class="newcol-actions"><button class="pbtn" data-action="close-newcol">Cancel</button><button class="pbtn pri" data-action="create-collection">Create collection</button></div>
        </div>
      </div>`;
  }

  function renderLibrary(dev) {
    const bar = barHtml(dev);
    const body = `<div class="lib-body" id="lib-body">${renderLibraryBody()}</div>`;
    const overlays = `${state.ui.settingsOpen ? settingsHtml() : ''}${state.ui.newCollection ? newCollectionHtml() : ''}${state.ui.touchIdOpen ? touchIdHtml() : ''}`;
    const railScrim = dev.portrait && state.railOpen ? `<button class="rail-scrim" data-action="close-rail" aria-label="Close shelves"></button>` : '';
    return `<div class="library">
      ${railHtml()}
      <main class="lib">${bar}${body}${state.ui.importOpen ? importPopoverHtml() : ''}</main>
      ${railScrim}
      ${overlays}
    </div>`;
  }

  /* ---------------------------------------------------------------- reader data */
  const SALT_QUOTES = {
    default: '“Keep to the inside,” his uncle said, without turning.',
    h1: 'the boats were coming in on the evening tide, their sails the colour of weak tea.',
    h2: 'The road was older than the salt it carried, and it remembered every cart.',
  };
  const ASSIST_ACTS = [
    ['explain', 'Explain selection'],
    ['simplify', 'Simplify'],
    ['summarize', 'Summarize'],
    ['questions', 'Questions to discuss'],
    ['page', 'Explain this page'],
    ['recap', 'Recap chapter'],
  ];
  function assistantResult(book, act) {
    const ch = chapterNumber(book.chapter);
    const map = {
      explain: {
        title: 'Explain',
        paras: [
          'The uncle means two things at once. Practically: stay away from the cliff edge, where the wind is pushing the carts.',
          'Figuratively, he is treating the road as a witness. It has carried generations of traders before them, and now, with the salt arriving by sea, it is about to lose its purpose. The line sets up the ending of the chapter.',
        ],
      },
      simplify: {
        title: 'In simpler words',
        paras: ['Stay close to the hill and away from the drop. The road is older than the trade it carries, and it remembers everyone who has walked it.'],
      },
      summarize: {
        title: 'Summary',
        paras: [
          'Ilyas and his uncle bring the season’s last salt caravan along the coast road. At the harbour they learn that salt came by sea this year, which means the road trade is ending.',
          'The chapter stays in Ilyas’s point of view, so he understands the change as a feeling before he understands it as a fact.',
        ],
      },
      questions: {
        title: 'Questions to discuss',
        paras: [
          'What does the uncle mean by “keep to the inside”? Is he only warning Ilyas about the cliff?',
          'Why does the chapter end with the sea going on as if nothing has changed?',
          'Where else does tea appear as a way of describing something?',
        ],
      },
      page: {
        title: 'This page',
        paras: [
          'This page turns the caravan’s arrival into an ending. The road gives Ilyas a warning and a remembered sentence; the harbour gives him the reason for both.',
          'Notice the repeated contrast between the sea (unbothered, continuous) and the people (stopped, measuring time by what has ended).',
        ],
      },
      recap: {
        title: `Recap · Chapter ${ch}`,
        paras: [
          'Ilyas travels the final stretch of road with the salt caravan. His uncle is quiet, the cliffs are loud with wind, and the sea below is full of boats.',
          'At the harbour they learn the salt came by sea this year. Nothing is announced as over, but Ilyas sees that the road’s long purpose has ended.',
        ],
      },
    };
    return map[act] || map.explain;
  }

  function initialTocIndex(book) {
    if (book.id === 'salt-road') return 4;
    const n = parseInt(chapterNumber(book.chapter), 10);
    return Math.max(0, Math.min(11, (isNaN(n) ? 1 : n) - 1));
  }
  function tocFor(book) {
    if (book.id === 'salt-road') return SALT_TOC;
    const names = ['An opening', 'The house', 'A visitor', 'The letter', 'Low water', 'The crossing', 'What was kept', 'A door left open', 'The long way round', 'A borrowed direction', 'The harbour', 'Afterwards'];
    return names.map((n, i) => ({ t: `${i + 1} · ${n}`, pg: Math.max(1, Math.round((i * (book.pages || 200)) / 12) + 1) }));
  }
  function tocDisplayLabel(toc, idx) {
    const item = toc[idx];
    if (!item) return '';
    if (/^Prologue/i.test(item.t)) return item.t;
    if (/^\d/.test(item.t)) return `Chapter ${item.t}`;
    if (item.sub) return `Chapter ${toc[4] ? chapterNumber(toc[4].t) : '11'} · ${item.t}`;
    return item.t;
  }
  function buildInitialPage(book) {
    if (book.id === 'salt-road') return SALT_HTML;
    const ch = parseChapter(book.chapter);
    let paras = EXCERPT_TEXT[book.id];
    if (!paras) paras = (book.id.length % 2 === 0) ? EXCERPT_TEXT.genericA : EXCERPT_TEXT.genericB;
    return `<h2><small>${esc(ch.num)}</small>${esc(ch.title)}</h2>` +
      paras.map((p, i) => `<p${i === 0 ? ' class="first"' : ''}>${p}</p>`).join('');
  }

  function replaceMarkColor(html, id, color) {
    try {
      const tmp = document.createElement('div');
      tmp.innerHTML = html;
      tmp.querySelectorAll(`mark[data-hl="${id}"]`).forEach((m) => { m.className = color; });
      return tmp.innerHTML;
    } catch (e) { return html; }
  }
  function removeMarkFromHtml(html, id) {
    try {
      const tmp = document.createElement('div');
      tmp.innerHTML = html;
      tmp.querySelectorAll(`mark[data-hl="${id}"]`).forEach((m) => {
        const parent = m.parentNode;
        while (m.firstChild) parent.insertBefore(m.firstChild, m);
        parent.removeChild(m);
      });
      tmp.querySelectorAll(`.notepin[data-hl="${id}"]`).forEach((p) => p.remove());
      return tmp.innerHTML;
    } catch (e) { return html; }
  }
  function wrapRange(range, color, id) {
    const sc = range.startContainer;
    const ec = range.endContainer;
    const sEl = sc.nodeType === 1 ? sc : sc.parentElement;
    const eEl = ec.nodeType === 1 ? ec : ec.parentElement;
    if (!sEl || !eEl) return null;
    const sp = sEl.closest('p, h2');
    const ep = eEl.closest('p, h2');
    if (!sp || sp !== ep) return null;
    const mark = document.createElement('mark');
    mark.className = color;
    mark.dataset.hl = id;
    try {
      const frag = range.extractContents();
      mark.appendChild(frag);
      range.insertNode(mark);
      return mark;
    } catch (e) { return null; }
  }

  /* ---------------------------------------------------------------- reader setup */
  function openReader(bookId, opts = {}) {
    const book = bookById(bookId);
    if (!book) return;
    const dev = getDevice();
    const doc = getDoc(bookId);
    const p = state.prefs;
    closePalette();
    state.screen = 'reader';
    state.pdf = null;
    state.comic = null;
    state.reader = {
      bookId,
      tab: opts.tab || 'contents',
      sidebar: !!opts.sidebar,
      aaOpen: false,
      assistant: false,
      assistantAct: 'explain',
      activeQuote: null,
      pen: false,
      tone: p.pageTone !== 'auto' ? p.pageTone : (isNight() ? 'night' : 'sepia'),
      typeface: p.typeface,
      size: p.size,
      spacing: p.spacing,
      margin: p.margin,
      layout: p.layout,
      filter: 'all',
      activeHl: null,
      review: null,
      notesPane: dev.ipad && !dev.portrait && !opts.sidebar,
      chapter: { label: book.chapter || 'Chapter 1', page: book.page || 1 },
      tocIdx: initialTocIndex(book),
      pageHtml: doc.pageHtml || buildInitialPage(book),
      noteEditor: null,
    };
    state.focusSearch = false;
    if (dev.portrait) { state.reader.assistant = false; }
    render();
  }

  /* ---------------------------------------------------------------- reader parts */
  function rtopHtml(dev, book, r) {
    return `<div class="rtop">
      ${dev.ipad ? '' : traffic}
      <button class="back" data-action="go-library">${ico('back', 'sm')}Library</button>
      <span class="title">${esc(book.title)}${r ? ` · ${esc(shortChapter(r.chapter.label))}` : ''}</span>
      <div class="tools">
        ${r ? `
        <button class="tool${r.sidebar ? ' on' : ''}" data-action="toggle-sidebar" title="Contents, highlights and notes (⌘T)" aria-label="Contents, highlights and notes">${ico('sidebar')}</button>
        <button class="tool${r.aaOpen ? ' on' : ''}" data-action="toggle-aa" title="Text and page (Aa)" aria-label="Text and page"><span class="aa">Aa</span></button>
        <button class="tool${r.pen ? ' on' : ''}" data-action="reader-pen" title="Highlight or note" aria-label="Highlight or note">${ico('pen')}</button>
        <button class="tool${r.assistant ? ' on' : ''}" data-action="toggle-assistant" title="Assistant" aria-label="Assistant">${ico('assist')}<span class="lbl">Assistant</span></button>
        ${dev.ipad ? `<button class="tool${r.notesPane && !r.assistant ? ' on' : ''}" data-action="toggle-notes-pane" title="Notes" aria-label="Notes">${ico('note')}<span class="lbl">Notes</span></button>` : ''}
        ` : `<button class="tool" data-action="review-close">${ico('x', 'sm')}<span class="lbl">Done</span></button>`}
      </div>
    </div>`;
  }

  function renderToc(book, r) {
    const toc = tocFor(book);
    return `<div class="side-scroll"><div class="toc tnum">
      ${toc.map((item, i) => `<button class="ti${item.sub ? ' sub' : ''}${i === r.tocIdx ? ' on' : ''}" data-action="reader-toc" data-idx="${i}"><span>${esc(item.t)}</span><span class="pg">${item.pg}</span></button>`).join('')}
    </div></div>`;
  }

  function renderHighlightsList(book, r, doc) {
    const all = doc.highlights;
    if (!all.length) {
      return `<div class="side-scroll"><div class="side-empty">No highlights in this book yet. Select a passage on the page and pick a colour.</div></div>`;
    }
    const counts = {};
    COLOR_ORDER.forEach((c) => { counts[c] = all.filter((h) => h.color === c).length; });
    const chip = (id, label) => `<button class="chip${r.filter === id ? ' on' : ''}" data-action="reader-filter" data-color="${id}">${label}</button>`;
    const chips = `<div class="chips" data-system>${chip('all', `All ${all.length}`)}${COLOR_ORDER.filter((c) => counts[c] > 0).map((c) => chip(c, `<i data-system class="dot ${c}"></i>${COLOR_NAMES[c]} ${counts[c]}`)).join('')}</div>`;
    const list = r.filter === 'all' ? all : all.filter((h) => h.color === r.filter);
    let body = '';
    let lastChapter = null;
    for (const h of list) {
      if (h.chapter !== lastChapter) {
        const group = list.filter((x) => x.chapter === h.chapter);
        body += `<div class="hgroup"><span class="cur">${esc(h.chapter)}</span><span>${group.length}</span></div>`;
        lastChapter = h.chapter;
      }
      body += `<button class="hitem${r.activeHl === h.id ? ' on' : ''}" data-action="hl-open" data-hl="${h.id}">
        <i data-system class="dot ${h.color}"></i>
        <div><q>${esc(h.quote)}</q><div class="meta tnum">Page ${h.page} · ${esc(h.date)}</div>${h.note ? `<div class="note">${esc(h.note)}</div>` : ''}</div>
      </button>`;
    }
    if (!list.length) body = `<div class="side-empty">No highlights in this colour yet.</div>`;
    return `${chips}<div class="side-scroll">${body}</div>`;
  }

  function renderNotesList(book, r, doc) {
    const notes = doc.highlights.filter((h) => h.note);
    if (!notes.length) return `<div class="side-scroll"><div class="side-empty">No notes yet. Open a highlight and choose Note to add one.</div></div>`;
    let lastChapter = null;
    let body = '';
    for (const h of notes) {
      if (h.chapter !== lastChapter) {
        const group = notes.filter((x) => x.chapter === h.chapter);
        body += `<div class="hgroup"><span class="cur">${esc(h.chapter)}</span><span>${group.length}</span></div>`;
        lastChapter = h.chapter;
      }
      body += `<button class="hitem" data-action="note-edit" data-hl="${h.id}">
        <i data-system class="dot ${h.color}"></i>
        <div><q>${esc(h.quote)}</q><div class="note" style="border-left-color:var(--p-rule)">${esc(h.note)}</div><div class="meta tnum">Page ${h.page}</div></div>
      </button>`;
    }
    return `<div class="side-scroll">${body}</div>`;
  }

  function renderSideLeft(dev, book, r, doc) {
    const hlCount = doc.highlights.length;
    const noteCount = doc.highlights.filter((h) => h.note).length;
    const tab = (id, label, count) => `<button class="${r.tab === id ? 'on' : ''}" data-action="reader-tab" data-tab="${id}" role="tab" aria-selected="${r.tab === id}">${label}${count ? `<em>${count}</em>` : ''}</button>`;
    const content = r.tab === 'contents' ? renderToc(book, r) : r.tab === 'highlights' ? renderHighlightsList(book, r, doc) : renderNotesList(book, r, doc);
    return `<aside class="side left" aria-label="Contents and annotations">
      <div class="seg" role="tablist">${tab('contents', 'Contents', 0)}${tab('highlights', 'Highlights', hlCount)}${tab('notes', 'Notes', noteCount)}</div>
      ${content}
      <button class="side-foot" data-action="open-review">${ico('cards', 'sm')}Review one at a time<span class="sp">${ico('right', 'sm')}</span></button>
    </aside>`;
  }

  function renderAssistant(dev, book, r) {
    const res = assistantResult(book, r.assistantAct);
    const quote = r.activeQuote || SALT_QUOTES.default;
    const ch = chapterNumber(book.chapter);
    return `<aside class="side right" aria-label="Assistant">
      <div class="panel-h">${ico('assist', 'sm')}Assistant <small>· on this Mac</small><button class="x" data-action="close-assistant" aria-label="Close assistant">${ico('x', 'sm')}</button></div>
      <div class="asst-acts">
        ${ASSIST_ACTS.map(([id, label]) => `<button class="${r.assistantAct === id ? 'on' : ''}" data-action="assistant-act" data-act="${id}">${id === 'recap' ? `Recap ch. ${ch}` : label}</button>`).join('')}
      </div>
      <div class="result">
        <div class="src">${esc(quote)}</div>
        <h5>${esc(res.title)}</h5>
        ${res.paras.map((p) => `<p>${esc(p)}</p>`).join('')}
        <div class="fine">Made with Apple Intelligence on this Mac. Nothing left the device.</div>
        <div class="row2">
          <button class="pbtn" data-action="assistant-save">${ico('note', 'sm')}Save as note</button>
          <button class="pbtn" data-action="assistant-copy">${ico('copy', 'sm')}Copy</button>
        </div>
      </div>
    </aside>`;
  }

  function renderNotesPane(book, doc) {
    const notes = doc.highlights.filter((h) => h.note);
    return `<aside class="notes-pane" aria-label="Notes">
      <div class="npane-h">Notes <small>· ${esc(book.title)}${notes.length ? ` · ${notes.length}` : ''}</small><button class="tb solid" data-action="note-add" title="Add a note" aria-label="Add a note">${ico('plus', 'sm')}</button></div>
      <div class="notes-scroll">
        <button class="ncard drop" data-action="note-add"><div class="dz">Drop a passage here to start a note</div></button>
        ${notes.map((h) => `<button class="ncard" data-action="note-edit" data-hl="${h.id}"><q class="${h.color}">${esc(h.quote)}</q><div class="nt">${esc(h.note)}</div><div class="meta tnum">Page ${h.page}</div></button>`).join('')}
        ${!notes.length ? `<div class="notes-empty">No notes in this book yet. Select a passage on the page, or click above to add one.</div>` : ''}
      </div>
    </aside>`;
  }

  function renderAaPopover() {
    const r = state.reader;
    const marginIdx = ['narrow', 'medium', 'wide'].indexOf(r.margin);
    const tone = (id, bg, fg, label) => `<button class="${r.tone === id ? 'on' : ''}" data-action="reader-tone" data-tone="${id}"><i style="background:${bg};color:${fg}">Aa</i>${label}</button>`;
    return `<div class="pop" role="dialog" aria-label="Text and page">
      <div class="lbl">Page</div>
      <div class="tones">${tone('paper', '#F5EFE3', '#2E2717', 'Paper')}${tone('sepia', '#F0E6D2', '#2E2717', 'Sepia')}${tone('night', '#1B2246', '#E9E4D8', 'Night')}</div>
      <div class="lbl">Typeface</div>
      <div class="seg2"><button class="${r.typeface === 'ny' ? 'on' : ''} ny" data-action="reader-typeface" data-value="ny">New York</button><button class="${r.typeface === 'geo' ? 'on' : ''} geo" data-action="reader-typeface" data-value="geo">Georgia</button></div>
      <div class="lbl">Size <span class="tnum" id="aa-size-label">${r.size} pt</span></div>
      <div class="slider"><span class="a1">A</span><input class="range" type="range" min="16" max="24" step="1" value="${r.size}" data-slider="size" aria-label="Text size"><span class="a2">A</span></div>
      <div class="lbl">Line spacing</div>
      <div class="seg2">${[['compact', 'Compact'], ['comfortable', 'Comfortable'], ['airy', 'Airy']].map(([v, l]) => `<button class="${r.spacing === v ? 'on' : ''}" data-action="reader-spacing" data-value="${v}">${l}</button>`).join('')}</div>
      <div class="lbl">Margins <span id="aa-margin-label">${cap(r.margin)}</span></div>
      <div class="slider"><span class="ends">Narrow</span><input class="range" type="range" min="0" max="2" step="1" value="${Math.max(0, marginIdx)}" data-slider="margin" aria-label="Margins"><span class="ends">Wide</span></div>
      <div class="lbl">Layout</div>
      <div class="seg2"><button class="${r.layout === 'single' ? 'on' : ''}" data-action="reader-layout" data-value="single">Single page</button><button class="${r.layout === 'spread' ? 'on' : ''}" data-action="reader-layout" data-value="spread">Two-page spread</button></div>
      <div class="fine">Changes apply to this book as you make them. Defaults live in Settings › Reading.</div>
    </div>`;
  }

  function renderNoteSheet(book) {
    const r = state.reader;
    const ne = r && r.noteEditor;
    if (!ne) return '';
    const h = ne.hlId ? getDoc(r.bookId).highlights.find((x) => x.id === ne.hlId) : null;
    const showDelete = !!(ne.hlId && h && h.note);
    const page = ne.page || r.chapter.page;
    const sw = COLOR_ORDER.map((c) => `<button class="sw${ne.color === c ? ' on' : ''}" data-action="note-color" data-color="${c}"><i data-system class="dot ${c}"></i>${COLOR_NAMES[c]}</button>`).join('');
    return `<div class="note-scrim" data-action="note-cancel"></div>
      <div class="note-sheet" role="dialog" aria-modal="true" aria-label="Note">
        <h3>Note on page ${page} <small>${esc(shortChapter(ne.chapter || r.chapter.label))}</small></h3>
        <div class="quote ${ne.color}">${esc(ne.quote)}</div>
        <div class="swatches" data-system>${sw}</div>
        <textarea id="note-text" placeholder="Write a note…" aria-label="Note text">${esc(ne.text || '')}</textarea>
        <div class="sheet-btns">
          ${showDelete ? `<button class="pbtn danger" data-action="note-delete">Delete note</button>` : ''}
          <span class="grow"></span>
          <button class="pbtn" data-action="note-cancel">Cancel</button>
          <button class="pbtn pri" id="note-save" data-action="note-save" ${ne.text && ne.text.trim() ? '' : 'disabled'}>Save</button>
        </div>
      </div>`;
  }

  function filteredReviewList(all, filter) {
    if (filter === 'all') return all;
    if (filter === 'notes') return all.filter((h) => h.note);
    return all.filter((h) => h.color === filter);
  }

  function reviewHtml(dev, book, r, doc) {
    const all = doc.highlights;
    const rv = r.review;
    const list = filteredReviewList(all, rv.filter);
    if (rv.idx < 0) rv.idx = 0;
    if (rv.idx > list.length - 1) rv.idx = Math.max(0, list.length - 1);
    const hl = list[rv.idx];
    const counts = { y: 0, s: 0, g: 0, p: 0 };
    all.forEach((h) => { counts[h.color] = (counts[h.color] || 0) + 1; });
    const notesN = all.filter((h) => h.note).length;
    const chip = (id, html) => `<button class="chip${rv.filter === id ? ' on' : ''}" data-action="review-filter" data-filter="${id}">${html}</button>`;
    const chips = chip('all', `All ${all.length}`) +
      COLOR_ORDER.filter((c) => counts[c] > 0).map((c) => chip(c, `<i data-system class="dot ${c}"></i>${COLOR_NAMES[c]}`)).join('') +
      (notesN ? chip('notes', `With notes ${notesN}`) : '');
    const card = hl ? `<div class="rv-card">
        <div class="where tnum"><i data-system class="dot ${hl.color}"></i>${esc(hl.chapter)} · Page ${hl.page} · ${esc(hl.date)}</div>
        <blockquote class="${hl.color}">${esc(hl.quote)}</blockquote>
        ${hl.note ? `<div class="rnote"><small>YOUR NOTE</small>${esc(hl.note)}</div>` : `<div class="no-note">No note on this highlight.</div>`}
        <div class="row2">
          <button class="pbtn" data-action="review-goto">${ico('book', 'sm')}Go to page ${hl.page}</button>
          <button class="pbtn" data-action="review-edit">${ico('note', 'sm')}${hl.note ? 'Edit note' : 'Add note'}</button>
          <button class="pbtn" data-action="review-colour"><i data-system class="dot ${hl.color}" style="width:8px;height:8px"></i>Colour</button>
          <button class="pbtn danger" data-action="review-delete">Delete</button>
        </div>
      </div>` : `<div class="rv-card"><div class="side-empty" style="padding:0">No highlights in this filter.</div></div>`;
    const nav = `<div class="rv-nav tnum">
      <button class="arrow" data-action="review-prev" aria-label="Previous highlight" ${rv.idx <= 0 ? 'disabled' : ''}>${ico('back')}</button>
      <span class="of">${list.length ? `${rv.idx + 1} of ${list.length}` : '0 of 0'}</span>
      <button class="arrow" data-action="review-next" aria-label="Next highlight" ${rv.idx >= list.length - 1 ? 'disabled' : ''}>${ico('right')}</button>
      <span class="dots">${list.map((_, i) => `<i class="${i === rv.idx ? 'on' : i < rv.idx ? 'done' : ''}"></i>`).join('')}</span>
    </div>`;
    return `<div class="rtop">
        ${dev.ipad ? '' : traffic}
        <button class="back" data-action="review-close">${ico('back', 'sm')}Back to reading</button>
        <span class="title">Reviewing ${all.length} highlights · ${esc(book.title)}</span>
        <div class="tools"><button class="tool" data-action="review-close">${ico('check', 'sm')}<span class="lbl">Done</span></button></div>
      </div>
      <div class="review">
        <div class="rv-top"><div class="chips" data-system>${chips}</div></div>
        ${card}
        ${nav}
        ${dev.ipad ? '' : `<div class="keys"><kbd>←</kbd> <kbd>→</kbd> move · <kbd>E</kbd> edit note · <kbd>⏎</kbd> go to page · <kbd>⌫</kbd> delete</div>`}
      </div>`;
  }

  function rfootHtml(book, r) {
    const page = Math.max(1, Math.min(book.pages || 1, r.chapter.page || 1));
    let pct = Math.round((page / (book.pages || 1)) * 100);
    if (book.pct >= 100 && page >= book.pages) pct = 100;
    if (pct < 1) pct = 1;
    let timeText;
    if (!book.pct && page <= 1) timeText = '0% · not started';
    else if (pct >= 100) timeText = '100% · finished';
    else {
      const mins = Math.max(1, Math.round((book.pages - page) * 1.67));
      const h = Math.floor(mins / 60);
      const m = mins % 60;
      const left = h > 0 ? `${h} h ${m} m` : `${m} min`;
      timeText = `${pct}% · about ${left} left`;
    }
    return `<div class="rfoot tnum">
      <span>Page ${page} of ${book.pages}</span>
      <span class="track"><b style="width:${pct}%"></b><i style="left:${pct}%"></i></span>
      <span>${timeText}</span>
    </div>`;
  }

  function renderReader(dev) {
    const r = state.reader;
    const book = bookById(r.bookId);
    const doc = getDoc(r.bookId);
    const cls = `reader tone-${r.tone} serif-${r.typeface} spacing-${r.spacing} pad-${r.margin}`;
    const style = `style="--reader-size:${r.size}px"`;
    if (r.review) {
      return `<div class="${cls}" ${style}>
        ${reviewHtml(dev, book, r, doc)}
        ${r.noteEditor ? renderNoteSheet(book) : ''}
      </div>`;
    }
    const hasLeft = r.sidebar;
    const showAssistant = r.assistant;
    const showNotes = !showAssistant && dev.ipad && r.notesPane;
    const hasRight = showAssistant || showNotes;
    const panelsOpen = hasLeft || hasRight;
    const single = r.layout === 'single' || panelsOpen || dev.portrait;
    const rbodyCls = `rbody${panelsOpen ? ' has-panels' : ''}`;
    const meta = r.chapter;
    return `<div class="${cls}" ${style}>
      ${rtopHtml(dev, book, r)}
      <div class="${rbodyCls}">
        ${dev.portrait && panelsOpen ? `<button class="panel-scrim" data-action="close-panels" aria-label="Close panel"></button>` : ''}
        ${hasLeft ? renderSideLeft(dev, book, r, doc) : ''}
        <div class="page-wrap">
          <div class="page">
            <div class="rhead"><span>${esc(book.title)}</span><span>${esc(meta.label)}</span></div>
            <div class="page-scroll" id="page-scroll">
              <div class="cols${single ? ' one' : ''}" id="reader-cols">${r.pageHtml}</div>
            </div>
            ${rfootHtml(book, r)}
          </div>
        </div>
        ${showAssistant ? renderAssistant(dev, book, r) : ''}
        ${showNotes ? renderNotesPane(book, doc) : ''}
      </div>
      ${r.aaOpen ? renderAaPopover() : ''}
      ${r.noteEditor ? renderNoteSheet(book) : ''}
    </div>`;
  }

  /* ---------------------------------------------------------------- palette */
  function closePalette() {
    $$('.palette').forEach((el) => el.remove());
    activePalette = null;
  }

  function showPalette({ rect, hlId = null, color = null, quote = '', range = null }) {
    closePalette();
    const page = $('.reader .page');
    if (!page) return;
    activePalette = { hlId, color, quote, range };
    const el = document.createElement('div');
    el.className = 'palette';
    el.setAttribute('role', 'toolbar');
    el.setAttribute('aria-label', 'Highlight actions');
    el.innerHTML = COLOR_ORDER.map((c) => `<button class="c${color === c ? ' on' : ''}" data-action="pal-color" data-color="${c}" title="${COLOR_NAMES[c]}" aria-label="${COLOR_NAMES[c]}"><i style="background:${COLOR_DOTS[c]}"></i></button>`).join('') +
      `<span class="div"></span>
      <button class="lbl" data-action="pal-note">${ico('note', 'sm')}Note</button>
      <button class="lbl" data-action="pal-copy">${ico('copy', 'sm')}Copy</button>
      <button class="lbl" data-action="pal-explain">${ico('assist', 'sm')}Explain</button>`;
    page.appendChild(el);
    const pr = page.getBoundingClientRect();
    const k = page.offsetWidth ? pr.width / page.offsetWidth : 1;
    const localX = (rect.left - pr.left) / k + (rect.width / k) / 2;
    const localTop = (rect.top - pr.top) / k;
    const localBottom = localTop + rect.height / k;
    const w = el.getBoundingClientRect().width ? el.getBoundingClientRect().width / k : 380;
    const half = w / 2;
    const left = Math.min(Math.max(half + 8, localX), Math.max(half + 8, page.offsetWidth - half - 8));
    el.style.left = left + 'px';
    if (localTop > 82) {
      el.style.top = (localTop - 10) + 'px';
    } else {
      el.style.top = (localBottom + 12) + 'px';
      el.style.transform = 'translate(-50%, 0)';
    }
  }

  function paletteFromSelection() {
    const r = state.reader;
    if (!r || state.screen !== 'reader' || r.review || r.noteEditor) return;
    const sel = window.getSelection();
    if (!sel || sel.isCollapsed) return;
    const quote = sel.toString().trim();
    if (!quote) return;
    const cols = document.getElementById('reader-cols');
    if (!cols) return;
    const range = sel.getRangeAt(0);
    const common = range.commonAncestorContainer;
    const commonEl = common.nodeType === 1 ? common : common.parentElement;
    if (!commonEl || !cols.contains(commonEl)) return;
    if (commonEl.closest('.notepin')) return;
    const rect = range.getBoundingClientRect();
    if (!rect || !rect.width) return;
    showPalette({ rect, quote, range: range.cloneRange(), color: null });
  }

  function refreshPanels() {
    const r = state.reader;
    if (!r) return;
    const book = bookById(r.bookId);
    const doc = getDoc(r.bookId);
    const dev = getDevice();
    const left = document.querySelector('.rbody .side.left');
    if (left) left.outerHTML = renderSideLeft(dev, book, r, doc);
    const notes = document.querySelector('.notes-pane');
    if (notes) notes.outerHTML = renderNotesPane(book, doc);
    if (r.review) render();
  }

  function applyHighlightColor(pal, color) {
    const r = state.reader;
    if (!r || !pal) return;
    const doc = getDoc(r.bookId);
    const cols = document.getElementById('reader-cols');
    if (pal.hlId) {
      const h = doc.highlights.find((x) => x.id === pal.hlId);
      if (!h) { closePalette(); return; }
      h.color = color;
      if (cols) {
        cols.querySelectorAll(`mark[data-hl="${pal.hlId}"]`).forEach((m) => { m.className = color; });
        doc.pageHtml = cols.innerHTML;
        r.pageHtml = doc.pageHtml;
      } else if (doc.pageHtml) {
        doc.pageHtml = replaceMarkColor(doc.pageHtml, pal.hlId, color);
        r.pageHtml = doc.pageHtml;
      }
      closePalette();
      refreshPanels();
      toast(`${COLOR_NAMES[color]} highlight`);
      return;
    }
    if (pal.range && cols) {
      const id = 'n' + (++hlSeq);
      const mark = wrapRange(pal.range, color, id);
      if (!mark) {
        closePalette();
        toast('Select text inside one paragraph to highlight');
        return;
      }
      doc.highlights.push({ id, color, quote: pal.quote, page: r.chapter.page, chapter: r.chapter.label, date: 'Today', note: null });
      doc.pageHtml = cols.innerHTML;
      r.pageHtml = doc.pageHtml;
      closePalette();
      refreshPanels();
      toast(`Highlighted in ${COLOR_NAMES[color].toLowerCase()}`);
    }
  }

  /* ---------------------------------------------------------------- note editor */
  function removeNoteSheetDom() {
    $$('.note-sheet, .note-scrim').forEach((el) => el.remove());
  }
  function openNoteEditor(data) {
    const r = state.reader;
    if (!r) return;
    r.noteEditor = data;
    closePalette();
    const readerEl = $('.reader');
    if (!readerEl) return;
    $$('.note-sheet, .note-scrim', readerEl).forEach((el) => el.remove());
    const book = bookById(r.bookId);
    readerEl.insertAdjacentHTML('beforeend', renderNoteSheet(book));
    const ta = document.getElementById('note-text');
    if (ta) {
      ta.focus();
      const len = ta.value.length;
      try { ta.setSelectionRange(len, len); } catch (e) { /* noop */ }
    }
  }
  function cancelNoteEditor() {
    const r = state.reader;
    if (!r || !r.noteEditor) return;
    r.noteEditor = null;
    removeNoteSheetDom();
  }
  function saveNoteEditor() {
    const r = state.reader;
    if (!r || !r.noteEditor) return;
    const ne = r.noteEditor;
    const ta = document.getElementById('note-text');
    const text = (ta ? ta.value : (ne.text || '')).trim();
    if (!text) return;
    const doc = getDoc(r.bookId);
    const cols = document.getElementById('reader-cols');
    if (ne.hlId) {
      const h = doc.highlights.find((x) => x.id === ne.hlId);
      if (h) {
        h.note = text;
        if (h.color !== ne.color) {
          h.color = ne.color;
          if (cols) cols.querySelectorAll(`mark[data-hl="${h.id}"]`).forEach((m) => { m.className = ne.color; });
        }
      }
    } else {
      const id = 'n' + (++hlSeq);
      if (ne.range && cols) wrapRange(ne.range, ne.color, id);
      doc.highlights.push({ id, color: ne.color, quote: ne.quote, page: ne.page || r.chapter.page, chapter: ne.chapter || r.chapter.label, date: 'Today', note: text });
      r.activeHl = id;
    }
    if (cols) {
      doc.pageHtml = cols.innerHTML;
      r.pageHtml = doc.pageHtml;
    } else if (ne.hlId) {
      const base = doc.pageHtml || r.pageHtml;
      if (base) {
        doc.pageHtml = replaceMarkColor(base, ne.hlId, ne.color);
        r.pageHtml = doc.pageHtml;
      }
    }
    r.noteEditor = null;
    removeNoteSheetDom();
    toast('Note saved');
    render();
  }
  function deleteNote() {
    const r = state.reader;
    if (!r || !r.noteEditor) return;
    const ne = r.noteEditor;
    if (ne.hlId) {
      const doc = getDoc(r.bookId);
      const h = doc.highlights.find((x) => x.id === ne.hlId);
      if (h) h.note = null;
    }
    r.noteEditor = null;
    removeNoteSheetDom();
    toast('Note deleted');
    render();
  }
  function startNoteAdd() {
    const r = state.reader;
    if (!r) return;
    const doc = getDoc(r.bookId);
    const target = doc.highlights.find((h) => !h.note);
    if (target) {
      openNoteEditor({ hlId: target.id, quote: target.quote, color: target.color, text: '', chapter: target.chapter, page: target.page });
      return;
    }
    if (doc.highlights.length) { toast('Every highlight already has a note'); return; }
    toast('Select a passage in the book, then choose Note');
  }
  function openNoteForHighlight(hlId) {
    const r = state.reader;
    if (!r) return;
    const h = getDoc(r.bookId).highlights.find((x) => x.id === hlId);
    if (!h) return;
    openNoteEditor({ hlId: h.id, quote: h.quote, color: h.color, text: h.note || '', chapter: h.chapter, page: h.page });
  }

  /* ---------------------------------------------------------------- review */
  function openReview() {
    const r = state.reader;
    if (!r) return;
    const doc = getDoc(r.bookId);
    if (!doc.highlights.length) { toast('No highlights yet'); return; }
    r.review = { filter: 'all', idx: 0 };
    r.aaOpen = false;
    r.noteEditor = null;
    closePalette();
    render();
  }
  function reviewCurrent() {
    const r = state.reader;
    if (!r || !r.review) return null;
    const doc = getDoc(r.bookId);
    const list = filteredReviewList(doc.highlights, r.review.filter);
    const hl = list[r.review.idx];
    return { doc, list, hl, rv: r.review };
  }
  function reviewMove(delta) {
    const ctx = reviewCurrent();
    if (!ctx || !ctx.list.length) return;
    const next = Math.max(0, Math.min(ctx.list.length - 1, ctx.rv.idx + delta));
    if (next === ctx.rv.idx) return;
    ctx.rv.idx = next;
    render();
  }
  function reviewGoto() {
    const ctx = reviewCurrent();
    if (!ctx || !ctx.hl) return;
    const r = state.reader;
    const hl = ctx.hl;
    const dev = getDevice();
    r.review = null;
    r.sidebar = true;
    r.tab = 'highlights';
    r.activeHl = hl.id;
    if (dev.portrait) { r.assistant = false; r.notesPane = false; }
    render();
    const mark = document.querySelector(`#reader-cols mark[data-hl="${hl.id}"]`);
    if (mark) {
      try { mark.scrollIntoView({ block: 'center' }); } catch (e) { /* noop */ }
      mark.classList.remove('hl-flash');
      void mark.offsetWidth;
      mark.classList.add('hl-flash');
      setTimeout(() => mark.classList.remove('hl-flash'), 1200);
    } else {
      toast(`Page ${hl.page} · ${shortChapter(hl.chapter)}`);
    }
  }
  function reviewCycleColour() {
    const ctx = reviewCurrent();
    if (!ctx || !ctx.hl) return;
    const hl = ctx.hl;
    const next = COLOR_ORDER[(COLOR_ORDER.indexOf(hl.color) + 1) % COLOR_ORDER.length];
    hl.color = next;
    const doc = ctx.doc;
    const r = state.reader;
    const base = doc.pageHtml || r.pageHtml;
    if (base) { doc.pageHtml = replaceMarkColor(base, hl.id, next); r.pageHtml = doc.pageHtml; }
    render();
    toast(`${COLOR_NAMES[next]} highlight`);
  }
  function reviewDelete() {
    const ctx = reviewCurrent();
    if (!ctx || !ctx.hl) return;
    const r = state.reader;
    const doc = ctx.doc;
    const id = ctx.hl.id;
    doc.highlights = doc.highlights.filter((h) => h.id !== id);
    const cols = document.getElementById('reader-cols');
    if (cols) {
      cols.querySelectorAll(`mark[data-hl="${id}"]`).forEach((m) => {
        const parent = m.parentNode;
        while (m.firstChild) parent.insertBefore(m.firstChild, m);
        parent.removeChild(m);
      });
      cols.querySelectorAll(`.notepin[data-hl="${id}"]`).forEach((p) => p.remove());
      doc.pageHtml = cols.innerHTML;
      r.pageHtml = doc.pageHtml;
    } else {
      const base = doc.pageHtml || r.pageHtml;
      if (base) {
        doc.pageHtml = removeMarkFromHtml(base, id);
        r.pageHtml = doc.pageHtml;
      }
    }
    if (!doc.highlights.length) {
      r.review = null;
    } else {
      const list = filteredReviewList(doc.highlights, r.review.filter);
      r.review.idx = Math.max(0, Math.min(r.review.idx, Math.max(0, list.length - 1)));
    }
    toast('Highlight deleted');
    render();
  }
  function reviewEdit() {
    const ctx = reviewCurrent();
    if (!ctx || !ctx.hl) return;
    openNoteForHighlight(ctx.hl.id);
  }

  /* ---------------------------------------------------------------- PDF */
  function openPdf(bookId) {
    const book = bookById(bookId);
    if (!book) return;
    const dev = getDevice();
    closePalette();
    state.screen = 'pdf';
    state.reader = null;
    state.comic = null;
    state.pdf = {
      bookId,
      page: book.page || 14,
      zoom: 125,
      thumbs: !dev.portrait,
      assistant: false,
      asstAct: 'explain',
      fit: 'Fit width',
      fitMenu: false,
      pen: false,
      selColor: null,
      hasNote: false,
    };
    render();
  }

  function pdfAssistantResult(act) {
    const map = {
      explain: {
        title: 'Explain',
        paras: [
          'The paragraph explains how the monsoon starts in a normal year. The mean onset date for Kerala is 1 June, but individual years can be a week earlier or later.',
          'The table makes the advance visible station by station: onset moves north more slowly than the calendar suggests, and stalls for several days between Goa and Ratnagiri in about one year in three.',
        ],
      },
      summarize: {
        title: 'Summarize page',
        paras: [
          'Onset over Kerala averages 1 June (σ ≈ 7 days). Early onsets follow a warm Arabian Sea in May.',
          'The northward advance is uneven, pausing between Goa and Ratnagiri in roughly one year in three. Withdrawal moves in reverse from early September and has shifted about a week later over the record.',
        ],
      },
      simplify: {
        title: 'In simpler words',
        paras: ['The rains normally reach Kerala around 1 June. They move north, but sometimes pause for days along the Konkan coast. They also take about a week longer to leave than they used to.'],
      },
    };
    return map[act] || map.explain;
  }

  function renderPdfAssistant() {
    const pdf = state.pdf;
    const res = pdfAssistantResult(pdf.asstAct);
    const acts = [['explain', 'Explain selection'], ['summarize', 'Summarize page'], ['simplify', 'Simplify']];
    return `<aside class="side right pdf-assist" aria-label="Assistant">
      <div class="panel-h">${ico('assist', 'sm')}Assistant <small>· on this Mac</small><button class="x" data-action="pdf-close-assistant" aria-label="Close assistant">${ico('x', 'sm')}</button></div>
      <div class="asst-acts" style="grid-template-columns:1fr">
        ${acts.map(([id, label]) => `<button class="${pdf.asstAct === id ? 'on' : ''}" data-action="pdf-assist-act" data-act="${id}">${label}</button>`).join('')}
      </div>
      <div class="result">
        <div class="src">“The northward progress stalls for several days between Goa and Ratnagiri in roughly one year in three…”</div>
        <h5>${esc(res.title)}</h5>
        ${res.paras.map((p) => `<p>${esc(p)}</p>`).join('')}
        <div class="fine">Made with Apple Intelligence on this Mac. Nothing left the device.</div>
        <div class="row2"><button class="pbtn" data-action="pdf-assist-copy">${ico('copy', 'sm')}Copy</button></div>
      </div>
    </aside>`;
  }

  function renderPdf(dev) {
    const pdf = state.pdf;
    const book = bookById(pdf.bookId);
    const thumbs = [12, 13, 14, 15, 16];
    const fitMenuHtml = pdf.fitMenu ? `<div class="menu" style="top:40px; right:0; min-width:170px" role="menu">
      <button class="mi${pdf.fit === 'Fit width' ? ' on' : ''}" role="menuitemradio" aria-checked="${pdf.fit === 'Fit width'}" data-action="pdf-set-fit" data-value="width" data-label="Fit width"><span style="width:16px;display:inline-block">${pdf.fit === 'Fit width' ? '✓' : ''}</span><span>Fit width</span></button>
      <button class="mi${pdf.fit === 'Fit page' ? ' on' : ''}" role="menuitemradio" aria-checked="${pdf.fit === 'Fit page'}" data-action="pdf-set-fit" data-value="page" data-label="Fit page"><span style="width:16px;display:inline-block">${pdf.fit === 'Fit page' ? '✓' : ''}</span><span>Fit page</span></button>
    </div>` : '';
    return `<div class="pdf-reader">
      <div class="rtop">
        ${dev.ipad ? '' : traffic}
        <button class="back" data-action="go-library">${ico('back', 'sm')}Library</button>
        <span class="title">${esc(book.title)}</span>
        <div class="tools">
          <button class="tool${pdf.thumbs ? ' on' : ''}" data-action="pdf-toggle-thumbs" title="Thumbnails" aria-label="Thumbnails">${ico('sidebar')}</button>
          <span class="pgfield tnum"><b>${pdf.page}</b>of ${book.pages}</span>
          <span class="vsep"></span>
          <span class="zoom tnum" role="group" aria-label="Zoom">
            <button data-action="pdf-zoom-out" aria-label="Zoom out" title="Zoom out">−</button><span>${pdf.zoom}%</span><button data-action="pdf-zoom-in" aria-label="Zoom in" title="Zoom in">+</button>
          </span>
          <span class="anchor">
            <button class="tool" data-action="toggle-pdf-fit" aria-haspopup="menu" aria-expanded="${pdf.fitMenu}" title="Fit"><span class="lbl">${pdf.fit}</span>${ico('chev', 'sm')}</button>
            ${fitMenuHtml}
          </span>
          <span class="vsep"></span>
          <button class="tool${pdf.pen ? ' on' : ''}" data-action="pdf-pen" title="Highlight" aria-label="Highlight">${ico('pen')}</button>
          <button class="tool${pdf.assistant ? ' on' : ''}" data-action="pdf-toggle-assistant" title="Assistant" aria-label="Assistant">${ico('assist')}<span class="lbl">Assistant</span></button>
        </div>
      </div>
      <div class="pdfbody${pdf.thumbs ? '' : ' thumbs-off'}">
        ${dev.portrait && pdf.assistant ? `<button class="panel-scrim" data-action="pdf-close-assistant" aria-label="Close assistant"></button>` : ''}
        <aside class="thumbs-col tnum" aria-label="Pages">
          ${thumbs.map((n) => `<button class="tp${pdf.page === n ? ' on' : ''}" data-action="pdf-page" data-page="${n}" aria-label="Page ${n}" ${pdf.page === n ? 'aria-current="true"' : ''}><i>${'<b></b>'.repeat(n === pdf.page ? 9 : 12)}</i>${n}</button>`).join('')}
        </aside>
        <div class="pdfwrap">
          <div class="pdfpage" style="zoom:${pdf.zoom / 100}">
            <div class="rh"><span>Kulkarni &amp; Iyer</span><span>Chapter 3 · Onset and withdrawal</span></div>
            <h3>3.2 Onset of the south-west monsoon</h3>
            <p>The date of onset over Kerala is the conventional marker for the arrival of the south-west monsoon over the subcontinent. <span class="hl">Across the 120-year record the mean onset date is 1 June, with a standard deviation of a little over seven days.</span><span class="margin-note" style="top:58px">1</span> Early onsets cluster in years with a warm Arabian Sea in May; late onsets are more varied in their causes.</p>
            <p>Along the Ghats the advance is not uniform. <span class="sel2">The northward progress stalls for several days between Goa and Ratnagiri in roughly one year in three,</span> a pattern that the station records below make visible.${pdf.hasNote ? '<span class="margin-note" style="top:50px">2</span>' : ''}</p>
            <table class="tnum"><tr><th>Station</th><th>Mean onset</th><th>Earliest</th><th>Latest</th></tr>
              <tr><td>Thiruvananthapuram</td><td>1 Jun</td><td>11 May</td><td>18 Jun</td></tr><tr><td>Mangaluru</td><td>4 Jun</td><td>15 May</td><td>21 Jun</td></tr>
              <tr><td>Panaji</td><td>7 Jun</td><td>19 May</td><td>25 Jun</td></tr><tr><td>Ratnagiri</td><td>9 Jun</td><td>22 May</td><td>28 Jun</td></tr><tr><td>Mumbai</td><td>11 Jun</td><td>24 May</td><td>2 Jul</td></tr></table>
            <div class="cap">Table 3.2. Onset dates by station, 1901–2020.</div>
            <p>Withdrawal follows the reverse path, beginning in the north-west in early September. Its timing has shifted later by about a week over the record, which lengthens the season at the southern stations.</p>
            <div class="selbar" data-pdf-selbar role="toolbar" aria-label="Selection actions">
              ${COLOR_ORDER.map((c) => `<button class="c${pdf.selColor === c ? ' on' : ''}" data-action="pdf-sel-color" data-color="${c}" title="${COLOR_NAMES[c]}" aria-label="${COLOR_NAMES[c]}"><i style="background:${COLOR_DOTS[c]}"></i></button>`).join('')}
              <span class="div"></span>
              <button class="l" data-action="pdf-sel-note">${ico('note', 'sm')}Note</button>
              <button class="l" data-action="pdf-sel-copy">${ico('copy', 'sm')}Copy</button>
              <button class="l" data-action="pdf-sel-explain">${ico('assist', 'sm')}Explain</button>
            </div>
          </div>
        </div>
        ${pdf.assistant ? renderPdfAssistant() : ''}
      </div>
    </div>`;
  }

  function positionPdfSelbar() {
    const page = $('.pdfpage');
    const bar = $('[data-pdf-selbar]');
    const sel = $('.pdfpage .sel2');
    if (!page || !bar || !sel) return;
    const pr = page.getBoundingClientRect();
    if (!pr.width) return;
    const k = pr.width / 760;
    const sr = sel.getBoundingClientRect();
    const left = (sr.left - pr.left) / k;
    const top = (sr.top - pr.top) / k;
    const barW = (bar.getBoundingClientRect().width || 360) / k;
    const x = Math.min(Math.max(left + 24, 24), Math.max(24, 760 - barW - 24));
    bar.style.left = x + 'px';
    bar.style.top = Math.max(20, top - 48) + 'px';
  }

  /* ---------------------------------------------------------------- comic art + reader */
  const BIRD = (x, y, s, c) => `<path transform="translate(${x} ${y}) scale(${s})" d="M-40 0 Q-20 -18 0 -4 Q20 -18 40 0 Q20 -6 6 2 L0 12 L-6 2 Q-20 -6 -40 0Z" fill="${c}"/>`;
  const BAL = (x, y, w, h, txt, tx, ty) => `<g><rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${h / 2}" fill="#F7F1E1" stroke="#141414" stroke-width="2.5"/><path d="M${tx} ${y + h - 2} l${ty} 22 l12 -24" fill="#F7F1E1" stroke="#141414" stroke-width="2.5" stroke-linejoin="round"/><rect x="${tx - 3}" y="${y + h - 6}" width="22" height="6" fill="#F7F1E1"/><text x="${x + w / 2}" y="${y + h / 2 + 6}" text-anchor="middle" font-family="SF Pro, system-ui" font-weight="700" font-size="17" fill="#141414">${txt}</text></g>`;
  const CAP = (x, y, w, txt) => `<g><rect x="${x}" y="${y}" width="${w}" height="34" fill="#F3C969" stroke="#141414" stroke-width="2.5"/><text x="${x + 12}" y="${y + 22}" font-family="SF Pro, system-ui" font-weight="700" font-size="14" letter-spacing=".6" fill="#141414">${txt}</text></g>`;
  const WINDOWS = (x, y, cols, rows, lit) => { let o = ''; for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) o += `<rect x="${x + i * 22}" y="${y + j * 26}" width="12" height="15" fill="${(i * 3 + j * 5) % 7 < lit ? '#F3C969' : '#2A356B'}"/>`; return o; };
  const PANEL = (x, y, w, h, inner, id) => `<clipPath id="${id}"><rect x="${x}" y="${y}" width="${w}" height="${h}"/></clipPath><g clip-path="url(#${id})">${inner}</g><rect x="${x}" y="${y}" width="${w}" height="${h}" fill="none" stroke="#141414" stroke-width="4"/>`;
  function comicL() {
    return `<svg viewBox="0 0 600 900" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Comic page 12"><rect width="600" height="900" fill="#F7F1E1"/>
    ${PANEL(24, 24, 552, 300, `<rect x="24" y="24" width="552" height="300" fill="#E8A15A"/><circle cx="420" cy="250" r="90" fill="#F3C969"/>
      <path d="M24 324 V230 h70 v-30 h50 v50 h40 v-80 h60 v60 h50 v-40 h80 v70 h40 v-50 h70 v40 h92 v94Z" fill="#1E2A5A"/>${WINDOWS(220, 200, 2, 3, 3)}${WINDOWS(380, 230, 2, 2, 2)}
      ${CAP(24, 24, 360, 'EVERY EVENING THE BIRDS CAME BACK.')}`, 'c1')}
    ${PANEL(24, 340, 268, 290, `<rect x="24" y="340" width="268" height="290" fill="#1E2A5A"/><path d="M24 470 Q160 440 292 480" stroke="#141414" stroke-width="3" fill="none"/>${BIRD(150, 452, 1.1, '#0F1430')}<circle cx="246" cy="390" r="18" fill="#F7F1E1"/>`, 'c2')}
    ${PANEL(308, 340, 268, 290, `<rect x="308" y="340" width="268" height="290" fill="#2F6B6B"/><rect x="350" y="400" width="140" height="190" fill="#F3C969"/><rect x="350" y="400" width="140" height="190" fill="none" stroke="#141414" stroke-width="6"/><path d="M420 400v190M350 495h140" stroke="#141414" stroke-width="5"/>
      <circle cx="452" cy="470" r="20" fill="#141414"/><rect x="430" y="490" width="44" height="100" rx="10" fill="#141414"/>${BAL(318, 352, 236, 40, 'There! Did you hear it?', 430, -8)}`, 'c3')}
    ${PANEL(24, 646, 552, 230, `<rect x="24" y="646" width="552" height="230" fill="#0F1430"/>${[[80, 690], [150, 740], [260, 700], [330, 770], [470, 690], [520, 760], [400, 720], [200, 820], [540, 840]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="2.5" fill="#F7F1E1"/>`).join('')}${BIRD(300, 770, 3, '#E8A15A')}`, 'c4')}
    <text x="300" y="895" text-anchor="middle" font-family="SF Pro, system-ui" font-size="11" fill="#141414">12</text></svg>`;
  }
  function comicR() {
    return `<svg viewBox="0 0 600 900" xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Comic page 13"><rect width="600" height="900" fill="#F7F1E1"/>
    ${PANEL(24, 24, 340, 330, `<rect x="24" y="24" width="340" height="330" fill="#1E2A5A"/><path d="M24 300 L364 260 V354 H24Z" fill="#0F1430"/>
      <circle cx="120" cy="214" r="22" fill="#141414"/><rect x="96" y="236" width="48" height="70" rx="12" fill="#141414"/><circle cx="210" cy="206" r="18" fill="#141414"/><rect x="190" y="224" width="40" height="66" rx="10" fill="#141414"/>
      ${BAL(40, 44, 306, 44, "It's a nightjar. It only sings", 130, 4)}${BAL(70, 98, 250, 40, "when it's properly dark.", 200, 4)}`, 'd1')}
    ${PANEL(380, 24, 196, 330, `<rect x="380" y="24" width="196" height="330" fill="#E8A15A"/><circle cx="478" cy="190" r="70" fill="#5A3A1E"/><circle cx="478" cy="190" r="34" fill="#F3C969"/><circle cx="478" cy="190" r="14" fill="#141414"/><circle cx="486" cy="182" r="5" fill="#F7F1E1"/>`, 'd2')}
    ${PANEL(24, 370, 552, 220, `<rect x="24" y="370" width="552" height="220" fill="#2A356B"/><rect x="24" y="500" width="552" height="90" fill="#141936"/>${WINDOWS(40, 420, 24, 6, 2)}`, 'd3')}
    ${PANEL(24, 606, 552, 270, `<rect x="24" y="606" width="552" height="270" fill="#1E2A5A"/><circle cx="430" cy="720" r="80" fill="#F7F1E1"/>${BIRD(410, 720, 1.4, '#141414')}<path d="M24 840 h552" stroke="#0F1430" stroke-width="70"/>${CAP(40, 820, 420, 'NOBODY ELSE ON THE STREET LOOKED UP.')}`, 'd4')}
    <text x="300" y="895" text-anchor="middle" font-family="SF Pro, system-ui" font-size="11" fill="#141414">13</text></svg>`;
  }

  function openComic(bookId) {
    const book = bookById(bookId);
    if (!book) return;
    closePalette();
    state.screen = 'comic';
    state.reader = null;
    state.pdf = null;
    state.comic = {
      bookId,
      spread: book.id === 'nightjar' ? 6 : 2,
      mode: state.prefs.comicPages,
      dir: state.prefs.comicDir,
      cover: 'own',
      menu: null,
      fit: 'height',
    };
    render();
  }

  function comicPagePair(book, comic) {
    const total = book.pages || 32;
    let pA = comic.spread * 2;
    if (pA < 1) pA = 1;
    let pB = Math.min(total, pA + 1);
    return { pA, pB, total };
  }
  function comicLabel(comic) {
    if (comic.mode === 'single') return 'Single page';
    return `Spread · ${comic.dir === 'ltr' ? 'Left to right' : 'Right to left'}`;
  }

  function renderComic(dev) {
    const comic = state.comic;
    const book = bookById(comic.bookId);
    const { pA, pB, total } = comicPagePair(book, comic);
    const pages = comic.dir === 'rtl' ? [comicR(), comicL()] : [comicL(), comicR()];
    const svgs = comic.mode === 'single' ? pages[0] : pages.join('');
    const thumbCount = Math.max(10, Math.min(18, Math.ceil(total / 2)));
    const thumbs = Array.from({ length: thumbCount }, (_, i) => {
      const on = i === comic.spread || (comic.mode === 'spread' && i === comic.spread + 1);
      return `<button class="th${on ? ' on' : ''}" data-action="comic-thumb" data-i="${i}" aria-label="Page spread ${i + 1}"></button>`;
    }).join('');
    const pct = Math.round((pB / total) * 100);
    const mins = Math.max(1, Math.round((total - pB) * 0.47));
    const count = comic.mode === 'single' ? `Page ${pA} of ${total}` : `Pages ${pA}–${pB} of ${total}`;
    const totalSpreads = Math.max(1, thumbCount);
    const pop = comic.menu === 'pages' ? `<div class="cpop" role="dialog" aria-label="Page options">
        <div class="lbl">Pages</div>
        <div class="seg2">
          <button class="${comic.mode === 'single' ? 'on' : ''}" data-action="comic-set" data-key="mode" data-value="single">Single</button>
          <button class="${comic.mode === 'spread' ? 'on' : ''}" data-action="comic-set" data-key="mode" data-value="spread">Two-page spread</button>
        </div>
        <div class="lbl">Reading direction</div>
        <div class="seg2">
          <button class="${comic.dir === 'ltr' ? 'on' : ''}" data-action="comic-set" data-key="dir" data-value="ltr">Left to right</button>
          <button class="${comic.dir === 'rtl' ? 'on' : ''}" data-action="comic-set" data-key="dir" data-value="rtl">Right to left</button>
        </div>
        <div class="lbl">Cover</div>
        <div class="seg2">
          <button class="${comic.cover === 'own' ? 'on' : ''}" data-action="comic-set" data-key="cover" data-value="own">Cover on its own</button>
          <button class="${comic.cover === 'pair' ? 'on' : ''}" data-action="comic-set" data-key="cover" data-value="pair">Pair from page 1</button>
        </div>
        <div class="fine">Saved for this comic. Manga and right-to-left books remember their direction.</div>
      </div>` : '';
    const fitMenu = comic.menu === 'fit' ? `<div class="menu cfit" role="menu">
        <button class="mi${comic.fit === 'height' ? ' on' : ''}" role="menuitemradio" aria-checked="${comic.fit === 'height'}" data-action="comic-set" data-key="fit" data-value="height"><span style="width:16px;display:inline-block">${comic.fit === 'height' ? '✓' : ''}</span><span>Fit height</span></button>
        <button class="mi${comic.fit === 'width' ? ' on' : ''}" role="menuitemradio" aria-checked="${comic.fit === 'width'}" data-action="comic-set" data-key="fit" data-value="width"><span style="width:16px;display:inline-block">${comic.fit === 'width' ? '✓' : ''}</span><span>Fit width</span></button>
      </div>` : '';
    return `<div class="comic-reader">
      <div class="rtop">
        ${dev.ipad ? '' : traffic}
        <button class="back" data-action="go-library">${ico('back', 'sm')}Library</button>
        <span class="title">${esc(book.title)}${book.id === 'nightjar' ? ' · Issue 01' : ' · Issue 01'}</span>
        <div class="tools">
          <button class="tool" data-action="comic-menu" data-menu="pages" title="Pages" aria-label="Pages">${ico('grid')}</button>
          <button class="tool${comic.menu === 'pages' ? ' on' : ''}" data-action="comic-menu" data-menu="pages" aria-haspopup="dialog" aria-expanded="${comic.menu === 'pages'}"><span class="lbl2">${comicLabel(comic)}</span>${ico('chev', 'sm')}</button>
          <span class="vsep"></span>
          <button class="tool${comic.menu === 'fit' ? ' on' : ''}" data-action="comic-menu" data-menu="fit" aria-haspopup="menu" aria-expanded="${comic.menu === 'fit'}"><span class="lbl2">${comic.fit === 'height' ? 'Fit height' : 'Fit width'}</span>${ico('chev', 'sm')}</button>
        </div>
      </div>
      <div class="comic-stage">
        <div class="spread${comic.mode === 'single' ? ' single' : ''}${comic.fit === 'width' ? ' fit-width' : ''}">${svgs}</div>
        <div class="strip tnum">
          <span>${count}</span>
          <div class="thumbs">${thumbs}</div>
          <span>${pct}% · about ${mins} min left</span>
        </div>
      </div>
      ${pop}
      ${fitMenu}
    </div>`;
  }

  /* ---------------------------------------------------------------- render root */
  function afterRender(dev) {
    if (state.focusSearch) {
      const inp = document.getElementById('search-input');
      if (inp) {
        inp.focus();
        const len = inp.value.length;
        try { inp.setSelectionRange(len, len); } catch (e) { /* noop */ }
      }
      state.focusSearch = false;
    }
    if (state.ui.newCollection) {
      const inp = document.getElementById('newcol-input');
      if (inp) inp.focus();
    }
    if (state.screen === 'reader' && state.reader && !state.reader.review) {
      const ps = document.getElementById('page-scroll');
      if (ps) ps.addEventListener('scroll', closePalette, { passive: true });
    }
    if (state.screen === 'pdf') {
      requestAnimationFrame(positionPdfSelbar);
      setTimeout(positionPdfSelbar, 30);
      if (document.fonts && document.fonts.ready) document.fonts.ready.then(() => { if (state.screen === 'pdf') positionPdfSelbar(); }).catch(() => {});
    }
  }

  function updateDock(dev) {
    const dock = $('#dock');
    if (!dock) return;
    dock.hidden = dev.embed || dev.native;
    const mode = dev.type;
    $$('#dock [data-preview]').forEach((b) => b.classList.toggle('on', b.dataset.preview === mode));
    const activeTheme = isNight() ? 'night' : 'day';
    $$('#dock [data-theme]').forEach((b) => b.classList.toggle('on', b.dataset.theme === activeTheme));
  }

  function render() {
    const dev = getDevice();
    const night = isNight();
    applyStage(dev);
    const app = $('#app');
    if (!app) return;
    let html = '';
    if (state.screen === 'library') html = renderLibrary(dev);
    else if (state.screen === 'reader') html = renderReader(dev);
    else if (state.screen === 'pdf') html = renderPdf(dev);
    else if (state.screen === 'comic') html = renderComic(dev);
    app.className = `app-root ${night ? 'night' : 'day'}${dev.ipad ? ' is-ipad' : ''}${dev.portrait ? ' is-portrait' : ''}`;
    app.innerHTML = html + chromeFor(dev, night);
    afterRender(dev);
    updateDock(dev);
  }

  function goLibrary() {
    closePalette();
    state.screen = 'library';
    state.reader = null;
    state.pdf = null;
    state.comic = null;
    state.ui.settingsOpen = false;
    state.ui.newCollection = false;
    state.ui.touchIdOpen = false;
    state.railOpen = false;
    render();
  }

  /* ---------------------------------------------------------------- search partial update */
  function updateSearchUI() {
    const body = document.getElementById('lib-body');
    if (body) body.innerHTML = renderLibraryBody();
    const crumb = document.getElementById('crumb-main');
    if (crumb) crumb.innerHTML = crumbContent();
    const searchEl = $('.search');
    if (searchEl) {
      const input = searchEl.querySelector('input');
      if (input && input.value !== state.search) input.value = state.search;
      const clear = searchEl.querySelector('.clear');
      if (clear) clear.hidden = !state.search;
    }
  }

  /* ---------------------------------------------------------------- actions */
  function closeAddSortMenus() {
    let changed = false;
    if (state.ui.addMenu) { state.ui.addMenu = false; $$('.menu.add-menu').forEach((el) => el.remove()); changed = true; }
    if (state.ui.sortMenu) { state.ui.sortMenu = false; $$('.menu.sort-menu').forEach((el) => el.remove()); changed = true; }
    return changed;
  }

  function closeAaPartial() {
    const r = state.reader;
    if (!r || !r.aaOpen) return;
    r.aaOpen = false;
    $$('.pop').forEach((el) => el.remove());
    const btn = $('.rtop [data-action="toggle-aa"]');
    if (btn) btn.classList.remove('on');
  }

  function openAaPartial() {
    const r = state.reader;
    if (!r || r.aaOpen) return;
    r.aaOpen = true;
    const readerEl = $('.reader');
    if (!readerEl) return;
    $$('.pop', readerEl).forEach((el) => el.remove());
    readerEl.insertAdjacentHTML('beforeend', renderAaPopover());
    const btn = $('.rtop [data-action="toggle-aa"]');
    if (btn) btn.classList.add('on');
  }

  function copyText(text, okMsg) {
    let done = false;
    const finish = () => { if (!done) { done = true; toast(okMsg); } };
    const legacyCopy = () => {
      try {
        const ta = document.createElement('textarea');
        ta.value = text;
        ta.style.position = 'fixed';
        ta.style.opacity = '0';
        document.body.appendChild(ta);
        ta.select();
        const ok = document.execCommand('copy');
        ta.remove();
        if (ok) finish();
      } catch (e) { finish(); }
    };
    try {
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(finish).catch(legacyCopy);
        return;
      }
    } catch (e) { /* fall through */ }
    legacyCopy();
  }

  function setView(view) {
    state.view = view;
    state.search = '';
    state.railOpen = false;
    state.ui.addMenu = false;
    state.ui.sortMenu = false;
    state.ui.importOpen = false;
    render();
  }

  function handleAction(action, el, event) {
    const dev = getDevice();
    if (!action.startsWith('pal-')) closePalette();

    /* close any unrelated transient menus before acting */
    if (state.screen === 'library') {
      if (state.ui.addMenu || state.ui.sortMenu) {
        const keep = action === 'toggle-add' || action === 'toggle-sort' || action === 'set-sort' || action === 'open-import';
        if (!keep) closeAddSortMenus();
      }
      if (state.ui.importOpen && action !== 'close-import' && action !== 'open-import') {
        state.ui.importOpen = false;
        $$('.imp').forEach((x) => x.remove());
      }
    }
    if (state.screen === 'pdf' && state.pdf && state.pdf.fitMenu && action !== 'toggle-pdf-fit' && action !== 'pdf-set-fit') {
      state.pdf.fitMenu = false;
      $$('.pdf-reader .rtop .menu').forEach((x) => x.remove());
    }
    if (state.screen === 'comic' && state.comic && state.comic.menu && action !== 'comic-menu' && action !== 'comic-set') {
      state.comic.menu = null;
      $$('.cpop, .cfit').forEach((x) => x.remove());
      $$('.comic-reader .rtop .tool.on').forEach((x) => x.classList.remove('on'));
    }

    switch (action) {
      /* ---- library */
      case 'set-view': setView(el.dataset.view); return;
      case 'toggle-rail': state.railOpen = !state.railOpen; render(); return;
      case 'close-rail': state.railOpen = false; render(); return;
      case 'toggle-sort': {
        const open = state.ui.sortMenu;
        closeAddSortMenus();
        state.ui.sortMenu = !open;
        render();
        return;
      }
      case 'toggle-add': {
        const open = state.ui.addMenu;
        closeAddSortMenus();
        state.ui.addMenu = !open;
        render();
        return;
      }
      case 'set-sort': state.sort = el.dataset.sort; state.ui.sortMenu = false; render(); return;
      case 'open-import': state.ui.addMenu = false; state.ui.sortMenu = false; state.ui.importOpen = true; render(); return;
      case 'close-import': state.ui.importOpen = false; render(); return;
      case 'clear-search': state.search = ''; updateSearchUI(); if (state.ui.settingsOpen || state.ui.newCollection || state.ui.touchIdOpen) return; const si = document.getElementById('search-input'); if (si) { si.focus(); try { si.setSelectionRange(0, 0); } catch (e) { /* noop */ } } return;
      case 'search-private': state.view = 'private'; state.search = ''; state.ui.touchIdOpen = true; render(); return;
      case 'open-book': {
        const id = el.dataset.id;
        const b = bookById(id);
        if (!b) return;
        if (b.private && !state.privateUnlocked) { state.view = 'private'; state.ui.touchIdOpen = true; render(); return; }
        if (el.dataset.sidebar === 'contents') { openReader(id, { sidebar: true, tab: 'contents' }); return; }
        if (b.format === 'PDF') { openPdf(id); return; }
        if (b.format === 'CBZ') { openComic(id); return; }
        openReader(id);
        return;
      }
      case 'open-settings': state.ui.settingsOpen = true; state.ui.addMenu = false; state.ui.sortMenu = false; state.ui.importOpen = false; render(); return;
      case 'close-settings': state.ui.settingsOpen = false; render(); return;
      case 'open-newcol': state.ui.newCollection = true; state.ui.addMenu = false; state.ui.sortMenu = false; render(); return;
      case 'close-newcol': state.ui.newCollection = false; render(); return;
      case 'create-collection': {
        const inp = document.getElementById('newcol-input');
        const name = inp ? inp.value.trim() : '';
        if (!name) { toast('Give the collection a name'); if (inp) inp.focus(); return; }
        const id = 'col-' + (++colSeq);
        const privIdx = state.collections.findIndex((c) => c.private);
        const item = { id, name };
        if (privIdx >= 0) state.collections.splice(privIdx, 0, item);
        else state.collections.push(item);
        state.ui.newCollection = false;
        state.view = id;
        state.search = '';
        render();
        toast('Collection created');
        return;
      }
      case 'show-touchid': state.ui.touchIdOpen = true; render(); return;
      case 'close-touchid': state.ui.touchIdOpen = false; render(); return;
      case 'unlock-private':
        state.privateUnlocked = true;
        state.ui.touchIdOpen = false;
        state.view = 'private';
        state.search = '';
        render();
        toast('Private books unlocked');
        return;
      case 'lock-private':
        state.privateUnlocked = false;
        state.ui.touchIdOpen = false;
        render();
        toast('Private books locked');
        return;
      case 'set-pref': {
        const key = el.dataset.key;
        let val = el.dataset.value;
        if (key === 'comicDir') {
          state.prefs.comicDir = val;
        } else if (key === 'comicPages') {
          state.prefs.comicPages = val;
        } else if (key === 'size') {
          state.prefs.size = Number(val);
        } else {
          state.prefs[key] = val;
        }
        if (state.comic) {
          if (key === 'comicDir') state.comic.dir = val;
          if (key === 'comicPages') state.comic.mode = val;
        }
        render();
        return;
      }

      /* ---- reader */
      case 'go-library': goLibrary(); return;
      case 'toggle-sidebar': {
        const r = state.reader;
        if (!r) return;
        r.sidebar = !r.sidebar;
        if (r.sidebar) {
          if (dev.portrait) r.assistant = false;
          if (dev.ipad) r.notesPane = false;
        }
        render();
        return;
      }
      case 'toggle-aa': {
        const r = state.reader;
        if (!r) return;
        if (r.aaOpen) closeAaPartial();
        else openAaPartial();
        return;
      }
      case 'reader-tone': if (!state.reader) return; state.reader.tone = el.dataset.tone; render(); return;
      case 'reader-typeface': if (!state.reader) return; state.reader.typeface = el.dataset.value; render(); return;
      case 'reader-spacing': if (!state.reader) return; state.reader.spacing = el.dataset.value; render(); return;
      case 'reader-layout': if (!state.reader) return; state.reader.layout = el.dataset.value; render(); return;
      case 'reader-pen': {
        const r = state.reader;
        if (!r) return;
        r.pen = !r.pen;
        const b = document.querySelector('.rtop [data-action="reader-pen"]');
        if (b) b.classList.toggle('on', r.pen);
        toast(r.pen ? 'Select text, then pick a colour to highlight' : 'Highlighting off');
        return;
      }
      case 'reader-tab': {
        const r = state.reader;
        if (!r) return;
        r.tab = el.dataset.tab;
        render();
        return;
      }
      case 'reader-filter': {
        const r = state.reader;
        if (!r) return;
        r.filter = el.dataset.color;
        render();
        return;
      }
      case 'reader-toc': {
        const r = state.reader;
        if (!r) return;
        const book = bookById(r.bookId);
        const toc = tocFor(book);
        const idx = Number(el.dataset.idx);
        const item = toc[idx];
        if (!item) return;
        r.tocIdx = idx;
        r.chapter = { label: tocDisplayLabel(toc, idx), page: item.pg };
        render();
        return;
      }
      case 'hl-open': {
        const r = state.reader;
        if (!r) return;
        const id = el.dataset.hl;
        r.activeHl = id;
        $$('.hitem').forEach((x) => x.classList.toggle('on', x.dataset.hl === id));
        const mark = document.querySelector(`#reader-cols mark[data-hl="${id}"]`);
        if (mark) {
          try { mark.scrollIntoView({ block: 'center' }); } catch (e) { /* noop */ }
          mark.classList.remove('hl-flash');
          void mark.offsetWidth;
          mark.classList.add('hl-flash');
          setTimeout(() => mark.classList.remove('hl-flash'), 1200);
        } else {
          const h = getDoc(r.bookId).highlights.find((x) => x.id === id);
          if (h) toast(`Page ${h.page} · ${shortChapter(h.chapter)}`);
        }
        return;
      }
      case 'open-review': openReview(); return;
      case 'close-assistant': if (!state.reader) return; state.reader.assistant = false; render(); return;
      case 'toggle-assistant': {
        const r = state.reader;
        if (!r) return;
        r.assistant = !r.assistant;
        if (r.assistant && dev.portrait) { r.sidebar = false; r.notesPane = false; }
        render();
        return;
      }
      case 'toggle-notes-pane': {
        const r = state.reader;
        if (!r || !dev.ipad) return;
        const visible = r.notesPane && !r.assistant;
        if (visible) {
          r.notesPane = false;
        } else {
          r.notesPane = true;
          r.assistant = false;
          r.sidebar = false;
        }
        render();
        return;
      }
      case 'close-panels': {
        if (state.screen === 'reader' && state.reader) {
          state.reader.sidebar = false;
          state.reader.assistant = false;
          state.reader.notesPane = false;
          render();
        } else if (state.screen === 'pdf' && state.pdf) {
          state.pdf.assistant = false;
          render();
        }
        return;
      }
      case 'assistant-act': if (!state.reader) return; state.reader.assistantAct = el.dataset.act; render(); return;
      case 'assistant-copy': {
        const r = state.reader;
        if (!r) return;
        const book = bookById(r.bookId);
        const res = assistantResult(book, r.assistantAct);
        copyText(`${res.title}\n${res.paras.join('\n')}`, 'Copied');
        return;
      }
      case 'assistant-save': {
        const r = state.reader;
        if (!r) return;
        const book = bookById(r.bookId);
        const doc = getDoc(r.bookId);
        const res = assistantResult(book, r.assistantAct);
        const target = doc.highlights.find((h) => h.id === 'h1') || doc.highlights[0];
        if (!target) { toast('Highlight a passage first, then save a note.'); return; }
        openNoteEditor({ hlId: target.id, quote: target.quote, color: target.color, text: `${res.title}: ${res.paras.join(' ')}`, chapter: target.chapter, page: target.page });
        return;
      }

      /* ---- notes */
      case 'note-pin': openNoteForHighlight(el.dataset.hl); return;
      case 'note-edit': openNoteForHighlight(el.dataset.hl); return;
      case 'note-add': startNoteAdd(); return;
      case 'note-color': {
        const r = state.reader;
        if (!r || !r.noteEditor) return;
        const c = el.dataset.color;
        r.noteEditor.color = c;
        $$('.note-sheet .sw').forEach((b) => b.classList.toggle('on', b.dataset.color === c));
        const q = $('.note-sheet .quote');
        if (q) q.className = 'quote ' + c;
        return;
      }
      case 'note-cancel': cancelNoteEditor(); return;
      case 'note-save': saveNoteEditor(); return;
      case 'note-delete': deleteNote(); return;

      /* ---- palette */
      case 'pal-color': {
        if (!activePalette) return;
        const pal = activePalette;
        applyHighlightColor(pal, el.dataset.color);
        return;
      }
      case 'pal-copy': {
        if (!activePalette) return;
        const quote = activePalette.quote;
        closePalette();
        copyText(quote, 'Copied quote');
        return;
      }
      case 'pal-note': {
        if (!activePalette) return;
        const pal = activePalette;
        const r = state.reader;
        if (!r) return;
        if (pal.hlId) {
          openNoteForHighlight(pal.hlId);
        } else {
          openNoteEditor({ hlId: null, quote: pal.quote, color: pal.color || 'y', text: '', chapter: r.chapter.label, page: r.chapter.page, range: pal.range ? pal.range.cloneRange() : null });
        }
        return;
      }
      case 'pal-explain': {
        if (!activePalette) return;
        const pal = activePalette;
        const r = state.reader;
        if (!r) return;
        r.assistant = true;
        r.assistantAct = 'explain';
        r.activeQuote = pal.quote;
        if (dev.portrait) { r.sidebar = false; r.notesPane = false; }
        closePalette();
        render();
        return;
      }

      /* ---- review */
      case 'review-close': if (!state.reader) return; state.reader.review = null; render(); return;
      case 'review-filter': if (!state.reader || !state.reader.review) return; state.reader.review.filter = el.dataset.filter; state.reader.review.idx = 0; render(); return;
      case 'review-prev': reviewMove(-1); return;
      case 'review-next': reviewMove(1); return;
      case 'review-goto': reviewGoto(); return;
      case 'review-edit': reviewEdit(); return;
      case 'review-colour': reviewCycleColour(); return;
      case 'review-delete': reviewDelete(); return;

      /* ---- PDF */
      case 'pdf-toggle-thumbs': {
        const pdf = state.pdf;
        if (!pdf) return;
        pdf.thumbs = !pdf.thumbs;
        if (pdf.thumbs && dev.portrait) pdf.assistant = false;
        render();
        return;
      }
      case 'pdf-page': {
        const pdf = state.pdf;
        if (!pdf) return;
        const p = Number(el.dataset.page);
        if (p) { pdf.page = p; render(); }
        return;
      }
      case 'pdf-zoom-in': { const pdf = state.pdf; if (!pdf) return; pdf.zoom = Math.min(200, pdf.zoom + 25); render(); return; }
      case 'pdf-zoom-out': { const pdf = state.pdf; if (!pdf) return; pdf.zoom = Math.max(75, pdf.zoom - 25); render(); return; }
      case 'toggle-pdf-fit': { const pdf = state.pdf; if (!pdf) return; pdf.fitMenu = !pdf.fitMenu; render(); return; }
      case 'pdf-set-fit': {
        const pdf = state.pdf;
        if (!pdf) return;
        const v = el.dataset.value;
        pdf.zoom = v === 'width' ? 125 : 100;
        pdf.fit = v === 'width' ? 'Fit width' : 'Fit page';
        pdf.fitMenu = false;
        render();
        return;
      }
      case 'pdf-pen': {
        const pdf = state.pdf;
        if (!pdf) return;
        pdf.pen = !pdf.pen;
        const b = document.querySelector('.pdf-reader [data-action="pdf-pen"]');
        if (b) b.classList.toggle('on', pdf.pen);
        toast(pdf.pen ? 'Highlighting on — select text on the page' : 'Highlighting off');
        return;
      }
      case 'pdf-sel-color': {
        const pdf = state.pdf;
        if (!pdf) return;
        const c = el.dataset.color;
        pdf.selColor = c;
        const sel = $('.pdfpage .sel2');
        if (sel) sel.style.background = COLOR_BG[c] || 'rgba(58,102,217,.24)';
        $$('.selbar .c').forEach((b) => b.classList.toggle('on', b.dataset.color === c));
        toast(`${COLOR_NAMES[c]} highlight`);
        return;
      }
      case 'pdf-sel-copy': {
        const sel = $('.pdfpage .sel2');
        copyText(sel ? sel.textContent.trim() : '', 'Copied selection');
        return;
      }
      case 'pdf-sel-note': {
        const pdf = state.pdf;
        if (!pdf) return;
        pdf.hasNote = true;
        render();
        toast(`Note added to page ${pdf.page}`);
        return;
      }
      case 'pdf-sel-explain': {
        const pdf = state.pdf;
        if (!pdf) return;
        pdf.assistant = true;
        pdf.asstAct = 'explain';
        if (dev.portrait) pdf.thumbs = false;
        render();
        return;
      }
      case 'pdf-assist-act': { const pdf = state.pdf; if (!pdf) return; pdf.asstAct = el.dataset.act; render(); return; }
      case 'pdf-assist-copy': {
        const pdf = state.pdf;
        if (!pdf) return;
        const res = pdfAssistantResult(pdf.asstAct);
        copyText(`${res.title}\n${res.paras.join('\n')}`, 'Copied');
        return;
      }
      case 'pdf-close-assistant': { const pdf = state.pdf; if (!pdf) return; pdf.assistant = false; render(); return; }
      case 'pdf-toggle-assistant': {
        const pdf = state.pdf;
        if (!pdf) return;
        pdf.assistant = !pdf.assistant;
        if (pdf.assistant && dev.portrait) pdf.thumbs = false;
        render();
        return;
      }

      /* ---- comic */
      case 'comic-menu': {
        const c = state.comic;
        if (!c) return;
        const m = el.dataset.menu;
        c.menu = c.menu === m ? null : m;
        render();
        return;
      }
      case 'comic-thumb': {
        const c = state.comic;
        if (!c) return;
        c.spread = Number(el.dataset.i);
        c.menu = null;
        render();
        return;
      }
      case 'comic-set': {
        const c = state.comic;
        if (!c) return;
        const key = el.dataset.key;
        const val = el.dataset.value;
        if (key === 'fit') { c.fit = val; c.menu = null; render(); return; }
        if (key === 'mode') { c.mode = val; state.prefs.comicPages = val; }
        else if (key === 'dir') { c.dir = val; state.prefs.comicDir = val; }
        else if (key === 'cover') { c.cover = val; }
        render();
        return;
      }
    }
  }

  /* ---------------------------------------------------------------- events */
  document.addEventListener('click', (e) => {
    const dock = e.target.closest('#dock');
    if (dock) {
      const pb = e.target.closest('[data-preview]');
      if (pb) {
        state.previewOverride = pb.dataset.preview;
        render();
        return;
      }
      const tb = e.target.closest('[data-theme]');
      if (tb) {
        state.prefs.theme = tb.dataset.theme;
        render();
        return;
      }
      return;
    }

    const actEl = e.target.closest('[data-action]');
    if (actEl) {
      handleAction(actEl.dataset.action, actEl, e);
      return;
    }

    /* click on a highlight mark */
    if (state.screen === 'reader' && state.reader && !state.reader.review && !state.reader.noteEditor) {
      const mark = e.target.closest('#reader-cols mark[data-hl]');
      if (mark) {
        const sel = window.getSelection();
        if (!sel || sel.isCollapsed) {
          const r = state.reader;
          const doc = getDoc(r.bookId);
          const h = doc.highlights.find((x) => x.id === mark.dataset.hl);
          closeAaPartial();
          showPalette({ rect: mark.getBoundingClientRect(), hlId: mark.dataset.hl, color: h ? h.color : 'y', quote: (mark.textContent || '').trim() });
        }
        return;
      }
    }

    /* clicks that do not hit an action: close transient menus / popovers */
    if (e.target.closest('.palette')) return;
    if (e.target.closest('.pop') || e.target.closest('[data-action="toggle-aa"]')) return;
    if (e.target.closest('.imp')) return;
    if (e.target.closest('.cpop') || e.target.closest('.cfit')) return;

    /* a fresh text selection ends with a click on the same paragraph: keep its palette */
    if (state.screen === 'reader' && state.reader && !state.reader.review) {
      const sel = window.getSelection();
      const cols = document.getElementById('reader-cols');
      if (sel && !sel.isCollapsed && cols && sel.anchorNode && cols.contains(sel.anchorNode)) return;
    }

    if (activePalette) closePalette();
    if (state.reader && state.reader.aaOpen) closeAaPartial();

    if (state.screen === 'library') {
      const menuOpen = state.ui.addMenu || state.ui.sortMenu;
      if (menuOpen) closeAddSortMenus();
      if (state.ui.importOpen) { state.ui.importOpen = false; $$('.imp').forEach((x) => x.remove()); }
    }
    if (state.screen === 'comic' && state.comic && state.comic.menu) {
      state.comic.menu = null;
      $$('.cpop, .cfit').forEach((x) => x.remove());
      $$('.comic-reader .rtop .tool.on').forEach((x) => x.classList.remove('on'));
    }
    if (state.screen === 'pdf' && state.pdf && state.pdf.fitMenu) {
      state.pdf.fitMenu = false;
      $$('.pdf-reader .rtop .menu').forEach((x) => x.remove());
    }
  });

  document.addEventListener('input', (e) => {
    const t = e.target;
    if (!t || !t.matches) return;
    if (t.id === 'search-input') {
      state.search = t.value;
      updateSearchUI();
      return;
    }
    if (t.id === 'note-text') {
      if (state.reader && state.reader.noteEditor) state.reader.noteEditor.text = t.value;
      const btn = document.getElementById('note-save');
      if (btn) btn.disabled = !t.value.trim();
      return;
    }
    if (t.matches('[data-slider="size"]')) {
      const r = state.reader;
      if (!r) return;
      const val = Number(t.value);
      r.size = val;
      const root = $('.reader');
      if (root) root.style.setProperty('--reader-size', val + 'px');
      const lbl = document.getElementById('aa-size-label');
      if (lbl) lbl.textContent = val + ' pt';
      return;
    }
    if (t.matches('[data-slider="margin"]')) {
      const r = state.reader;
      if (!r) return;
      const val = ['narrow', 'medium', 'wide'][Number(t.value)] || 'medium';
      r.margin = val;
      const root = $('.reader');
      if (root) {
        root.classList.remove('pad-narrow', 'pad-medium', 'pad-wide');
        root.classList.add('pad-' + val);
      }
      const lbl = document.getElementById('aa-margin-label');
      if (lbl) lbl.textContent = cap(val);
      return;
    }
    if (t.matches('[data-pref-range="size"]')) {
      state.prefs.size = Number(t.value);
      const lbl = document.getElementById('pref-size-val');
      if (lbl) lbl.textContent = state.prefs.size + ' pt';
      return;
    }
  });

  function handleEscape(e) {
    if (state.screen === 'reader' && state.reader) {
      const r = state.reader;
      if (r.noteEditor) { cancelNoteEditor(); return true; }
      if (activePalette) { closePalette(); return true; }
      if (r.aaOpen) { closeAaPartial(); return true; }
      if (r.review) { r.review = null; render(); return true; }
    }
    if (state.screen === 'pdf' && state.pdf) {
      const pdf = state.pdf;
      if (pdf.fitMenu) { pdf.fitMenu = false; render(); return true; }
      if (pdf.assistant) { pdf.assistant = false; render(); return true; }
    }
    if (state.screen === 'comic' && state.comic && state.comic.menu) {
      state.comic.menu = null;
      render();
      return true;
    }
    if (state.screen === 'library') {
      if (state.ui.touchIdOpen) { state.ui.touchIdOpen = false; render(); return true; }
      if (state.ui.newCollection) { state.ui.newCollection = false; render(); return true; }
      if (state.ui.settingsOpen) { state.ui.settingsOpen = false; render(); return true; }
      if (state.ui.addMenu || state.ui.sortMenu) { state.ui.addMenu = false; state.ui.sortMenu = false; render(); return true; }
      if (state.ui.importOpen) { state.ui.importOpen = false; render(); return true; }
      if (state.railOpen) { state.railOpen = false; render(); return true; }
      if (state.search) { state.search = ''; updateSearchUI(); return true; }
    }
    return false;
  }

  document.addEventListener('keydown', (e) => {
    const tag = (e.target && e.target.tagName ? e.target.tagName : '').toLowerCase();
    const typing = tag === 'input' || tag === 'textarea' || (e.target && e.target.isContentEditable);

    if (e.key === 'Escape') {
      if (handleEscape(e)) { e.preventDefault(); }
      return;
    }

    /* command shortcuts */
    if ((e.metaKey || e.ctrlKey) && !e.altKey) {
      const k = e.key.toLowerCase();
      if (k === 'f') {
        const si = document.getElementById('search-input');
        if (si) { e.preventDefault(); si.focus(); const len = si.value.length; try { si.setSelectionRange(len, len); } catch (err) { /* noop */ } }
        return;
      }
      if (k === ',') { e.preventDefault(); if (state.screen === 'library') { state.ui.settingsOpen = true; render(); } return; }
      if (k === 'o' && state.screen === 'library') {
        e.preventDefault();
        state.ui.importOpen = true;
        render();
        return;
      }
      if (k === 'enter' && state.screen === 'reader' && state.reader && state.reader.noteEditor) {
        e.preventDefault();
        saveNoteEditor();
        return;
      }
      if (k === 't' && state.screen === 'reader' && state.reader) {
        e.preventDefault();
        state.reader.sidebar = !state.reader.sidebar;
        if (state.reader.sidebar && getDevice().portrait) { state.reader.assistant = false; state.reader.notesPane = false; }
        render();
        return;
      }
    }

    if (typing) {
      if (e.key === 'Enter' && e.target.id === 'newcol-input' && state.ui.newCollection) {
        e.preventDefault();
        const btn = document.querySelector('[data-action="create-collection"]');
        if (btn) handleAction('create-collection', btn, e);
      }
      return;
    }

    /* review keys */
    if (state.screen === 'reader' && state.reader && state.reader.review) {
      if (e.key === 'ArrowLeft') { e.preventDefault(); reviewMove(-1); return; }
      if (e.key === 'ArrowRight') { e.preventDefault(); reviewMove(1); return; }
      if (e.key === 'Enter') { e.preventDefault(); reviewGoto(); return; }
      if (e.key === 'e' || e.key === 'E') { e.preventDefault(); reviewEdit(); return; }
      if (e.key === 'Backspace' || e.key === 'Delete') { e.preventDefault(); reviewDelete(); return; }
    }

    /* comic keys */
    if (state.screen === 'comic' && state.comic) {
      const c = state.comic;
      const book = bookById(c.bookId);
      const maxI = Math.max(0, Math.max(10, Math.min(18, Math.ceil((book.pages || 32) / 2))) - 1);
      if (e.key === 'ArrowLeft') { e.preventDefault(); c.spread = Math.max(0, c.spread - 1); c.menu = null; render(); return; }
      if (e.key === 'ArrowRight') { e.preventDefault(); c.spread = Math.min(maxI, c.spread + 1); c.menu = null; render(); return; }
    }

    /* reader: escape handled; no other single-key actions */
  });

  document.addEventListener('mouseup', (e) => {
    if (e.target && e.target.closest && e.target.closest('.palette')) return;
    if (e.target && e.target.closest && e.target.closest('.note-sheet')) return;
    if (e.target && e.target.closest && e.target.closest('.cols')) paletteFromSelection();
  });

  document.addEventListener('touchend', (e) => {
    if (!e.target || !e.target.closest) return;
    if (e.target.closest('.palette') || e.target.closest('.note-sheet')) return;
    if (!e.target.closest('.cols')) return;
    setTimeout(() => paletteFromSelection(), 140);
  }, { passive: true });

  document.addEventListener('scroll', (e) => {
    if (e.target && e.target.id === 'page-scroll') closePalette();
  }, true);

  /* system appearance */
  if (mq.addEventListener) mq.addEventListener('change', () => { if (state.prefs.theme === 'auto') render(); });
  else if (mq.addListener) mq.addListener(() => { if (state.prefs.theme === 'auto') render(); });

  /* resize */
  let lastDeviceKey = '';
  window.addEventListener('resize', () => {
    if (window.innerWidth <= 1366 && window.innerHeight >= 600 && window.innerHeight >= window.innerWidth * 0.6) state.previewOverride = null;
    const dev = getDevice();
    const key = `${dev.type}|${dev.framed}|${dev.native}|${dev.portrait}`;
    if (key !== lastDeviceKey) {
      lastDeviceKey = key;
      render();
    } else {
      applyStage(dev);
      updateDock(dev);
      if (state.screen === 'pdf') positionPdfSelbar();
    }
  });

  /* URL params for quick review */
  (function init() {
    const qp = new URLSearchParams(location.search);
    const theme = qp.get('theme');
    if (theme === 'day' || theme === 'night' || theme === 'auto') state.prefs.theme = theme;
    const dev = qp.get('device');
    if (dev === 'mac' || dev === 'ipad' || dev === 'ipad-p') state.previewOverride = dev;
    const screen = qp.get('screen');
    render();
    if (screen === 'reader') openReader('salt-road');
    else if (screen === 'reader-notes' || screen === 'ipad-split') openReader('salt-road', { sidebar: false });
    else if (screen === 'review') { openReader('salt-road'); openReview(); }
    else if (screen === 'pdf') openPdf('rainfall');
    else if (screen === 'comic') openComic('nightjar');
    const d0 = getDevice();
    lastDeviceKey = `${d0.type}|${d0.framed}|${d0.native}|${d0.portrait}`;
  })();

})();
