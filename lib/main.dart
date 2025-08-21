import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:csv/csv.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DmariaApp());
}

class DmariaApp extends StatelessWidget {
  const DmariaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "D'Maria Spa",
      theme: ThemeData(
        colorSchemeSeed: Colors.pink,
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset('assets/logo.png', width: 160, height: 160, fit: BoxFit.contain),
            ),
            const SizedBox(height: 20),
            const Text("D'Maria Spa",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text("Prototipo inicial", style: TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  final pages = const [
    ClientsPage(),
    ServicesPage(),
    ExportPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("D'Maria Spa"),
        centerTitle: true,
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people_alt_outlined), label: "Clientes"),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: "Servicios"),
          NavigationDestination(icon: Icon(Icons.send_outlined), label: "Exportar"),
        ],
      ),
    );
  }
}

class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key});

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
  List<Map<String, dynamic>> clients = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await AppDb.instance.database;
    final data = await db.query('clients', orderBy: 'name COLLATE NOCASE');
    setState(() { clients = data; });
  }

  Future<void> _addClient() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const ClientDialog(),
    );
    if (result != null) {
      final db = await AppDb.instance.database;
      await db.insert('clients', result);
      await _load();
    }
  }

  Future<void> _editClient(Map<String, dynamic> client) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ClientDialog(initial: client),
    );
    if (result != null) {
      final db = await AppDb.instance.database;
      await db.update('clients', result, where: 'id = ?', whereArgs: [client['id']]);
      await _load();
    }
  }

  Future<void> _deleteClient(int id) async {
    final db = await AppDb.instance.database;
    await db.delete('clients', where: 'id = ?', whereArgs: [id]);
    await db.delete('services', where: 'client_id = ?', whereArgs: [id]);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addClient,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo cliente'),
      ),
      body: ListView.builder(
        itemCount: clients.length,
        itemBuilder: (context, i) {
          final c = clients[i];
          return ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(c['name'] ?? ''),
            subtitle: Text((c['phone'] ?? '') + (c['email'] != null && c['email'].toString().isNotEmpty ? ' · ${c['email']}' : '')),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editClient(c)),
              IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteClient(c['id'])),
            ]),
          );
        },
      ),
    );
  }
}

class ClientDialog extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const ClientDialog({super.key, this.initial});

  @override
  State<ClientDialog> createState() => _ClientDialogState();
}

