import '../ir/ir.dart';
import '../scale/style.dart';

// ---------------------------------------------------------------------------
// Template gallery — every template is a FINISHED app, built programmatically
// in the Dart IR API so it is correct by construction (the wire dialect can
// drift; these cannot — the floor test pins parse+eval for each).
//
// The finished bar, per template:
//   1. every visible datum is bound (edges from cells/fields into slots),
//   2. the primary collection has a full CRUD loop (append / each / toggle or
//      patch / drop),
//   3. derived state runs through edges and λs (count, sum, filter, show),
//   4. at least one data-driven UI state (empty state via NIf, or a router).
//
// Display-only pieces (portfolio, landing, editorial pieces) are curated as
// such and stay static on purpose.
// ---------------------------------------------------------------------------

// ── authoring helpers ──────────────────────────────────────────────────────

/// Fractional positions are the ordering key inside stacks and grids; assign
/// them by index so authors never hand-maintain them.
List<ChildEntry> _seq(List<ChildEntry> kids) => [
      for (var i = 0; i < kids.length; i++)
        ChildEntry(kids[i].id, _posDigit(i), kids[i].k,
            style: kids[i].style, role: kids[i].role, x: kids[i].x, y: kids[i].y)
    ];

String _posDigit(int i) {
  const digits =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  return digits[i];
}

ChildEntry _kid(String id, NodeKind k,
    {Style style = const Style(), Role role = Role.rNone}) {
  return ChildEntry(id, '0', k, style: style, role: role);
}

ChildEntry _text(String id, String content,
    {Style style = const Style(), Role role = Role.rNone}) {
  return _kid(id, NText(content), style: style, role: role);
}

ChildEntry _btn(String id, String label, ActionData act,
    {Style style = const Style()}) {
  return _kid(id, NButton(label, act), style: style);
}

ChildEntry _input(String id, String cell, String placeholder) {
  return _kid(id, NInput(cell, placeholder));
}

NStack _colNode(List<ChildEntry> kids,
        {SpaceRank gap = SpaceRank.within}) =>
    NStack(Dir.dv, gap, _seq(kids));

NStack _rowNode(List<ChildEntry> kids,
        {SpaceRank gap = SpaceRank.within}) =>
    NStack(Dir.dh, gap, _seq(kids));

ChildEntry _col(String id, List<ChildEntry> kids,
    {SpaceRank gap = SpaceRank.within, Style style = const Style()}) {
  return _kid(id, _colNode(kids, gap: gap), style: style);
}

ChildEntry _row(String id, List<ChildEntry> kids,
    {SpaceRank gap = SpaceRank.within, Style style = const Style()}) {
  return _kid(id, _rowNode(kids, gap: gap), style: style);
}

/// Bind a string cell into a node's text slot.
EdgeData _bindCell(String cell, String nodeId) =>
    EdgeData(SCell(cell), const FIdStr(), nodeId, Slot.sText);

/// Bind a repeater row's string field into a node's text slot.
EdgeData _bindField(String field, String nodeId) =>
    EdgeData(SField(field), const FIdStr(), nodeId, Slot.sText);

/// Bind a repeater row's int field through show-int.
EdgeData _bindIntField(String field, String nodeId) =>
    EdgeData(SField(field), const FShowInt(), nodeId, Slot.sText);

const _head = Style(step: TypeStep.Ts5, weight: Weight.WtBold);
const _sub = Style(fg: PInk(InkTone.inkSoft), step: TypeStep.Ts0);
const _label = Style(fg: PInk(InkTone.inkSoft), step: TypeStep.TsM1);
const _strong = Style(weight: Weight.WtBold, step: TypeStep.Ts1);
const _section = Style(step: TypeStep.Ts2, weight: Weight.WtBold);
const _card = Style(
    bg: PPaper(PaperTone.paperSoft),
    radius: Radius.RaM,
    border: Stroke.SkThin,
    shadow: Elev.ElSoft,
    pad: Measure.MsSnug);

// ── 1. todo — the canonical CRUD app ───────────────────────────────────────

