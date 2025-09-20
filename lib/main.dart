import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  QueryDocumentSnapshot? _pacienteSeleccionado;

  String _fmtDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  // ---------- AGREGAR ----------
  Future<void> _mostrarDialogoAgregarPaciente() async {
    final nombreCtrl = TextEditingController();
    final motivoCtrl = TextEditingController();
    DateTime? fechaSel;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: const Text('Agregar paciente'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del paciente',
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: motivoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Motivo',
                        prefixIcon: Icon(Icons.assignment),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.event),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            fechaSel == null
                                ? 'Selecciona una fecha'
                                : _fmtDate(fechaSel!),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final hoy = DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: hoy,
                              firstDate: DateTime(hoy.year - 5),
                              lastDate: DateTime(hoy.year + 5),
                            );
                            if (picked != null) {
                              setStateDialog(() => fechaSel = picked);
                            }
                          },
                          child: const Text('Elegir'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nombre = nombreCtrl.text.trim();
                    final motivo = motivoCtrl.text.trim();
                    if (nombre.isEmpty || motivo.isEmpty || fechaSel == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Completa todos los campos')),
                      );
                      return;
                    }

                    await FirebaseFirestore.instance.collection('DocApp').add({
                      'paciente': nombre,
                      'motivo': motivo,
                      'fecha': _fmtDate(fechaSel!),
                      'creadoEn': FieldValue.serverTimestamp(),
                    });

                    if (mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Paciente agregado')),
                      );
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------- EDITAR ----------
  Future<void> _mostrarDialogoEditarPaciente() async {
    if (_pacienteSeleccionado == null) return;

    final data = _pacienteSeleccionado!.data() as Map<String, dynamic>;
    final nombreCtrl = TextEditingController(text: (data['paciente'] ?? '').toString());
    final motivoCtrl = TextEditingController(text: (data['motivo'] ?? '').toString());

    // Parseo simple yyyy-MM-dd -> DateTime
    DateTime? fechaSel;
    try {
      final f = (data['fecha'] ?? '') as String;
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(f)) {
        final parts = f.split('-').map(int.parse).toList();
        fechaSel = DateTime(parts[0], parts[1], parts[2]);
      }
    } catch (_) {}

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: const Text('Editar paciente'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del paciente',
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: motivoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Motivo',
                        prefixIcon: Icon(Icons.assignment),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.event),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            fechaSel == null
                                ? 'Selecciona una fecha'
                                : _fmtDate(fechaSel!),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final base = fechaSel ?? DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: base,
                              firstDate: DateTime(base.year - 5),
                              lastDate: DateTime(base.year + 5),
                            );
                            if (picked != null) {
                              setStateDialog(() => fechaSel = picked);
                            }
                          },
                          child: const Text('Elegir'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nombre = nombreCtrl.text.trim();
                    final motivo = motivoCtrl.text.trim();
                    if (nombre.isEmpty || motivo.isEmpty || fechaSel == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Completa todos los campos')),
                      );
                      return;
                    }

                    await _pacienteSeleccionado!.reference.update({
                      'paciente': nombre,
                      'motivo': motivo,
                      'fecha': _fmtDate(fechaSel!),
                      'actualizadoEn': FieldValue.serverTimestamp(),
                    });

                    if (mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Paciente actualizado')),
                      );
                    }
                  },
                  child: const Text('Guardar cambios'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------- ELIMINAR ----------
  Future<void> _eliminarPacienteSeleccionado() async {
    if (_pacienteSeleccionado == null) return;
    final docRef = _pacienteSeleccionado!.reference;
    final data = _pacienteSeleccionado!.data() as Map<String, dynamic>;

    await docRef.delete();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Eliminado: ${data['paciente'] ?? ''}'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () async => docRef.set(data),
        ),
      ),
    );

    setState(() => _pacienteSeleccionado = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Demo Firestore - Pacientes')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('DocApp')
            .orderBy('creadoEn', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error al cargar los pacientes'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;
          if (data.docs.isEmpty) {
            return const Center(child: Text('No hay pacientes guardados'));
          }

          return ListView.builder(
            itemCount: data.docs.length,
            itemBuilder: (context, index) {
              final doc = data.docs[index] as QueryDocumentSnapshot;
              final paciente = doc.data() as Map<String, dynamic>;
              final seleccionado = _pacienteSeleccionado?.id == doc.id;

              return ListTile(
                leading: const Icon(Icons.person),
                title: Text((paciente['paciente'] ?? '').toString().isEmpty
                    ? 'Sin nombre'
                    : (paciente['paciente'] ?? '').toString()),
                subtitle: Text(
                  'Motivo: ${paciente['motivo'] ?? ''}\nFecha: ${paciente['fecha'] ?? ''}',
                ),
                tileColor: seleccionado ? Colors.blue.withOpacity(0.2) : null,
                onTap: () {
                  setState(() {
                    _pacienteSeleccionado = seleccionado ? null : doc;
                  });
                },
              );
            },
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Agregar
          FloatingActionButton(
            heroTag: "agregar",
            backgroundColor: Colors.green,
            onPressed: _mostrarDialogoAgregarPaciente,
            child: const Icon(Icons.person_add),
          ),
          const SizedBox(height: 12),
          // Editar (ámbar) – habilitado solo si hay selección
          FloatingActionButton(
            heroTag: "editar",
            backgroundColor:
                _pacienteSeleccionado == null ? Colors.grey : Colors.amber,
            onPressed:
                _pacienteSeleccionado == null ? null : _mostrarDialogoEditarPaciente,
            child: const Icon(Icons.edit),
          ),
          const SizedBox(height: 12),
          // Eliminar (rojo) – habilitado solo si hay selección
          FloatingActionButton(
            heroTag: "eliminar",
            backgroundColor:
                _pacienteSeleccionado == null ? Colors.grey : Colors.red,
            onPressed:
                _pacienteSeleccionado == null ? null : _eliminarPacienteSeleccionado,
            child: const Icon(Icons.delete),
          ),
        ],
      ),
    );
  }
}
