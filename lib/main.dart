import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

final money = NumberFormat.currency(
  locale: 'es_HN',
  symbol: 'L. ',
  decimalDigits: 2,
);
const green = Color(0xFF126B5B);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DB.i.open();
  runApp(const App());
}

class DB {
  DB._();
  static final DB i = DB._();
  late Database db;

  Future<void> open() async {
    final dir = await getDatabasesPath();
    db = await openDatabase(
      p.join(dir, 'personalizaciones0313.db'),
      version: 2,
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE materials(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          unit TEXT NOT NULL,
          cost REAL NOT NULL
        )''');
        await d.execute('''CREATE TABLE quotes(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT, product TEXT, category TEXT, materials REAL,
          machineHours REAL, machineRate REAL, laborMinutes REAL,
          laborRate REAL, packaging REAL, design REAL, other REAL,
          margin REAL, total REAL, sale REAL, profit REAL
        )''');
        await d.execute('''CREATE TABLE quote_items(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          quoteId INTEGER NOT NULL,
          materialId INTEGER,
          materialName TEXT NOT NULL,
          unit TEXT NOT NULL,
          unitCost REAL NOT NULL,
          quantity REAL NOT NULL,
          total REAL NOT NULL
        )''');
        await _seedMaterials(d);
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute('''CREATE TABLE IF NOT EXISTS quote_items(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            quoteId INTEGER NOT NULL,
            materialId INTEGER,
            materialName TEXT NOT NULL,
            unit TEXT NOT NULL,
            unitCost REAL NOT NULL,
            quantity REAL NOT NULL,
            total REAL NOT NULL
          )''');
        }
      },
    );
  }

  static Future<void> _seedMaterials(DatabaseExecutor d) async {
    final count = Sqflite.firstIntValue(
          await d.rawQuery('SELECT COUNT(*) FROM materials'),
        ) ??
        0;
    if (count == 0) {
      for (final m in [
        ['PLA', 'kg', 850.0],
        ['PETG', 'kg', 950.0],
        ['ABS', 'kg', 1000.0],
        ['PLA SILK', 'kg', 950.0],
        ['ASA', 'kg', 1300.0],
      ]) {
        await d.insert('materials', {
          'name': m[0],
          'unit': m[1],
          'cost': m[2],
        });
      }
    }
  }

  Future<List<Map<String, Object?>>> materials() =>
      db.query('materials', orderBy: 'name COLLATE NOCASE');

  Future<List<Map<String, Object?>>> quotes() =>
      db.query('quotes', orderBy: 'id DESC');

  Future<List<Map<String, Object?>>> quoteItems(int quoteId) => db.query(
        'quote_items',
        where: 'quoteId = ?',
        whereArgs: [quoteId],
      );
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '0313 Personalizaciones',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF3F7F5),
        ),
        home: const MainPage(),
      );
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int tab = 0;

  void refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final pages = [
      const Home(),
      Materials(onChange: refresh),
      Quote(onSave: refresh),
      const History(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '0313 PERSONALIZACIONES',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFE7F2EF),
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            label: 'Materiales',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            label: 'Cotizar',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Historial',
          ),
        ],
      ),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: DB.i.quotes(),
        builder: (context, snapshot) {
          final rows = snapshot.data ?? [];
          final profit = rows.fold<double>(
            0,
            (sum, row) => sum + (row['profit'] as num).toDouble(),
          );
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: green,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'COSTOS Y GANANCIAS',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      '${rows.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Cotizaciones guardadas',
                      style: TextStyle(color: Colors.white),
                    ),
                    Text(
                      'Ganancia potencial: ${money.format(profit)}',
                      style: const TextStyle(color: Colors.white, fontSize: 17),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Productos que podrás cotizar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
              ),
              const SizedBox(height: 8),
              const Text(
                'Impresión 3D, camisetas sublimadas, camisas estampadas, llaveros, tazas, reconocimientos, grabado y corte láser, gorras, lápices, cajas, agendas, termos, vasos y otros.',
              ),
            ],
          );
        },
      );
}

class Materials extends StatefulWidget {
  final VoidCallback onChange;
  const Materials({super.key, required this.onChange});
  @override
  State<Materials> createState() => _MaterialsState();
}

class _MaterialsState extends State<Materials> {
  final name = TextEditingController();
  final unit = TextEditingController(text: 'unidad');
  final cost = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    unit.dispose();
    cost.dispose();
    super.dispose();
  }

  double parse(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.')) ?? 0;

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: DB.i.materials(),
        builder: (context, snapshot) {
          final rows = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Materiales e insumos',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Registra aquí cada insumo una sola vez. No se lleva control de existencias.',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Nombre del material',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: unit,
                      decoration: const InputDecoration(
                        labelText: 'Unidad (kg, g, m, hoja, pieza)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: cost,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Precio por unidad L.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () async {
                  final value = parse(cost.text);
                  if (name.text.trim().isEmpty ||
                      unit.text.trim().isEmpty ||
                      value <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Completa nombre, unidad y precio.'),
                      ),
                    );
                    return;
                  }
                  await DB.i.db.insert('materials', {
                    'name': name.text.trim(),
                    'unit': unit.text.trim(),
                    'cost': value,
                  });
                  name.clear();
                  cost.clear();
                  widget.onChange();
                  setState(() {});
                },
                icon: const Icon(Icons.add),
                label: const Text('Guardar material'),
              ),
              const Divider(height: 28),
              const Text(
                'Insumos registrados',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              if (rows.isEmpty) const Text('Todavía no has registrado insumos.'),
              for (final material in rows)
                Card(
                  child: ListTile(
                    title: Text('${material['name']}'),
                    subtitle: Text('Precio por ${material['unit']}'),
                    trailing: Text(
                      money.format((material['cost'] as num).toDouble()),
                      style: const TextStyle(
                        color: green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

class _ChosenMaterial {
  final Map<String, Object?> material;
  final TextEditingController quantity = TextEditingController(text: '1');
  _ChosenMaterial(this.material);
  double get qty => double.tryParse(
        quantity.text.trim().replaceAll(',', '.'),
      ) ??
      0;
  double get unitCost => (material['cost'] as num).toDouble();
  double get total => qty * unitCost;
  void dispose() => quantity.dispose();
}

class Quote extends StatefulWidget {
  final VoidCallback onSave;
  const Quote({super.key, required this.onSave});
  @override
  State<Quote> createState() => _QuoteState();
}

class _QuoteState extends State<Quote> {
  final name = TextEditingController();
  final hours = TextEditingController(text: '0');
  final machineRate = TextEditingController(text: '15');
  final minutes = TextEditingController(text: '0');
  final laborRate = TextEditingController(text: '0');
  final packaging = TextEditingController(text: '0');
  final design = TextEditingController(text: '0');
  final other = TextEditingController(text: '0');
  final margin = TextEditingController(text: '30');
  String category = 'Impresión 3D';
  int? selectedMaterialId;
  List<_ChosenMaterial> chosen = [];
  final categories = const [
    'Impresión 3D',
    'Camisetas sublimadas',
    'Camisas estampadas',
    'Llaveros',
    'Tazas',
    'Reconocimientos',
    'Grabado y corte láser',
    'Gorras',
    'Lápiz sublimado',
    'Lápiz grabado',
    'Cajas grabadas con termo y agenda',
    'Agenda grabada',
    'Termo grabado',
    'Termo sublimado',
    'Vasos',
    'Otro',
  ];

  double val(TextEditingController controller) =>
      double.tryParse(controller.text.trim().replaceAll(',', '.')) ?? 0;
  double get materialTotal => chosen.fold(0, (sum, item) => sum + item.total);
  double get machineTotal => val(hours) * val(machineRate);
  double get laborTotal => val(minutes) / 60 * val(laborRate);
  double get total => materialTotal +
      machineTotal +
      laborTotal +
      val(packaging) +
      val(design) +
      val(other);
  double get sale => total * (1 + val(margin) / 100);

  @override
  void dispose() {
    name.dispose();
    hours.dispose();
    machineRate.dispose();
    minutes.dispose();
    laborRate.dispose();
    packaging.dispose();
    design.dispose();
    other.dispose();
    margin.dispose();
    for (final item in chosen) {
      item.dispose();
    }
    super.dispose();
  }

  Widget field(String label, TextEditingController controller, String unit) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: label,
            suffixText: unit,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  Widget result(String label, double amount, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            Text(
              money.format(amount),
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: bold ? green : null,
              ),
            ),
          ],
        ),
      );

  Future<void> addMaterial(List<Map<String, Object?>> materials) async {
    if (selectedMaterialId == null) return;
    final material = materials.firstWhere(
      (m) => m['id'] == selectedMaterialId,
    );
    if (chosen.any((item) => item.material['id'] == selectedMaterialId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ese insumo ya está agregado.')),
      );
      return;
    }
    setState(() {
      chosen.add(_ChosenMaterial(material));
      selectedMaterialId = null;
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: DB.i.materials(),
        builder: (context, snapshot) {
          final materials = snapshot.data ?? [];
          final available = materials
              .where((m) => !chosen.any((x) => x.material['id'] == m['id']))
              .toList();
          if (selectedMaterialId != null &&
              !available.any((m) => m['id'] == selectedMaterialId)) {
            selectedMaterialId = null;
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Nueva cotización',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Nombre del producto',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                ),
                items: categories
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => setState(() => category = v ?? category),
              ),
              const SizedBox(height: 16),
              const Text(
                'Materiales e insumos',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const Text(
                'Selecciona los insumos guardados e indica la cantidad utilizada. El costo se calcula automáticamente.',
              ),
              const SizedBox(height: 8),
              if (materials.isEmpty)
                const Text('Primero registra materiales en la sección Materiales.'),
              if (materials.isNotEmpty)
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: selectedMaterialId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Elegir insumo',
                          border: OutlineInputBorder(),
                        ),
                        items: available
                            .map(
                              (m) => DropdownMenuItem<int>(
                                value: m['id'] as int,
                                child: Text(
                                  '${m['name']} · ${money.format((m['cost'] as num).toDouble())}/${m['unit']}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => selectedMaterialId = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: selectedMaterialId == null
                          ? null
                          : () => addMaterial(materials),
                      icon: const Icon(Icons.add),
                      tooltip: 'Agregar insumo',
                    ),
                  ],
                ),
              for (final item in chosen)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.material['name']} (${item.material['unit']})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  chosen.remove(item);
                                  item.dispose();
                                });
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: item.quantity,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText:
                                      'Cantidad (${item.material['unit']})',
                                  border: const OutlineInputBorder(),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Costo: ${money.format(item.total)}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: green,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Precio por ${item.material['unit']}: ${money.format(item.unitCost)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              result('Subtotal de materiales', materialTotal, bold: true),
              const SizedBox(height: 12),
              const Text(
                'Máquina',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              Row(
                children: [
                  Expanded(child: field('Horas de máquina', hours, 'h')),
                  const SizedBox(width: 8),
                  Expanded(child: field('Costo por hora', machineRate, 'L.')),
                ],
              ),
              const Text(
                'Mano de obra',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              Row(
                children: [
                  Expanded(child: field('Minutos trabajados', minutes, 'min')),
                  const SizedBox(width: 8),
                  Expanded(child: field('Costo por hora', laborRate, 'L.')),
                ],
              ),
              const Text(
                'Otros gastos',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              Row(
                children: [
                  Expanded(child: field('Empaque', packaging, 'L.')),
                  const SizedBox(width: 8),
                  Expanded(child: field('Diseño', design, 'L.')),
                ],
              ),
              field('Otros gastos', other, 'L.'),
              const Text(
                'Ganancia',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              field('Margen de ganancia', margin, '%'),
              Card(
                color: const Color(0xFFE3F0EB),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      result('Materiales', materialTotal),
                      result('Máquina', machineTotal),
                      result('Mano de obra', laborTotal),
                      result(
                        'Otros gastos',
                        val(packaging) + val(design) + val(other),
                      ),
                      const Divider(),
                      result('COSTO TOTAL', total, bold: true),
                      result('PRECIO DE VENTA', sale, bold: true),
                      result('GANANCIA', sale - total, bold: true),
                    ],
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () async {
                  if (name.text.trim().isEmpty || total <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Escribe el producto y agrega costos.'),
                      ),
                    );
                    return;
                  }
                  if (chosen.any((item) => item.qty <= 0)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Revisa las cantidades de los insumos.'),
                      ),
                    );
                    return;
                  }
                  final quoteId = await DB.i.db.insert('quotes', {
                    'date': DateTime.now().toIso8601String(),
                    'product': name.text.trim(),
                    'category': category,
                    'materials': materialTotal,
                    'machineHours': val(hours),
                    'machineRate': val(machineRate),
                    'laborMinutes': val(minutes),
                    'laborRate': val(laborRate),
                    'packaging': val(packaging),
                    'design': val(design),
                    'other': val(other),
                    'margin': val(margin),
                    'total': total,
                    'sale': sale,
                    'profit': sale - total,
                  });
                  for (final item in chosen) {
                    await DB.i.db.insert('quote_items', {
                      'quoteId': quoteId,
                      'materialId': item.material['id'],
                      'materialName': item.material['name'],
                      'unit': item.material['unit'],
                      'unitCost': item.unitCost,
                      'quantity': item.qty,
                      'total': item.total,
                    });
                  }
                  widget.onSave();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cotización guardada.')),
                  );
                  setState(() {
                    name.clear();
                    for (final item in chosen) {
                      item.dispose();
                    }
                    chosen = [];
                    hours.text = '0';
                    minutes.text = '0';
                    laborRate.text = '0';
                    packaging.text = '0';
                    design.text = '0';
                    other.text = '0';
                    margin.text = '30';
                  });
                },
                icon: const Icon(Icons.save),
                label: const Text('Guardar cotización'),
              ),
            ],
          );
        },
      );
}

class History extends StatelessWidget {
  const History({super.key});

  Future<void> backup() async {
    final materials = await DB.i.materials();
    final quotes = await DB.i.quotes();
    final items = await DB.i.db.query('quote_items');
    final file = File(
      p.join(
        (await getTemporaryDirectory()).path,
        'respaldo_0313_personalizaciones.json',
      ),
    );
    await file.writeAsString(
      jsonEncode({'materials': materials, 'quotes': quotes, 'quote_items': items}),
    );
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Respaldo 0313 Personalizaciones',
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: DB.i.quotes(),
        builder: (context, snapshot) {
          final rows = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Historial',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: backup,
                    icon: const Icon(Icons.backup),
                    tooltip: 'Crear respaldo',
                  ),
                ],
              ),
              const Text('Exporta un respaldo de tus cotizaciones y materiales.'),
              for (final quote in rows)
                Card(
                  child: ExpansionTile(
                    title: Text(
                      '${quote['product']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${quote['category']}\nCosto: ${money.format((quote['total'] as num).toDouble())} • Ganancia: ${money.format((quote['profit'] as num).toDouble())}',
                    ),
                    children: [
                      FutureBuilder(
                        future: DB.i.quoteItems(quote['id'] as int),
                        builder: (context, itemSnapshot) {
                          final items = itemSnapshot.data ?? [];
                          if (items.isEmpty) {
                            return const ListTile(
                              title: Text('Sin detalle de insumos guardado.'),
                            );
                          }
                          return Column(
                            children: [
                              for (final item in items)
                                ListTile(
                                  dense: true,
                                  title: Text('${item['materialName']}'),
                                  subtitle: Text(
                                    '${item['quantity']} ${item['unit']} × ${money.format((item['unitCost'] as num).toDouble())}',
                                  ),
                                  trailing: Text(
                                    money.format((item['total'] as num).toDouble()),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      ListTile(
                        title: const Text('Precio de venta'),
                        trailing: Text(
                          money.format((quote['sale'] as num).toDouble()),
                          style: const TextStyle(
                            color: green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}