App _buildTodo() {
  const todoRec = TRec([
    Field('key', TStr()),
    Field('text', TStr()),
    Field('done', TBool()),
  ]);

  // One row shape per screen (ids are global in the eval namespace, so each
  // screen's rows carry the screen's prefix). Drop always targets the source
  // list — the filtered views are projections, not copies.
  List<ChildEntry> todoRows(String pfx) => [
        _btn('row-check-$pfx', '○',
            const AToggle(Path('todos', [PRow(), PField('done')]))),
        _text('row-text-$pfx', ''),
        _btn('row-drop-$pfx', '✕',
            ADrop('todos', XFn(const FIdStr(), const XField('key')))),
      ];

  return App(0, [
    const Cell('new-task', TStr(), init: VStr('')),
    const Cell('todo-seq', TInt(), init: VInt(0)),
    const Cell('view', TStr(), init: VStr('all')),
    Cell(
      'todos',
      const TList(todoRec),
      init: VList(todoRec, [
        const VRec({
          'key': VStr('i0'),
          'text': VStr('Review the two-gate parser'),
          'done': VBool(true),
        }),
        const VRec({
          'key': VStr('i1'),
          'text': VStr('Wire the sum λ into the expense total'),
          'done': VBool(false),
        }),
        const VRec({
          'key': VStr('i2'),
          'text': VStr('Export the Flutter project and run it'),
          'done': VBool(false),
        }),
      ]),
    ),
    // Derived: the two filtered views, the open count, the empty state.
    Cell(
      'active',
      const TList(todoRec),
      from: XFn(
        FFilter(const Pred('done', XLit(VBool(false)))),
        const XCell('todos'),
      ),
    ),
    Cell(
      'done-list',
      const TList(todoRec),
      from: XFn(
        FFilter(const Pred('done', XLit(VBool(true)))),
        const XCell('todos'),
      ),
    ),
    Cell('open-count', const TInt(),
        from: const XFn(FCount(), XCell('active'))),
    Cell(
      'open-label',
      const TStr(),
      from: XBin(
        Bin.bAdd,
        const XFn(FShowInt(), XCell('open-count')),
        const XLit(VStr(' open')),
      ),
    ),
    Cell('is-empty', const TBool(),
        from: const XFn(FIsEmpty(), XCell('todos'))),
  ], [
    _bindField('text', 'row-text-all'),
    _bindField('text', 'row-text-active'),
    _bindField('text', 'row-text-done'),
    _bindCell('open-label', 'open-count-text'),
  ],
      Node('app', _colNode([
        _col('head', [
          _text('head-title', 'Todos', style: _head, role: Role.rHead),
          _text('head-sub', 'Things to do, held in one document.', style: _sub),
          _text('open-count-text', '', style: _label),
        ]),
        // Filter router: the view cell names the visible screen.
        _kid(
          'screens',
          NScreen('view', [
            _kid('all', NEach('todos', _seq(todoRows('all')))),
            _kid('active', NEach('active', _seq(todoRows('active')))),
            _kid('done', NEach('done-list', _seq(todoRows('done')))),
          ]),
        ),
        _row('filters', [
          _btn('f-all', 'All', const ASet('view', VStr('all'))),
          _btn('f-active', 'Active', const ASet('view', VStr('active'))),
          _btn('f-done', 'Done', const ASet('view', VStr('done'))),
        ], gap: SpaceRank.inline),
        // Empty state — visible only while the list holds nothing.
        _kid('empty', NIf('is-empty', [
          _text('empty-text', 'Nothing yet — add your first task.', style: _sub),
        ])),
        _row('composer', [
          _input('composer-input', 'new-task', 'What needs doing?'),
          _btn('composer-add', 'Add',
              AAppend('todos', 'todo-seq', [const AField('text', XCell('new-task'))])),
        ]),
      ], gap: SpaceRank.between)));
}

// ── 2. expenses — sum λ + consume-on-append form ───────────────────────────

