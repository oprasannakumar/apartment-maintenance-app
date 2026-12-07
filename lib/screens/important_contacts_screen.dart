import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/important_contact.dart';
import '../providers/apartment_provider.dart';
import '../utils/phone_helper.dart';

class ImportantContactsScreen extends StatelessWidget {
  const ImportantContactsScreen({super.key});

  static const List<String> _presets = [
    'Electrician',
    'Plumber',
    'Lift Maintenance',
    'Watchman',
    'Water Tanker',
    'Generator Service',
    'CCTV / Security',
    'Other',
  ];

  IconData _iconForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'electrician':
        return Icons.bolt;
      case 'plumber':
        return Icons.plumbing;
      case 'lift maintenance':
        return Icons.elevator;
      case 'watchman':
        return Icons.security;
      case 'water tanker':
        return Icons.water_drop;
      case 'generator service':
        return Icons.local_gas_station;
      case 'cctv / security':
        return Icons.videocam;
      default:
        return Icons.contact_phone_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ApartmentProvider>();
    final contacts = provider.contacts;
    final isViewer = provider.isViewerMode;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Important Contacts',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: contacts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.contact_phone_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No Important Contacts Yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isViewer
                          ? 'Your society admin has not added emergency or service numbers yet.'
                          : 'Add Electrician, Plumber, Lift Maintenance, Watchman, and other society service numbers for all residents.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final c = contacts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _iconForCategory(c.category),
                            color: const Color(0xFF1E3A8A),
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0E7FF),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  c.category,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E40AF),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                c.phone,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                              if (c.notes.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  c.notes,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Call ${c.name}',
                          icon: const Icon(
                            Icons.call,
                            color: Color(0xFF16A34A),
                          ),
                          onPressed: () =>
                              PhoneHelper.callNumber(context, c.phone),
                        ),
                        if (!isViewer)
                          PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') {
                                _showContactDialog(
                                  context,
                                  provider,
                                  existing: c,
                                );
                              }
                              if (v == 'delete') {
                                provider.deleteContact(c.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: isViewer
          ? null
          : FloatingActionButton.extended(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              onPressed: () => _showContactDialog(context, provider),
              icon: const Icon(Icons.add),
              label: const Text('Add Number'),
            ),
    );
  }

  void _showContactDialog(
    BuildContext context,
    ApartmentProvider provider, {
    ImportantContact? existing,
  }) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String category = existing?.category ?? _presets.first;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Important Number' : 'Edit Contact'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Category',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _presets.map((p) {
                      final selected = category == p;
                      return ChoiceChip(
                        label: Text(p, style: const TextStyle(fontSize: 11)),
                        selected: selected,
                        selectedColor: const Color(0xFFE0E7FF),
                        onSelected: (_) => setState(() => category = p),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Name / Service *',
                      hintText: 'e.g. Ramesh Electrician',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number *',
                      prefixIcon: Icon(Icons.phone_outlined, size: 18),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Optional)',
                      hintText: 'e.g. Available 8 AM - 8 PM',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
              ),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final contact = ImportantContact(
                  id: existing?.id ??
                      DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameCtrl.text.trim(),
                  category: category,
                  phone: phoneCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                );
                if (existing == null) {
                  provider.addContact(contact);
                } else {
                  provider.updateContact(contact);
                }
                Navigator.pop(dialogCtx);
              },
              child: Text(existing == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