class _ClientDialogState extends State<ClientDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  DateTime? _birthday;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _nameCtrl.text = widget.initial!['name'] ?? '';
      _phoneCtrl.text = widget.initial!['phone'] ?? '';
      _emailCtrl.text = widget.initial!['email'] ?? '';
      final b = widget.initial!['birthday'];
      if (b != null && b.toString().isNotEmpty) {
        _birthday = DateTime.tryParse(b);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Nuevo cliente' : 'Editar cliente'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el nombre' : null,
              ),
              TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(labelText: 'Teléfono (WhatsApp)'),
                keyboardType: TextInputType.phone,
              ),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(labelText: 'Correo (opcional)'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(_birthday == null ? 'Cumpleaños: —' : 'Cumpleaños: ${_birthday!.toLocal().toString().split(' ')[0]}')),
                  TextButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(now.year + 1),
                        initialDate: _birthday ?? DateTime(now.year - 20),
                      );
                      if (picked != null) {
                        setState(() => _birthday = picked);
                      }
                    },
                    icon: const Icon(Icons.cake_outlined),
                    label: const Text('Elegir'),
                  )
                ],
              )
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, {
                'name': _nameCtrl.text.trim(),
                'phone': _phoneCtrl.text.trim(),
                'email': _emailCtrl.text.trim(),
                'birthday': _birthday?.toIso8601String() ?? '',
                if (widget.initial?['id'] != null) 'id': widget.initial!['id'],
              });
            }
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> services = [];
  int? selectedClientId;

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  Future<void> _loadClients() async {
    final db = await AppDb.instance.database;
    final data = await db.query('clients', orderBy: 'name COLLATE NOCASE');
    setState(() { clients = data; });
  }

  Future<void> _loadServices() async {
    if (selectedClientId == null) return;
    final db = await AppDb.instance.database;
    final data = await db.query('services', where: 'client_id = ?', whereArgs: [selectedClientId], orderBy: 'date DESC, id DESC');
    setState(() { services = data; });
  }

  Future<void> _addService() async {
    if (selectedClientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona un cliente primero')));
      return;
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const ServiceDialog(),
    );
    if (result != null) {
      final db = await AppDb.instance.database;
      result['client_id'] = selectedClientId;
      await db.insert('services', result);
      await _loadServices();
    }
  }

  Future<void> _deleteService(int id) async {
    final db = await AppDb.instance.database;
    await db.delete('services', where: 'id = ?', whereArgs: [id]);
    await _loadServices();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<int>(
            value: selectedClientId,
            items: clients.map((c) => DropdownMenuItem<int>(
              value: c['id'] as int,
              child: Text(c['name'] ?? ''),
            )).toList(),
            onChanged: (v) async {
              setState(() { selectedClientId = v; });
              await _loadServices();
            },
            decoration: const InputDecoration(
              labelText: 'Cliente',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(onPressed: _addService, icon: const Icon(Icons.add), label: const Text('Agregar servicio')),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: services.length,
              itemBuilder: (context, i) {
                final s = services[i];
                return Card(
                  child: ListTile(
                    title: Text(s['type'] ?? ''),
                    subtitle: Text('${s['date'] ?? ''}${(s['notes'] != null && s['notes'].toString().isNotEmpty) ? ' · ${s['notes']}' : ''}'),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteService(s['id'])),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

class ServiceDialog extends StatefulWidget {
  const ServiceDialog({super.key});

  @override
  State<ServiceDialog> createState() => _ServiceDialogState();
}

class _ServiceDialogState extends State<ServiceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _typeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo servicio'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _typeCtrl,
                decoration: const InputDecoration(labelText: 'Tipo de servicio (p. ej. Masaje relajante)'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el tipo de servicio' : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text('Fecha: ${_date.toLocal().toString().split(" ")[0]}')),
                  TextButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(DateTime.now().year + 1),
                        initialDate: _date,
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    icon: const Icon(Icons.event_outlined),
                    label: const Text('Elegir'),
                  )
                ],
              ),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Notas (opcional)'),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, {
                'type': _typeCtrl.text.trim(),
                'date': _date.toIso8601String().split('T').first,
                'notes': _notesCtrl.text.trim(),
              });
            }
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class ExportPage extends StatefulWidget {
  const ExportPage({super.key});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  List<String> serviceTypes = [];
  String? selectedType;

  @override
  void initState() {
    super.initState();
    _loadTypes();
  }

  Future<void> _loadTypes() async {
    final db = await AppDb.instance.database;
    final data = await db.rawQuery('SELECT DISTINCT type FROM services WHERE type IS NOT NULL AND type != "" ORDER BY type COLLATE NOCASE');
    setState(() { serviceTypes = data.map((e) => e['type'] as String).toList(); });
  }

  Future<void> _export(bool asCsv) async {
    if (selectedType == null || selectedType!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Elige un tipo de servicio para exportar')));
      return;
    }
    final db = await AppDb.instance.database;
    final rows = await db.rawQuery(
      'SELECT c.name, c.phone, c.email, MAX(s.date) as last_date FROM clients c JOIN services s ON s.client_id = c.id WHERE s.type = ? GROUP BY c.id ORDER BY c.name COLLATE NOCASE',
      [selectedType],
    );

    final now = DateTime.now();
    final dir = await getTemporaryDirectory();
    final filename = 'export_${selectedType!.replaceAll(" ", "_").toLowerCase()}_${now.millisecondsSinceEpoch}.${asCsv ? "csv" : "txt"}';
    final file = File(p.join(dir.path, filename));

    if (asCsv) {
      final csvData = [
        ['Nombre', 'Telefono', 'Email', 'Ultima_Fecha'],
        ...rows.map((e) => [e['name'] ?? '', e['phone'] ?? '', e['email'] ?? '', e['last_date'] ?? ''])
      ];
      final csv = const ListToCsvConverter().convert(csvData);
      await file.writeAsString(csv);
    } else {
      final header = 'Nombre | Telefono | Email | Ultima_Fecha\n';
      final lines = rows.map((e) => '${e['name'] ?? ''} | ${e['phone'] ?? ''} | ${e['email'] ?? ''} | ${e['last_date'] ?? ''}').join('\n');
      await file.writeAsString(header + lines);
    }

    await Share.shareXFiles([XFile(file.path)], text: "Lista de clientes para '$selectedType' - D'Maria Spa");
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Exportar por tipo de servicio', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: selectedType,
            items: serviceTypes.map((t) => DropdownMenuItem<String>(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => selectedType = v),
            decoration: const InputDecoration(labelText: 'Tipo de servicio', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(onPressed: () => _export(true), icon: const Icon(Icons.table_view_outlined), label: const Text('Exportar CSV')),
              const SizedBox(width: 12),
              OutlinedButton.icon(onPressed: () => _export(false), icon: const Icon(Icons.description_outlined), label: const Text('Exportar TXT')),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Consejo: Usa WhatsApp Business para listas de difusión y evita envíos masivos automáticos que puedan bloquear tu número.'),
        ],
      ),
    );
  }
}

class AppDb {
  AppDb._();
  static final instance = AppDb._();

  Database? _db;
  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'dmaria.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE clients (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, phone TEXT, email TEXT, birthday TEXT);');
        await db.execute('CREATE TABLE services (id INTEGER PRIMARY KEY AUTOINCREMENT, client_id INTEGER NOT NULL, type TEXT NOT NULL, date TEXT, notes TEXT, FOREIGN KEY (client_id) REFERENCES clients(id) ON DELETE CASCADE);');
      },
    );
    return _db!;
  }
}