App _buildExpenses() {
  const expRec = TRec([
    Field('key', TStr()),
    Field('label', TStr()),
    Field('amount', TInt()),
  ]);

  return App(0, [
    const Cell('draft-label', TStr(), init: VStr('')),
    const Cell('draft-amount', TStr(), init: VStr('')),
    const Cell('exp-seq', TInt(), init: VInt(0)),
    Cell(
      'expenses',
      const TList(expRec),
      init: VList(expRec, [
        const VRec({'key': VStr('i0'), 'label': VStr('Coffee'), 'amount': VInt(4)}),
        const VRec({'key': VStr('i1'), 'label': VStr('Train'), 'amount': VInt(9)}),
        const VRec({'key': VStr('i2'), 'label': VStr('Book'), 'amount': VInt(21)}),
      ]),
    ),
    Cell('total', const TInt(),
        from: const XFn(FSum('amount'), XCell('expenses'))),
    Cell(
      'total-label',
      const TStr(),
      from: XBin(Bin.bAdd, const XLit(VStr(r'$ ')),
          const XFn(FShowInt(), XCell('total'))),
    ),
  ], [
    _bindField('label', 'exp-row-label'),
    _bindIntField('amount', 'exp-row-amount'),
    _bindCell('total-label', 'exp-total-text'),
  ],
      Node('app', _colNode([
        _col('exp-head', [
          _text('exp-title', 'Expenses', style: _head, role: Role.rHead),
          _text('exp-total-text', '', style: _strong),
        ]),
        _kid('exp-list', NEach('expenses', _seq([
          _row('exp-row', [
            _text('exp-row-label', ''),
            _text('exp-row-amount', '', style: _label),
            _btn('exp-row-drop', '✕',
                ADrop('expenses', XFn(const FIdStr(), const XField('key')))),
          ]),
        ]))),
        _row('exp-form', [
          _input('exp-form-label', 'draft-label', 'What did you buy?'),
          _input('exp-form-amount', 'draft-amount', r'Amount in dollars'),
          _btn('exp-form-add', 'Add', AAppend('expenses', 'exp-seq', [
            const AField('label', XCell('draft-label')),
            AField('amount', const XFn(FReadInt(), XCell('draft-amount'))),
          ])),
        ]),
      ], gap: SpaceRank.between)));
}

// ── 3. store — two screens, a cart, and a derived total ────────────────────

App _buildStore() {
  const prodRec = TRec([
    Field('key', TStr()),
    Field('name', TStr()),
    Field('price', TInt()),
  ]);
  const products = [
    {'key': 'p1', 'name': 'Classic Sneakers', 'price': 89},
    {'key': 'p2', 'name': 'Leather Wallet', 'price': 45},
    {'key': 'p3', 'name': 'Headphones', 'price': 199},
    {'key': 'p4', 'name': 'Wool Runner', 'price': 130},
    {'key': 'p5', 'name': 'Canvas Tote', 'price': 32},
    {'key': 'p6', 'name': 'Brass Keyring', 'price': 18},
  ];

  return App(0, [
    const Cell('view', TStr(), init: VStr('shop')),
    const Cell('cart-seq', TInt(), init: VInt(0)),
    Cell(
      'catalog',
      const TList(prodRec),
      init: VList(prodRec, [
        for (final p in products)
          VRec({
            'key': VStr(p['key'] as String),
            'name': VStr(p['name'] as String),
            'price': VInt(p['price'] as int),
          }),
      ]),
    ),
    const Cell('cart', TList(prodRec), init: VList(prodRec, [])),
    Cell('cart-count', const TInt(), from: const XFn(FCount(), XCell('cart'))),
    Cell('cart-total', const TInt(),
        from: const XFn(FSum('price'), XCell('cart'))),
    Cell(
      'count-label',
      const TStr(),
      from: XBin(Bin.bAdd, const XFn(FShowInt(), XCell('cart-count')),
          const XLit(VStr(' in cart'))),
    ),
    Cell(
      'total-label',
      const TStr(),
      from: XBin(Bin.bAdd, const XLit(VStr(r'total $ ')),
          const XFn(FShowInt(), XCell('cart-total'))),
    ),
  ], [
    _bindField('name', 'shop-card-name'),
    _bindIntField('price', 'shop-card-price'),
    _bindField('name', 'cart-row-name'),
    _bindIntField('price', 'cart-row-price'),
    _bindCell('count-label', 'store-count-text'),
    _bindCell('total-label', 'cart-total-text'),
  ],
      Node('app', _colNode([
        _row('store-head', [
          _text('store-title', 'Store', style: _head, role: Role.rHead),
          _btn('store-cart-btn', 'Cart', const ASet('view', VStr('cart'))),
          _text('store-count-text', '', style: _label),
        ], gap: SpaceRank.between),
        _kid('store-screens', NScreen('view', [
          // Shop screen: a grid of catalog cards, each appending to the cart.
          _kid('shop', NGrid(Cols.c3, SpaceRank.between, _seq([
            _kid('shop-cards', NEach('catalog', _seq([
              _col('shop-card', [
                _text('shop-card-name', '', style: _strong),
                _text('shop-card-price', '', style: _label),
                _btn('shop-card-add', 'Add to cart',
                    AAppend('cart', 'cart-seq', [
                      const AField('name', XField('name')),
                      const AField('price', XField('price')),
                    ])),
              ], style: _card),
            ]))),
          ]))),
          // Cart screen: bound rows, per-row remove, derived total.
          _kid('cart', _colNode([
            _kid('cart-rows', NEach('cart', _seq([
              _row('cart-row', [
                _text('cart-row-name', ''),
                _text('cart-row-price', '', style: _label),
                _btn('cart-row-drop', '✕',
                    ADrop('cart', XFn(const FIdStr(), const XField('key')))),
              ]),
            ]))),
            _text('cart-total-text', '', style: _strong),
            _btn('cart-back', 'Keep shopping', const ASet('view', VStr('shop'))),
          ], gap: SpaceRank.between)),
        ])),
      ], gap: SpaceRank.between)));
}

