import 'package:flutter/material.dart';

import 'database_helper.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _contacts = [];

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts({String search = ''}) async {
    final data = await DatabaseHelper.instance.getContacts(search: search);
    if (!mounted) return;
    setState(() {
      _contacts = data;
    });
  }

  Future<void> _openContactForm({Map<String, dynamic>? contact}) async {
    final isEditing = contact != null;
    final formData = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => ContactFormScreen(contact: contact),
      ),
    );

    if (!mounted || formData == null) return;

    if (isEditing) {
      await DatabaseHelper.instance.updateContact(contact['id'] as int, formData);
    } else {
      await DatabaseHelper.instance.insertContact(formData);
    }

    if (!mounted) return;
    await _loadContacts(search: _searchController.text);
  }

  Future<void> _deleteContact(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar'),
          content: const Text('Deseas eliminar este contacto?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Si'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await DatabaseHelper.instance.deleteContact(id);
    if (!mounted) return;
    await _loadContacts(search: _searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contactos'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Salir',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Buscar por nombre',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                _loadContacts(search: value);
              },
            ),
          ),
          Expanded(
            child: _contacts.isEmpty
                ? const Center(child: Text('No hay contactos'))
                : ListView.separated(
                    itemCount: _contacts.length,
                    separatorBuilder: (context, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final contact = _contacts[index];
                      final lines = <String>[
                        'Telefono: ${contact['phone'] ?? ''}',
                        if ((contact['email'] ?? '').toString().isNotEmpty)
                          'Email: ${contact['email']}',
                        if ((contact['company'] ?? '').toString().isNotEmpty)
                          'Empresa: ${contact['company']}',
                      ];

                      return ListTile(
                        title: Text(contact['full_name'] as String),
                        subtitle: Text(lines.join('\n')),
                        isThreeLine: true,
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              onPressed: () => _openContactForm(contact: contact),
                              icon: const Icon(Icons.edit),
                              tooltip: 'Editar',
                            ),
                            IconButton(
                              onPressed: () => _deleteContact(contact['id'] as int),
                              icon: const Icon(Icons.delete),
                              tooltip: 'Eliminar',
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openContactForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ContactFormScreen extends StatefulWidget {
  const ContactFormScreen({super.key, this.contact});

  final Map<String, dynamic>? contact;

  @override
  State<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends State<ContactFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _companyController;

  bool get _isEditing => widget.contact != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contact?['full_name'] ?? '');
    _phoneController = TextEditingController(text: widget.contact?['phone'] ?? '');
    _emailController = TextEditingController(text: widget.contact?['email'] ?? '');
    _companyController = TextEditingController(text: widget.contact?['company'] ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _companyController.dispose();
    super.dispose();
  }

  void _save() {
    final fullName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    final company = _companyController.text.trim();

    if (fullName.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Nombre y numero son obligatorios')),
        );
      return;
    }

    Navigator.of(context).pop(<String, dynamic>{
      'full_name': fullName,
      'phone': phone,
      'email': email,
      'company': company,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar contacto' : 'Nuevo contacto')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nombres y apellidos'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Numero telefonico'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _companyController,
              decoration: const InputDecoration(labelText: 'Empresa / institucion'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Guardar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
