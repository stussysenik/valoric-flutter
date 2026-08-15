import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:valoric/src/ir/parse.dart';
import 'package:valoric/src/ir/ir.dart';

Map<String, dynamic> nd(String id, String k, Map<String, dynamic> extra) =>
    {'id': id, 'k': k, ...extra};
List<Map<String, dynamic>> pos(List<Map<String, dynamic>> kids) {
  final p = Ir.spread(kids.length);
  return [for (var i = 0; i < kids.length; i++) {...kids[i], 'pos': p[i]}];
}
Map<String, dynamic> strCell(String id, String init) =>
    {'id': id, 'ty': 'str', 'init': init};
Map<String, dynamic> boolCell(String id, bool init) =>
    {'id': id, 'ty': 'bool', 'init': init};
Map<String, dynamic> intCell(String id, int init) =>
    {'id': id, 'ty': 'int', 'init': init};
Map<String, dynamic> listCell(String id, List<Map<String, dynamic>> fields,
    List<Map<String, dynamic>> rows) {
  final recTy = {'t': 'rec', 'fields': fields};
  return {
    'id': id,
    'ty': {'t': 'list', 'of': recTy},
    'init': {
      't': 'list',
      'of': recTy,
      'items': [
        for (final r in rows)
          {'t': 'rec', 'fields': [for (final f in fields) {'k': f['name'], 'v': r[f['name']]!}]},
      ],
    },
  };
}
Map<String, dynamic> doc(List<Map<String, dynamic>> cells,
        List<Map<String, dynamic>> edges, Map<String, dynamic> root) =>
    {'v': 0, 'cells': cells, 'edges': edges, 'root': root};

// --- Example A: Landing (hero + features grid + CTA) ---
final _featF = [
  {'name': 'key', 'ty': 'str'},
  {'name': 'title', 'ty': 'str'},
  {'name': 'body', 'ty': 'str'},
];
final _featR = [
  {'key': 'f1', 'title': 'Fast', 'body': 'Build interfaces in seconds, not hours.'},
  {'key': 'f2', 'title': 'Honest', 'body': 'Empty, loading, and error states are first-class citizens.'},
  {'key': 'f3', 'title': 'Yours', 'body': 'Every document is plain data you can read and own forever.'},
];
final exA = doc(
  [boolCell('cta-flag', false), listCell('features', _featF, _featR)],
  [
    {'src': '.title', 'dst': 'feat-t', 'fn': 'id-str', 'slot': 'text'},
    {'src': '.body', 'dst': 'feat-b', 'fn': 'id-str', 'slot': 'text'},
  ],
  nd('app', 'stack', {
    'dir': 'v', 'gap': 'between-sections',
    'kids': pos([
      nd('hero', 'stack', {'dir': 'v', 'gap': 'between-groups', 'style': {'align': 'center', 'pad': 'open'},
        'kids': pos([
          nd('h1', 'text', {'content': 'Build interfaces with a sentence.', 'style': {'align': 'center', 'step': '7', 'weight': 'bold', 'track': 'snug'}}),
          nd('h2', 'text', {'content': 'Describe the app you want. Valoric generates a live, working interface.', 'style': {'align': 'center', 'fg': 'ink-soft', 'step': '1', 'measure': 'wide'}}),
          nd('cta', 'button', {'label': 'Get Started', 'act': {'a': 'toggle', 'cell': 'cta-flag'}, 'style': {'bg': 'blue-mid', 'pad': 'open', 'radius': 'full'}}),
        ])}),
      nd('feat-h', 'text', {'content': 'Why Valoric?', 'style': {'step': '4', 'weight': 'medium', 'align': 'center'}}),
      nd('feat-list', 'each', {'src': 'features', 'kids': pos([
        nd('card', 'stack', {'dir': 'v', 'gap': 'within-group', 'style': {'bg': 'paper-mid', 'pad': 'comfy', 'radius': 'l', 'border': {'w': 'hair'}, 'shadow': 'soft'},
          'kids': pos([
            nd('feat-t', 'text', {'content': '', 'style': {'weight': 'bold', 'step': '2'}}),
            nd('feat-b', 'text', {'content': '', 'style': {'fg': 'ink-soft', 'step': '0'}}),
          ])})]),
      }),
    ]),
  }),
);