// ── 4. chat — append-only thread with bound rows ───────────────────────────

App _buildChat() {
  const msgRec = TRec([
    Field('key', TStr()),
    Field('author', TStr()),
    Field('text', TStr()),
  ]);

  return App(0, [
    const Cell('draft', TStr(), init: VStr('')),
    const Cell('msg-seq', TInt(), init: VInt(0)),
    Cell(
      'messages',
      const TList(msgRec),
      init: VList(msgRec, [
        const VRec({
          'key': VStr('i0'),
          'author': VStr('ada'),
          'text': VStr('The two gates refused a malformed doc this morning.'),
        }),
        const VRec({
          'key': VStr('i1'),
          'author': VStr('me'),
          'text': VStr('As they should. What did it try to sneak past?'),
        }),
        const VRec({
          'key': VStr('i2'),
          'author': VStr('ada'),
          'text': VStr('A cell with two origins. Unrepresentable, apparently.'),
        }),
      ]),
    ),
  ], [
    _bindField('author', 'chat-row-author'),
    _bindField('text', 'chat-row-text'),
  ],
      Node('app', _colNode([
        _col('chat-head', [
          _text('chat-title', 'Ada', style: _head, role: Role.rHead),
          _text('chat-sub', 'kernel notes', style: _sub),
        ]),
        _kid('chat-rows', NEach('messages', _seq([
          _col('chat-row', [
            _text('chat-row-author', '', style: _label),
            _text('chat-row-text', ''),
          ]),
        ]))),
        _row('chat-composer', [
          _input('chat-input', 'draft', 'Message'),
          _btn('chat-send', 'Send', AAppend('messages', 'msg-seq', [
            const AField('author', XLit(VStr('me'))),
            const AField('text', XCell('draft')),
          ])),
        ]),
      ], gap: SpaceRank.between)));
}

// ── 5. dashboard — every stat derived, none hardcoded ──────────────────────

App _buildDashboard() {
  const metricRec = TRec([
    Field('key', TStr()),
    Field('label', TStr()),
    Field('value', TInt()),
  ]);
  const eventRec = TRec([
    Field('key', TStr()),
    Field('what', TStr()),
  ]);

  return App(0, [
    Cell(
      'metrics',
      const TList(metricRec),
      init: VList(metricRec, [
        const VRec({'key': VStr('i0'), 'label': VStr('Signups'), 'value': VInt(1240)}),
        const VRec({'key': VStr('i1'), 'label': VStr('Orders'), 'value': VInt(312)}),
        const VRec({'key': VStr('i2'), 'label': VStr('Refunds'), 'value': VInt(7)}),
      ]),
    ),
    Cell(
      'activity',
      const TList(eventRec),
      init: VList(eventRec, [
        const VRec({'key': VStr('i0'), 'what': VStr('New signup — ada@example.com')}),
        const VRec({'key': VStr('i1'), 'what': VStr('Order #1042 shipped')}),
        const VRec({'key': VStr('i2'), 'what': VStr('Refund issued on #1038')}),
        const VRec({'key': VStr('i3'), 'what': VStr('Deploy v0.1.0 to production')}),
      ]),
    ),
    // The headline number is the fold of the metric values — never authored.
    Cell('headline', const TInt(),
        from: const XFn(FSum('value'), XCell('metrics'))),
    Cell(
      'headline-label',
      const TStr(),
      from: XBin(Bin.bAdd, const XLit(VStr('tracked total: ')),
          const XFn(FShowInt(), XCell('headline'))),
    ),
  ], [
    _bindField('label', 'stat-label'),
    _bindIntField('value', 'stat-value'),
    _bindField('what', 'activity-row-text'),
    _bindCell('headline-label', 'dash-headline'),
  ],
      Node('app', _colNode([
        _col('dash-head', [
          _text('dash-title', 'Dashboard', style: _head, role: Role.rHead),
          _text('dash-headline', '', style: _label),
        ]),
        _kid('stat-cards', NGrid(Cols.c3, SpaceRank.between, _seq([
          _kid('stat-card', NEach('metrics', _seq([
            _col('stat', [
              _text('stat-label', '', style: _label),
              _text('stat-value', '', style: _strong),
            ], style: _card),
          ]))),
        ]))),
        _col('dash-activity', [
          _text('activity-title', 'Recent activity', style: _section),
          _kid('activity-rows', NEach('activity', _seq([
            _text('activity-row-text', ''),
          ]))),
        ], gap: SpaceRank.groupPad),
      ], gap: SpaceRank.between)));
}

// ── 6. settings — toggles that actually toggle ─────────────────────────────

App _buildSettings() {
  return App(0, [
    const Cell('dark', TBool(), init: VBool(false)),
    const Cell('notify', TBool(), init: VBool(true)),
  ], [
    EdgeData(SCell('dark'), const FShowBool(), 'dark-value', Slot.sText),
    EdgeData(SCell('notify'), const FShowBool(), 'notify-value', Slot.sText),
  ],
      Node('app', _colNode([
        _text('set-title', 'Settings', style: _head, role: Role.rHead),
        _col('set-prefs', [
          _text('set-prefs-title', 'Preferences', style: _section),
          _row('set-dark', [
            _text('set-dark-label', 'Dark mode'),
            _btn('set-dark-toggle', 'Toggle', const AToggle(Path('dark', []))),
            _text('dark-value', '', style: _label),
          ], gap: SpaceRank.between),
          _row('set-notify', [
            _text('set-notify-label', 'Notifications'),
            _btn('set-notify-toggle', 'Toggle',
                const AToggle(Path('notify', []))),
            _text('notify-value', '', style: _label),
          ], gap: SpaceRank.between),
        ], gap: SpaceRank.groupPad),
      ], gap: SpaceRank.between)));
}

// ── 7. blog — data-driven posts ────────────────────────────────────────────

App _buildBlog() {
  const postRec = TRec([
    Field('key', TStr()),
    Field('title', TStr()),
    Field('excerpt', TStr()),
  ]);

  return App(0, [
    Cell(
      'posts',
      const TList(postRec),
      init: VList(postRec, [
        const VRec({
          'key': VStr('i0'),
          'title': VStr('The closed algebra'),
          'excerpt': VStr('Why nine node kinds are enough for whole apps.'),
        }),
        const VRec({
          'key': VStr('i1'),
          'title': VStr('Two gates, one canvas'),
          'excerpt': VStr('How the judge refuses broken documents before render.'),
        }),
        const VRec({
          'key': VStr('i2'),
          'title': VStr('state = fold(ledger)'),
          'excerpt': VStr('Deterministic UI from an immutable event log.'),
        }),
      ]),
    ),
  ], [
    _bindField('title', 'post-title'),
    _bindField('excerpt', 'post-excerpt'),
  ],
      Node('app', _colNode([
        _col('blog-head', [
          _text('blog-title', 'The Kernel Notes', style: _head, role: Role.rHead),
          _text('blog-sub', 'Notes on building software that cannot lie.', style: _sub),
        ]),
        _kid('post-rows', NEach('posts', _seq([
          _col('post', [
            _text('post-title', '', style: _strong),
            _text('post-excerpt', '', style: _sub),
          ], style: _card),
        ]))),
      ], gap: SpaceRank.between)));
}

// ── 8. portfolio — curated display piece ───────────────────────────────────

App _buildPortfolio() {
  const projRec = TRec([
    Field('key', TStr()),
    Field('name', TStr()),
    Field('blurb', TStr()),
  ]);

  return App(0, [
    Cell(
      'projects',
      const TList(projRec),
      init: VList(projRec, [
        const VRec({
          'key': VStr('i0'),
          'name': VStr('Kernel'),
          'blurb': VStr('A closed algebra for application state.'),
        }),
        const VRec({
          'key': VStr('i1'),
          'name': VStr('Judge'),
          'blurb': VStr('Two gates between a sentence and a canvas.'),
        }),
        const VRec({
          'key': VStr('i2'),
          'name': VStr('Emitter'),
          'blurb': VStr('One document, projected to widgets and to Dart.'),
        }),
        const VRec({
          'key': VStr('i3'),
          'name': VStr('Ledger'),
          'blurb': VStr('Every press is an immutable step in the fold.'),
        }),
      ]),
    ),
  ], [
    _bindField('name', 'proj-name'),
    _bindField('blurb', 'proj-blurb'),
  ],
      Node('app', _colNode([
        _col('pf-head', [
          _text('pf-name', 'Studio Ledger', style: _head, role: Role.rHead),
          _text('pf-role', 'Design engineering', style: _sub),
          _text('pf-bio',
              'We build tools whose output cannot lie — the mechanism is the product.',
              style: const Style(step: TypeStep.Ts0)),
        ]),
        _kid('pf-grid', NGrid(Cols.c2, SpaceRank.between, _seq([
          _kid('proj-cards', NEach('projects', _seq([
            _col('proj', [
              _text('proj-name', '', style: _strong),
              _text('proj-blurb', '', style: _sub),
            ], style: _card),
          ]))),
        ]))),
      ], gap: SpaceRank.between)));
}