// --- Example B: Dashboard (KPI grid + activity list + edges) ---
final _kpiF = [{'name':'key','ty':'str'},{'name':'label','ty':'str'},{'name':'value','ty':'str'}];
final _kpiR = [
  {'key':'k1','label':'Active Users','value':'24,800'},
  {'key':'k2','label':'Revenue','value':'\$1.2M'},
  {'key':'k3','label':'Churn','value':'2.1%'},
];
final _actF = [{'name':'key','ty':'str'},{'name':'user','ty':'str'},{'name':'action','ty':'str'}];
final _actR = [
  {'key':'a1','user':'Sarah Chen','action':'Deployed v2.4 to production'},
  {'key':'a2','user':'Marcus Rivera','action':'Closed deal with Meridian Labs'},
  {'key':'a3','user':'Aisha Patel','action':'Merged pull request #847'},
];
final exB = doc(
  [listCell('kpis',_kpiF,_kpiR), listCell('activity',_actF,_actR), boolCell('flag',false)],
  [
    {'src':'.label','dst':'kpi-label','fn':'id-str','slot':'text'},
    {'src':'.value','dst':'kpi-value','fn':'id-str','slot':'text'},
    {'src':'.user','dst':'act-user','fn':'id-str','slot':'text'},
    {'src':'.action','dst':'act-action','fn':'id-str','slot':'text'},
  ],
  nd('app','stack',{'dir':'v','gap':'between-groups','kids':pos([
    nd('header','stack',{'dir':'h','gap':'between-groups','kids':pos([
      nd('t','text',{'content':'Analytics Dashboard','style':{'step':'5','weight':'bold','track':'snug'}}),
      nd('refresh','button',{'label':'Refresh','act':{'a':'toggle','cell':'flag'},'style':{'bg':'blue-mid','pad':'comfy','radius':'full'}}),
    ])}),
    nd('kpi-grid','grid',{'cols':'3','gap':'between-groups','kids':pos([
      nd('kpi','each',{'src':'kpis','kids':pos([
        nd('card','stack',{'dir':'v','gap':'micro','style':{'bg':'paper-mid','pad':'comfy','radius':'l','border':{'w':'hair'},'shadow':'soft'},'kids':pos([
          nd('kpi-label','text',{'content':'','style':{'fg':'ink-soft','step':'0','weight':'medium'}}),
          nd('kpi-value','text',{'content':'','style':{'step':'4','weight':'bold'}}),
        ])})]),
      }),
    ])}),
    nd('activity','stack',{'dir':'v','gap':'within-group','style':{'bg':'paper-mid','pad':'comfy','radius':'l','border':{'w':'hair'},'shadow':'soft'},'kids':pos([
      nd('ah','text',{'content':'Recent Activity','style':{'weight':'medium','step':'2'}}),
      nd('list','each',{'src':'activity','kids':pos([
        nd('row','stack',{'dir':'h','gap':'between-groups','kids':pos([
          nd('act-user','text',{'content':'','style':{'weight':'medium','step':'0'}}),
          nd('act-action','text',{'content':'','style':{'fg':'ink-soft','step':'0'}}),
        ])})]),
      }),
    ])}),
  ])}),
);

// --- Example C: Form (inputs bound to cells + submit action) ---
final exC = doc(
  [strCell('name',''), strCell('email',''), boolCell('sent',false)],
  [],
  nd('app','stack',{'dir':'v','gap':'between-groups','style':{'pad':'open'},'kids':pos([
    nd('h','text',{'content':'Contact Us','style':{'step':'5','weight':'bold'}}),
    nd('sub','text',{'content':'We reply within one business day.','style':{'fg':'ink-soft','step':'0'}}),
    nd('name-input','input',{'cell':'name','placeholder':'Your name'}),
    nd('email-input','input',{'cell':'email','placeholder':'you@example.com'}),
    nd('submit','button',{'label':'Send Message','act':{'a':'set','cell':'sent','to':true},'style':{'bg':'blue-mid','pad':'comfy','radius':'full'}}),
  ])}),
);

// --- Example D: Multi-screen (router) ---
final exD = doc(
  [strCell('view','home')],
  [],
  nd('app','stack',{'dir':'v','gap':'between-sections','kids':pos([
    nd('nav','stack',{'dir':'h','gap':'between-groups','style':{'bg':'paper-deep','pad':'comfy','border':{'w':'hair'}},'kids':pos([
      nd('brand','text',{'content':'Acme','style':{'weight':'bold','step':'2'}}),
      nd('links','stack',{'dir':'h','gap':'between-groups','kids':pos([
        nd('t-home','button',{'label':'Home','act':{'a':'set','cell':'view','to':'home'},'style':{'bg':'blue-mid','pad':'comfy','radius':'full'}}),
        nd('t-about','button',{'label':'About','act':{'a':'set','cell':'view','to':'about'},'style':{'border':{'w':'thin'},'pad':'comfy','radius':'full'}}),
      ])}),
    ])}),
    nd('body','screen',{'at':'view','kids':pos([
      nd('home','stack',{'dir':'v','gap':'between-groups','style':{'align':'center','pad':'open'},'kids':pos([
        nd('home-h1','text',{'content':'Welcome to Acme','style':{'step':'7','weight':'bold','align':'center'}}),
        nd('home-p','text',{'content':'Describe the app you want and Acme builds it live.','style':{'fg':'ink-soft','step':'1','align':'center'}}),
      ])}),
      nd('about','stack',{'dir':'v','gap':'between-groups','style':{'align':'center','pad':'open'},'kids':pos([
        nd('about-h1','text',{'content':'About Us','style':{'step':'7','weight':'bold','align':'center'}}),
        nd('about-p','text',{'content':'Acme is a small team building honest software.','style':{'fg':'ink-soft','step':'1','align':'center'}}),
      ])}),
    ])}),
  ])}),
);

void main() {
  void check(String label, Map<String, dynamic> ex) {
    final s = jsonEncode(ex);
    final p = parseApp(s);
    if (p is PRefusal) print('REFUSED $label: ${p.refusal.render()}');
    expect(p, isA<PApp>(), reason: '$label: ${p is PRefusal ? p.refusal.render() : ''}');
    print('${label}_START\n$s\n${label}_END');
  }
  test('all examples parse to PApp', () {
    check('EX_A', exA);
    check('EX_B', exB);
    check('EX_C', exC);
    check('EX_D', exD);
  });

  test('dump JSON', () {
    for (final e in [exA, exB, exC, exD]) {
      // ignore: avoid_print
      print('JSON:${jsonEncode(e)}');
    }
  });
}