// ── 9. reading list — editorial display piece ──────────────────────────────

App _buildReadingList() {
  const bookRec = TRec([
    Field('key', TStr()),
    Field('title', TStr()),
    Field('author', TStr()),
    Field('tag', TStr()),
  ]);
  const books = [
    {'key': 'b1', 'title': 'Design as Art', 'author': 'Bruno Munari', 'tag': 'Design'},
    {'key': 'b2', 'title': 'The Design of Everyday Things', 'author': 'Don Norman', 'tag': 'UX'},
    {'key': 'b3', 'title': 'Grid Systems', 'author': 'Josef Muller-Brockmann', 'tag': 'Layout'},
    {'key': 'b4', 'title': 'Thinking with Type', 'author': 'Ellen Lupton', 'tag': 'Typography'},
    {'key': 'b5', 'title': 'Sprint', 'author': 'Jake Knapp', 'tag': 'Process'},
    {'key': 'b6', 'title': 'Atomic Design', 'author': 'Brad Frost', 'tag': 'Systems'},
  ];

  ChildEntry bookCard(Map<String, String> b, String pos) {
    final key = b['key']!;
    return ChildEntry('card-$key', pos,
        _colNode([
          _text('title-$key', b['title']!, style: _strong, role: Role.rSub),
          _text('author-$key', b['author']!, style: _label),
          _text('tag-$key', b['tag']!,
              style: const Style(
                  fg: PBlue(BlueTone.blueDeep),
                  step: TypeStep.TsM1,
                  weight: Weight.WtMedium)),
        ]),
        style: _card);
  }

  return App(0, [
    const Cell('view', TStr(), init: VStr('list')),
    Cell(
      'books',
      const TList(bookRec),
      init: VList(bookRec, [
        for (final b in books)
          VRec({
            'key': VStr(b['key']!),
            'title': VStr(b['title']!),
            'author': VStr(b['author']!),
            'tag': VStr(b['tag']!),
          }),
      ]),
    ),
  ], [
    _bindField('title', 'rl-title'),
    _bindField('author', 'rl-author'),
  ],
      Node('app', _colNode([
        _col('rl-head', [
          _text('rl-title', 'Reading List', style: _head, role: Role.rHead),
          _text('rl-sub', 'Books that shaped how we think about design.',
              style: _sub),
          _text('rl-author', '', style: _label),
        ]),
        _kid('rl-grid', NGrid(Cols.c3, SpaceRank.between, [
          for (var i = 0; i < books.length; i++) bookCard(books[i], _posDigit(i)),
        ])),
      ], gap: SpaceRank.between)));
}

// ── landing page ─────────────────────────────────────────────────────────

App _buildLandingPage() {
  return App(0, [
    const Cell('view', TStr(), init: VStr('home')),
  ], [], const Node('app', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('hero-title', '0', NText('Build apps with words'),
        style: Style(step: TypeStep.Ts6, weight: Weight.WtBold), role: Role.rHead),
    ChildEntry('hero-sub', '1', NText('Describe your idea. Get a working Flutter app in seconds.'),
        style: Style(fg: PInk(InkTone.inkSoft), step: TypeStep.Ts1)),
    ChildEntry('hero-cta', '2', NText('Get Started'),
        style: Style(weight: Weight.WtMedium)),
    ChildEntry('features', '3', NGrid(Cols.c3, SpaceRank.between, [
      ChildEntry('f1', '0', NText('Fast'), style: Style(weight: Weight.WtBold)),
      ChildEntry('f2', '1', NText('Typed'), style: Style(weight: Weight.WtBold)),
      ChildEntry('f3', '2', NText('Open source'), style: Style(weight: Weight.WtBold)),
    ])),
    ChildEntry('testimonials', '4', NStack(Dir.dv, SpaceRank.between, [
      ChildEntry('t1', '0', NText('"Changed how I prototype."')),
      ChildEntry('t2', '1', NText('"The kernel is the spec."')),
      ChildEntry('t3', '2', NText('"No vendor lock-in."')),
    ])),
    ChildEntry('footer', '5', NText('Open source · Data you own'),
        style: Style(fg: PInk(InkTone.inkSoft))),
  ])));
}

// ── product catalog ──────────────────────────────────────────────────────

App _buildProductCatalog() {
  return App(0, [
    const Cell('view', TStr(), init: VStr('catalog')),
  ], [], Node('app', NStack(Dir.dv, SpaceRank.between, [
    ChildEntry('hero', '0', NStack(Dir.dv, SpaceRank.groupPad, [
      const ChildEntry('hero-title', '0', NText('Modern essentials for everyday living.'),
          style: Style(fg: PPaper(PaperTone.paperSoft), step: TypeStep.Ts5, weight: Weight.WtBold), role: Role.rHead),
      const ChildEntry('hero-sub', '1', NText('Curated objects made with care.'),
          style: Style(fg: PInk(InkTone.inkSoft), step: TypeStep.Ts0)),
      ChildEntry('hero-cta', '2', const NText('Shop Collection'),
          style: const Style(bg: PBlue(BlueTone.blueDeep), radius: Radius.RaM, fg: PPaper(PaperTone.paperSoft))),
    ]), style: const Style(bg: PInk(InkTone.inkHeavy), radius: Radius.RaM, pad: Measure.MsOpen)),
    ChildEntry('cats', '1', NStack(Dir.dh, SpaceRank.within, [
      ChildEntry('c-all', '0', const NText('All'),
          style: const Style(bg: PBlue(BlueTone.blueDeep), fg: PPaper(PaperTone.paperSoft), radius: Radius.RaFull)),
      ChildEntry('c-furn', '1', const NText('Furniture'), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
      ChildEntry('c-text', '2', const NText('Textiles'), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
      ChildEntry('c-decor', '3', const NText('Decor'), style: const Style(border: Stroke.SkThin, radius: Radius.RaFull)),
    ])),
    ChildEntry('grid', '2', NGrid(Cols.c3, SpaceRank.between, [
      _productCard('Oak Side Table', r'$189', '4.8', '0'),
      _productCard('Linen Throw', r'$64', '4.6', '1'),
      _productCard('Ceramic Vase', r'$42', '4.9', '2'),
      _productCard('Wool Rug', r'$245', '4.7', '3'),
      _productCard('Pendant Lamp', r'$128', '4.5', '4'),
      _productCard('Teak Chair', r'$320', '4.8', '5'),
      _productCard('Cotton Cushion', r'$38', '4.4', '6'),
      _productCard('Brass Shelf', r'$156', '4.6', '7'),
    ])),
  ])));
}

ChildEntry _productCard(String name, String price, String rating, String pos) {
  return ChildEntry('card-$pos', pos, NStack(Dir.dv, SpaceRank.within, [
    ChildEntry('name-$pos', '0', NText(name),
        style: const Style(weight: Weight.WtBold, step: TypeStep.Ts1), role: Role.rSub),
    ChildEntry('meta-$pos', '1', NStack(Dir.dh, SpaceRank.between, [
      ChildEntry('price-$pos', '0', NText(price), style: const Style(weight: Weight.WtBold)),
      ChildEntry('rating-$pos', '1', NText('★ $rating'),
          style: const Style(fg: PInk(InkTone.inkSoft), step: TypeStep.TsM1)),
    ])),
  ]), style: const Style(bg: PPaper(PaperTone.paperSoft), radius: Radius.RaM, border: Stroke.SkThin, shadow: Elev.ElSoft, pad: Measure.MsSnug));
}

// ── gallery ────────────────────────────────────────────────────────────────

/// Template category — used for gallery grouping/filtering.
enum TemplateCategory {
  business,
  productivity,
  social,
  commerce,
  lifestyle,
}

extension TemplateCategoryX on TemplateCategory {
  String get label => switch (this) {
        TemplateCategory.business => 'Business',
        TemplateCategory.productivity => 'Productivity',
        TemplateCategory.social => 'Social',
        TemplateCategory.commerce => 'Commerce',
        TemplateCategory.lifestyle => 'Lifestyle',
      };
}

class AppTemplate {
  final String id;
  final String name;
  final String description;
  final String icon; // Material icon name
  final TemplateCategory category;
  final String prompt;
  final App Function() appBuilder;

  const AppTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.category,
    required this.prompt,
    required this.appBuilder,
  });
}

const List<AppTemplate> templateGallery = [
  AppTemplate(
    id: 'todo',
    name: 'Todo List',
    description: 'Full CRUD: add, filter, complete, delete — with a live open count.',
    icon: 'checklist_outlined',
    category: TemplateCategory.productivity,
    prompt:
        'A todo list app with an input field and Add button, a filter row '
        '(all, active, done), a list of todo items where each has a checkbox '
        'and a delete button, an open count, and an empty state. Include 3 sample todos.',
    appBuilder: _buildTodo,
  ),
  AppTemplate(
    id: 'expenses',
    name: 'Expense Tracker',
    description: 'Add expenses from a form; the total is a fold, never authored.',
    icon: 'receipt_long_outlined',
    category: TemplateCategory.business,
    prompt:
        'An expense tracker with a total at the top, a list of expenses with '
        'name, amount, and delete button per row, and an add form with a name '
        'field, an amount field, and an Add button. Include 3 sample expenses.',
    appBuilder: _buildExpenses,
  ),
  AppTemplate(
    id: 'store',
    name: 'Product Store',
    description: 'Two screens: a shop grid and a cart with a derived total.',
    icon: 'storefront_outlined',
    category: TemplateCategory.commerce,
    prompt:
        'An e-commerce app with a product grid (3 columns, 6 products, add-to-cart '
        'buttons), a cart badge in the header, and a cart screen listing chosen '
        'items with remove buttons and a total.',
    appBuilder: _buildStore,
  ),
  AppTemplate(
    id: 'chat',
    name: 'Messaging',
    description: 'A thread that grows: send appends a bound row.',
    icon: 'chat_outlined',
    category: TemplateCategory.social,
    prompt:
        'A chat app with a contact header, a message list showing author and text '
        'per message, and an input row with a Send button. Include 3 sample messages.',
    appBuilder: _buildChat,
  ),
  AppTemplate(
    id: 'dashboard',
    name: 'Analytics Dashboard',
    description: 'Stat cards and activity feed, all bound to one document.',
    icon: 'dashboard_outlined',
    category: TemplateCategory.business,
    prompt:
        'An analytics dashboard with a headline, a row of stat cards from data, '
        'and a recent-activity list. Include 3 metrics and 4 activity items.',
    appBuilder: _buildDashboard,
  ),
  AppTemplate(
    id: 'settings',
    name: 'Settings',
    description: 'Grouped preferences with toggles that flip real state.',
    icon: 'settings_outlined',
    category: TemplateCategory.lifestyle,
    prompt:
        'A settings page with a header and a preferences group containing a dark '
        'mode toggle and a notifications toggle, each showing its current value.',
    appBuilder: _buildSettings,
  ),
  AppTemplate(
    id: 'blog',
    name: 'Blog',
    description: 'Post cards rendered from a list — data, not markup.',
    icon: 'article_outlined',
    category: TemplateCategory.lifestyle,
    prompt:
        'A blog homepage with a site header and a list of post cards, each with '
        'a title and excerpt. Include 3 sample posts.',
    appBuilder: _buildBlog,
  ),
  AppTemplate(
    id: 'portfolio',
    name: 'Portfolio',
    description: 'A personal page with a projects grid.',
    icon: 'person_outlined',
    category: TemplateCategory.lifestyle,
    prompt:
        'A personal portfolio with a header (name, role, bio) and a projects '
        'grid (2 columns) where each card has a name and blurb. Include 4 projects.',
    appBuilder: _buildPortfolio,
  ),
  AppTemplate(
    id: 'reading-list',
    name: 'Reading List',
    description: 'An editorial grid of book cards.',
    icon: 'menu_book_outlined',
    category: TemplateCategory.lifestyle,
    prompt:
        'An editorial reading list with a header and a responsive grid of book '
        'cards (title, author, tag). Include 6 real design books.',
    appBuilder: _buildReadingList,
  ),
  AppTemplate(
    id: 'landing',
    name: 'Landing Page',
    description: 'Hero section, features grid, testimonials, and CTA.',
    icon: 'rocket_launch_outlined',
    category: TemplateCategory.business,
    prompt:
        'A landing page for a SaaS product with a hero section (headline, '
        'subheadline, and a Get Started button), a 3-column features grid, '
        'a testimonials section with 3 quotes, and a footer.',
    appBuilder: _buildLandingPage,
  ),
  AppTemplate(
    id: 'product-catalog',
    name: 'Product Catalog',
    description: 'An editorial product catalog with a category bar.',
    icon: 'shopping_bag_outlined',
    category: TemplateCategory.commerce,
    prompt:
        'An editorial product catalog with a hero, a category bar, and a '
        'responsive grid of product cards (name, price). Include 6 real products.',
    appBuilder: _buildProductCatalog,
  ),
];
