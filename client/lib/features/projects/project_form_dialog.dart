import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_client.dart';
import '../../core/models/contact_person.dart';
import '../../core/models/contract.dart';
import '../../core/models/customer.dart';
import '../../core/models/document_file.dart';
import '../../core/models/project.dart';
import '../../core/models/subcontractor.dart';
import '../contracts/contract_repository.dart';
import '../customers/customer_repository.dart';
import '../documents/document_repository.dart';
import '../subcontractors/subcontractor_repository.dart';
import 'project_repository.dart';

/// Ana sayfadan/Projeler ekranından "Yeni Proje Ekle" akışı — referans
/// uygulamadaki gibi tek bir diyalogdan proje + (opsiyonel) yeni/mevcut
/// müşteri + (opsiyonel) yeni/mevcut sözleşme birlikte oluşturulabilir.
/// Diyalog, oluşturma adımlarının tamamını kendi içinde yürütür ve en
/// sonunda oluşturulan/güncellenen projeyi döner.
Future<Project?> showProjectFormDialog(
  BuildContext context, {
  required ProjectRepository projectRepo,
  required CustomerRepository customerRepo,
  required SubcontractorRepository subcontractorRepo,
  required ContractRepository contractRepo,
  required DocumentRepository documentRepo,
  required List<Customer> customers,
  required List<Subcontractor> subcontractors,
  required List<Contract> contracts,
  Project? existing,
}) {
  return showDialog<Project>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _ProjectFormDialog(
      projectRepo: projectRepo,
      customerRepo: customerRepo,
      subcontractorRepo: subcontractorRepo,
      contractRepo: contractRepo,
      documentRepo: documentRepo,
      customers: customers,
      subcontractors: subcontractors,
      contracts: contracts,
      existing: existing,
    ),
  );
}

class _ProjectFormDialog extends StatefulWidget {
  const _ProjectFormDialog({
    required this.projectRepo,
    required this.customerRepo,
    required this.subcontractorRepo,
    required this.contractRepo,
    required this.documentRepo,
    required this.customers,
    required this.subcontractors,
    required this.contracts,
    this.existing,
  });

  final ProjectRepository projectRepo;
  final CustomerRepository customerRepo;
  final SubcontractorRepository subcontractorRepo;
  final ContractRepository contractRepo;
  final DocumentRepository documentRepo;
  final List<Customer> customers;
  final List<Subcontractor> subcontractors;
  final List<Contract> contracts;
  final Project? existing;

  @override
  State<_ProjectFormDialog> createState() => _ProjectFormDialogState();
}

class _ProjectFormDialogState extends State<_ProjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currency = NumberFormat.currency(locale: 'tr_TR', symbol: 'TL', decimalDigits: 2);

  // Proje temel alanları
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _area;
  late final TextEditingController _startDate;
  late final TextEditingController _endDate;
  late String _status;
  late final TextEditingController _description;
  late final TextEditingController _notes;

  // Müşteri Bilgileri
  String _customerMode = 'none'; // none | new | existing
  late final TextEditingController _customerName;
  late final TextEditingController _companyName;
  late final TextEditingController _customerPhone;
  late final TextEditingController _customerEmail;
  List<ContactPerson> _newCustomerContacts = [];
  String? _existingCustomerId;

  // Sözleşme Bilgileri
  String _contractMode = 'none'; // none | new | existing
  String? _existingContractId;
  late String _contractPartyType;
  String? _contractRelatedPartyId;
  late final TextEditingController _contractNumber;
  late final TextEditingController _contractTitle;
  String? _contractType;
  late final TextEditingController _contractAmount;
  late final TextEditingController _signDate;
  late String _contractStatus;
  late final TextEditingController _profitMargin;
  late final TextEditingController _advancePaymentRate;
  late final TextEditingController _advanceDeductionRate;
  late final TextEditingController _retentionRate;
  String? _paymentMethod;
  late final TextEditingController _contractDescription;
  late final TextEditingController _contractTerms;
  late final TextEditingController _contractNotes;
  bool _isInvoiced = false;
  int _vatRate = 20;
  List<ContractLineItem> _lineItems = [];
  List<PlatformFile> _contractFiles = [];

  bool _submitting = false;
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;
  bool get _isBirimFiyatli => _contractType == 'Birim Fiyatlı';

  double get _subtotal => _lineItems.fold<double>(0, (sum, i) => sum + i.totalValue);
  double get _vatAmount => _isInvoiced ? _subtotal * _vatRate / 100 : 0;
  double get _grandTotal => _subtotal + _vatAmount;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _area = TextEditingController(text: e?.area ?? '');
    _startDate = TextEditingController(text: e?.startDate ?? '');
    _endDate = TextEditingController(text: e?.endDate ?? '');
    _status = e?.status ?? projectStatuses.first;
    _description = TextEditingController(text: e?.description ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');

    _customerName = TextEditingController();
    _companyName = TextEditingController();
    _customerPhone = TextEditingController();
    _customerEmail = TextEditingController();

    _contractPartyType = contractPartyTypes.first;
    _contractNumber = TextEditingController();
    _contractTitle = TextEditingController();
    _contractAmount = TextEditingController();
    _signDate = TextEditingController();
    _contractStatus = contractStatuses.first;
    _profitMargin = TextEditingController(text: '0');
    _advancePaymentRate = TextEditingController(text: '0');
    _advanceDeductionRate = TextEditingController(text: '0');
    _retentionRate = TextEditingController(text: '0');
    _contractDescription = TextEditingController();
    _contractTerms = TextEditingController();
    _contractNotes = TextEditingController();
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _location,
      _area,
      _startDate,
      _endDate,
      _description,
      _notes,
      _customerName,
      _companyName,
      _customerPhone,
      _customerEmail,
      _contractNumber,
      _contractTitle,
      _contractAmount,
      _signDate,
      _profitMargin,
      _advancePaymentRate,
      _advanceDeductionRate,
      _retentionRate,
      _contractDescription,
      _contractTerms,
      _contractNotes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => controller.text = picked.toIso8601String().split('T').first);
  }

  void _addContact() => setState(() => _newCustomerContacts = [..._newCustomerContacts, ContactPerson(name: '')]);

  void _removeContact(int index) => setState(() {
        final updated = List.of(_newCustomerContacts)..removeAt(index);
        _newCustomerContacts = updated;
      });

  void _updateContact(int index, {String? name, String? title, String? phone, String? email}) {
    setState(() {
      final current = _newCustomerContacts[index];
      _newCustomerContacts = [
        ..._newCustomerContacts.sublist(0, index),
        ContactPerson(
          name: name ?? current.name,
          title: title ?? current.title,
          phone: phone ?? current.phone,
          email: email ?? current.email,
        ),
        ..._newCustomerContacts.sublist(index + 1),
      ];
    });
  }

  void _addLineItem() => setState(() => _lineItems = [
        ..._lineItems,
        ContractLineItem(sequenceNo: _lineItems.length + 1, itemName: '', unit: '', quantity: '0', unitPrice: '0', total: '0'),
      ]);

  void _removeLineItem(int index) => setState(() {
        final updated = List.of(_lineItems)..removeAt(index);
        _lineItems = [for (var i = 0; i < updated.length; i++) _withSeq(updated[i], i + 1)];
      });

  ContractLineItem _withSeq(ContractLineItem item, int seq) => ContractLineItem(
        sequenceNo: seq,
        itemName: item.itemName,
        unit: item.unit,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        total: item.total,
      );

  void _updateLineItem(int index, {String? itemName, String? unit, String? quantity, String? unitPrice}) {
    setState(() {
      final current = _lineItems[index];
      final newQuantity = quantity ?? current.quantity;
      final newUnitPrice = unitPrice ?? current.unitPrice;
      final total = (double.tryParse(newQuantity) ?? 0) * (double.tryParse(newUnitPrice) ?? 0);
      _lineItems = [
        ..._lineItems.sublist(0, index),
        ContractLineItem(
          sequenceNo: current.sequenceNo,
          itemName: itemName ?? current.itemName,
          unit: unit ?? current.unit,
          quantity: newQuantity,
          unitPrice: newUnitPrice,
          total: total.toStringAsFixed(2),
        ),
        ..._lineItems.sublist(index + 1),
      ];
    });
  }

  Future<void> _pickContractFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx', 'xls', 'xlsx'],
      allowMultiple: true,
    );
    if (result == null) return;
    setState(() => _contractFiles = [..._contractFiles, ...result.files.where((f) => f.path != null)]);
  }

  void _removeContractFile(int index) => setState(() {
        final updated = List.of(_contractFiles)..removeAt(index);
        _contractFiles = updated;
      });

  Contract? get _selectedExistingContract =>
      widget.contracts.where((c) => c.id == _existingContractId).cast<Contract?>().firstOrNull;

  List<dynamic> get _relatedPartyOptions => _contractPartyType == 'Müşteri' ? widget.customers : widget.subcontractors;

  String _relatedPartyLabel(dynamic party) => party is Customer ? party.displayName : (party as Subcontractor).name;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      if (_isEditing) {
        final updated = await widget.projectRepo.update(widget.existing!.id, _buildBaseProject());
        if (mounted) Navigator.of(context).pop(updated);
        return;
      }

      // 1) Müşteri — yeni ise önce oluştur.
      String? customerId;
      if (_customerMode == 'new') {
        final hasName = _customerName.text.trim().isNotEmpty;
        final hasCompany = _companyName.text.trim().isNotEmpty;
        if (!hasName && !hasCompany) {
          setState(() {
            _submitting = false;
            _errorMessage = 'Ad Soyad veya Firma Adı alanlarından en az birini doldurun';
          });
          return;
        }
        final customer = await widget.customerRepo.create(Customer(
          id: '',
          name: hasName ? _customerName.text.trim() : null,
          companyName: hasCompany ? _companyName.text.trim() : null,
          phone: _customerPhone.text.trim().isEmpty ? null : _customerPhone.text.trim(),
          email: _customerEmail.text.trim().isEmpty ? null : _customerEmail.text.trim(),
          contacts: _newCustomerContacts.where((c) => c.name.trim().isNotEmpty).toList(),
        ));
        customerId = customer.id;
      } else if (_customerMode == 'existing') {
        customerId = _existingCustomerId;
      }

      // 2) Sözleşme (yeni) için zorunlu alan kontrolü.
      if (_contractMode == 'new') {
        if (_contractTitle.text.trim().isEmpty) {
          setState(() {
            _submitting = false;
            _errorMessage = 'Sözleşme başlığı zorunludur';
          });
          return;
        }
        if (!_isBirimFiyatli && _contractAmount.text.trim().isEmpty) {
          setState(() {
            _submitting = false;
            _errorMessage = 'Sözleşme bedeli zorunludur';
          });
          return;
        }
      }

      // 3) Proje oluştur — varsa sözleşme alanlarının ön-doldurması ile.
      var projectPayload = _buildBaseProject(customerId: customerId);
      if (_contractMode == 'new') {
        final totalAmount = _isBirimFiyatli ? _grandTotal : (double.tryParse(_contractAmount.text.trim()) ?? 0);
        final advanceRate = double.tryParse(_advancePaymentRate.text.trim()) ?? 0;
        projectPayload = Project(
          id: '',
          name: projectPayload.name,
          location: projectPayload.location,
          area: projectPayload.area,
          startDate: projectPayload.startDate,
          endDate: projectPayload.endDate,
          status: projectPayload.status,
          description: projectPayload.description,
          notes: projectPayload.notes,
          customerId: projectPayload.customerId,
          contractType: _contractType,
          contractAmount: totalAmount.toStringAsFixed(2),
          profitMargin: _profitMargin.text.trim().isEmpty ? '0' : _profitMargin.text.trim(),
          advanceDeductionRate: _advanceDeductionRate.text.trim().isEmpty ? '0' : _advanceDeductionRate.text.trim(),
          advancePayment: (totalAmount * advanceRate / 100).toStringAsFixed(2),
        );
      } else if (_contractMode == 'existing' && _selectedExistingContract != null) {
        final c = _selectedExistingContract!;
        final advanceRate = double.tryParse(c.advancePaymentRate) ?? 0;
        projectPayload = Project(
          id: '',
          name: projectPayload.name,
          location: projectPayload.location,
          area: projectPayload.area,
          startDate: projectPayload.startDate,
          endDate: projectPayload.endDate,
          status: projectPayload.status,
          description: projectPayload.description,
          notes: projectPayload.notes,
          customerId: projectPayload.customerId,
          contractId: c.id,
          contractType: c.contractType,
          contractAmount: c.totalAmount,
          profitMargin: c.profitMargin,
          advanceDeductionRate: c.advanceDeductionRate,
          advancePayment: (c.totalAmountValue * advanceRate / 100).toStringAsFixed(2),
        );
      }

      final createdProject = await widget.projectRepo.create(projectPayload);

      // 4) Sözleşme (yeni) ise — proje oluştuktan sonra sözleşmeyi oluştur,
      // iş kalemlerini ekle, projeye geri bağla ve dosyaları Dökümanlar'a yükle.
      // Bu adımlardaki hatalar proje oluşturmayı geri almaz (referans davranışı).
      String? warning;
      if (_contractMode == 'new') {
        try {
          final contractPayload = Contract(
            id: '',
            projectId: createdProject.id,
            partyType: _contractPartyType,
            relatedPartyId: _contractRelatedPartyId,
            contractNumber: _contractNumber.text.trim().isEmpty ? null : _contractNumber.text.trim(),
            title: _contractTitle.text.trim(),
            contractType: _contractType,
            totalAmount: (_isBirimFiyatli ? _grandTotal : (double.tryParse(_contractAmount.text.trim()) ?? 0)).toStringAsFixed(2),
            startDate: _startDate.text.trim().isEmpty ? null : _startDate.text.trim(),
            endDate: _endDate.text.trim().isEmpty ? null : _endDate.text.trim(),
            signDate: _signDate.text.trim().isEmpty ? null : _signDate.text.trim(),
            status: _contractStatus,
            advancePaymentRate: _advancePaymentRate.text.trim().isEmpty ? '0' : _advancePaymentRate.text.trim(),
            advanceDeductionRate: _advanceDeductionRate.text.trim().isEmpty ? '0' : _advanceDeductionRate.text.trim(),
            retentionRate: _retentionRate.text.trim().isEmpty ? '0' : _retentionRate.text.trim(),
            profitMargin: _profitMargin.text.trim().isEmpty ? '0' : _profitMargin.text.trim(),
            paymentMethod: _paymentMethod,
            description: _contractDescription.text.trim().isEmpty ? null : _contractDescription.text.trim(),
            terms: _contractTerms.text.trim().isEmpty ? null : _contractTerms.text.trim(),
            notes: _contractNotes.text.trim().isEmpty ? null : _contractNotes.text.trim(),
            isInvoiced: _isInvoiced,
            vatRate: _vatRate,
            subtotal: _isBirimFiyatli ? _subtotal.toStringAsFixed(2) : '0',
            vatAmount: _isBirimFiyatli ? _vatAmount.toStringAsFixed(2) : '0',
          );
          final createdContract = await widget.contractRepo.create(contractPayload);

          if (_isBirimFiyatli) {
            for (final item in _lineItems) {
              await widget.contractRepo.createLineItem(createdContract.id, item);
            }
          }

          await widget.projectRepo.patchFields(createdProject.id, {'contractId': createdContract.id});

          for (final file in _contractFiles) {
            final upload = await widget.documentRepo.uploadFile(filePath: file.path!, fileName: file.name);
            await widget.documentRepo.create(DocumentFile(
              id: '',
              projectId: createdProject.id,
              name: 'Sözleşme - ${contractPayload.title} - ${file.name}',
              category: 'Sözleşme',
              fileUrl: upload['fileUrl'] as String,
              fileType: upload['fileType'] as String?,
              fileSize: upload['fileSize'] != null ? (upload['fileSize'] as num).toInt() : null,
            ));
          }
        } on ApiException catch (e) {
          warning = 'Proje oluşturuldu ancak sözleşme işlenirken hata oluştu: ${e.message}';
        }
      }

      if (mounted) {
        if (warning != null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(warning)));
        }
        Navigator.of(context).pop(createdProject);
      }
    } on ApiException catch (e) {
      setState(() {
        _submitting = false;
        _errorMessage = e.message;
      });
    }
  }

  Project _buildBaseProject({String? customerId}) {
    return Project(
      id: widget.existing?.id ?? '',
      name: _name.text.trim(),
      location: _location.text.trim().isEmpty ? null : _location.text.trim(),
      area: _area.text.trim().isEmpty ? null : _area.text.trim(),
      startDate: _startDate.text.trim().isEmpty ? null : _startDate.text.trim(),
      endDate: _endDate.text.trim().isEmpty ? null : _endDate.text.trim(),
      status: _status,
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      customerId: customerId ?? widget.existing?.customerId,
      advancePayment: widget.existing?.advancePayment ?? '0',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Projeyi Düzenle' : 'Yeni Proje Ekle'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(8)),
                    child: Text(_errorMessage!, style: TextStyle(color: Colors.red[800], fontSize: 12.5)),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Proje Adı'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Zorunlu alan' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Konum')),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(controller: _area, decoration: const InputDecoration(labelText: 'Alan (m²)')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startDate,
                        decoration:
                            const InputDecoration(labelText: 'Başlangıç Tarihi', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_startDate),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _endDate,
                        decoration:
                            const InputDecoration(labelText: 'Bitiş Tarihi', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
                        readOnly: true,
                        onTap: () => _pickDate(_endDate),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Durum'),
                  items: projectStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _status = v ?? _status),
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: 16),
                  _buildCustomerSection(),
                  const SizedBox(height: 16),
                  _buildContractSection(),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(labelText: 'Notlar'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _submitting ? null : () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kaydet'),
        ),
      ],
    );
  }

  Widget _sectionBox({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _modeToggle(String value, List<(String, String)> options, ValueChanged<String> onChanged) {
    return SegmentedButton<String>(
      segments: options.map((o) => ButtonSegment(value: o.$1, label: Text(o.$2))).toList(),
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }

  Widget _buildCustomerSection() {
    return _sectionBox(
      title: 'Müşteri Bilgileri (Opsiyonel)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _modeToggle(
            _customerMode,
            [
              ('none', 'Yok'),
              ('new', 'Yeni Müşteri'),
              if (widget.customers.isNotEmpty) ('existing', 'Mevcut Müşteri'),
            ],
            (v) => setState(() => _customerMode = v),
          ),
          if (_customerMode == 'new') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _customerName,
                    decoration: const InputDecoration(labelText: 'Ad Soyad'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _companyName,
                    decoration: const InputDecoration(labelText: 'Firma Adı'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: TextFormField(controller: _customerPhone, decoration: const InputDecoration(labelText: 'Telefon'))),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: _customerEmail, decoration: const InputDecoration(labelText: 'E-posta'))),
              ],
            ),
            if (_companyName.text.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(child: Text('İletişim Kişileri', style: TextStyle(fontWeight: FontWeight.w500))),
                  TextButton.icon(onPressed: _addContact, icon: const Icon(Icons.add, size: 16), label: const Text('Ekle')),
                ],
              ),
              for (var i = 0; i < _newCustomerContacts.length; i++) _buildContactRow(i),
            ],
          ] else if (_customerMode == 'existing') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: _existingCustomerId,
              decoration: const InputDecoration(labelText: 'Müşteri Seç'),
              items: widget.customers.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.displayName))).toList(),
              onChanged: (v) => setState(() => _existingCustomerId = v),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactRow(int index) {
    final contact = _newCustomerContacts[index];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextFormField(
              initialValue: contact.name,
              decoration: const InputDecoration(labelText: 'Ad Soyad', isDense: true),
              onChanged: (v) => _updateContact(index, name: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: contact.title,
              decoration: const InputDecoration(labelText: 'Ünvan', isDense: true),
              onChanged: (v) => _updateContact(index, title: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: contact.phone,
              decoration: const InputDecoration(labelText: 'Telefon', isDense: true),
              onChanged: (v) => _updateContact(index, phone: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: contact.email,
              decoration: const InputDecoration(labelText: 'E-posta', isDense: true),
              onChanged: (v) => _updateContact(index, email: v),
            ),
          ),
          IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => _removeContact(index)),
        ],
      ),
    );
  }

  Widget _buildContractSection() {
    return _sectionBox(
      title: 'Sözleşme Bilgileri (Opsiyonel)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _modeToggle(
            _contractMode,
            [
              ('none', 'Yok'),
              ('new', 'Yeni Sözleşme'),
              if (widget.contracts.isNotEmpty) ('existing', 'Mevcut Sözleşme'),
            ],
            (v) => setState(() => _contractMode = v),
          ),
          if (_contractMode == 'new') ..._buildNewContractFields(),
          if (_contractMode == 'existing') ..._buildExistingContractFields(),
        ],
      ),
    );
  }

  List<Widget> _buildExistingContractFields() {
    final selected = _selectedExistingContract;
    return [
      const SizedBox(height: 12),
      DropdownButtonFormField<String?>(
        initialValue: _existingContractId,
        decoration: const InputDecoration(labelText: 'Sözleşme Seç'),
        items: widget.contracts
            .map((c) => DropdownMenuItem<String?>(value: c.id, child: Text('${c.title}${c.contractNumber != null ? ' (${c.contractNumber})' : ''}')))
            .toList(),
        onChanged: (v) => setState(() => _existingContractId = v),
      ),
      if (selected != null) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sözleşme Bilgileri (Otomatik)', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey[800])),
              const SizedBox(height: 4),
              Text('Tür: ${selected.contractType ?? '—'}'),
              Text('Tutar: ${_currency.format(selected.totalAmountValue)}'),
              Text('Avans Oranı: %${selected.advancePaymentRate}'),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildNewContractFields() {
    return [
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _contractPartyType,
              decoration: const InputDecoration(labelText: 'Sözleşme Tarafı'),
              items: contractPartyTypes.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (v) => setState(() {
                _contractPartyType = v ?? _contractPartyType;
                _contractRelatedPartyId = null;
              }),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _contractPartyType == 'Müşteri' && _customerMode != 'none'
                ? InputDecorator(
                    decoration: const InputDecoration(labelText: 'Müşteri'),
                    child: Text(
                      _customerMode == 'new'
                          ? (_companyName.text.trim().isNotEmpty ? _companyName.text.trim() : _customerName.text.trim())
                          : (widget.customers.where((c) => c.id == _existingCustomerId).map((c) => c.displayName).firstOrNull ?? '—'),
                    ),
                  )
                : DropdownButtonFormField<String?>(
                    initialValue: _contractRelatedPartyId,
                    decoration: InputDecoration(labelText: _contractPartyType == 'Müşteri' ? 'Müşteri' : 'Taşeron/Tedarikçi'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
                      ..._relatedPartyOptions.map(
                        (p) => DropdownMenuItem<String?>(value: p.id as String, child: Text(_relatedPartyLabel(p))),
                      ),
                    ],
                    onChanged: (v) => setState(() => _contractRelatedPartyId = v),
                  ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(child: TextFormField(controller: _contractNumber, decoration: const InputDecoration(labelText: 'Sözleşme No'))),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextFormField(controller: _contractTitle, decoration: const InputDecoration(labelText: 'Sözleşme Başlığı')),
          ),
        ],
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String?>(
        initialValue: _contractType,
        decoration: const InputDecoration(labelText: 'Sözleşme Türü'),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
          ...contractTypes.map((t) => DropdownMenuItem<String?>(value: t, child: Text(t))),
        ],
        onChanged: (v) => setState(() => _contractType = v),
      ),
      const SizedBox(height: 12),
      if (_isBirimFiyatli) _buildLineItemsEditor() else _buildContractAmountField(),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _signDate,
              decoration: const InputDecoration(labelText: 'İmza Tarihi', suffixIcon: Icon(Icons.calendar_today_outlined, size: 18)),
              readOnly: true,
              onTap: () => _pickDate(_signDate),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _contractStatus,
              decoration: const InputDecoration(labelText: 'Durum'),
              items: contractStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _contractStatus = v ?? _contractStatus),
            ),
          ),
        ],
      ),
      if (_contractType == 'Maliyet + Kar') ...[
        const SizedBox(height: 12),
        TextFormField(
          controller: _profitMargin,
          decoration: const InputDecoration(labelText: 'Kar Marjı (%)'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ],
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _advancePaymentRate,
              decoration: const InputDecoration(labelText: 'Avans Oranı (%)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _advanceDeductionRate,
              decoration: const InputDecoration(labelText: 'Avans Kesinti Oranı (%)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _retentionRate,
              decoration: const InputDecoration(labelText: 'Teminat Kesinti Oranı (%)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String?>(
        initialValue: _paymentMethod,
        decoration: const InputDecoration(labelText: 'Ödeme Yöntemi'),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('— Seçilmedi —')),
          ...paymentMethods.map((m) => DropdownMenuItem<String?>(value: m, child: Text(m))),
        ],
        onChanged: (v) => setState(() => _paymentMethod = v),
      ),
      const SizedBox(height: 12),
      TextFormField(controller: _contractDescription, decoration: const InputDecoration(labelText: 'Açıklama'), maxLines: 2),
      const SizedBox(height: 12),
      TextFormField(controller: _contractTerms, decoration: const InputDecoration(labelText: 'Sözleşme Maddeleri'), maxLines: 2),
      const SizedBox(height: 12),
      TextFormField(controller: _contractNotes, decoration: const InputDecoration(labelText: 'Notlar'), maxLines: 2),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _pickContractFiles,
        icon: const Icon(Icons.attach_file),
        label: const Text('Sözleşme Dökümanı Ekle (PDF, Tarama vb.)'),
      ),
      for (var i = 0; i < _contractFiles.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(_contractFiles[i].name, style: const TextStyle(fontSize: 12.5))),
              IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => _removeContractFile(i)),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          'Başlangıç/bitiş tarihleri proje tarihlerinden otomatik alınır. Yüklenen dosyalar Dökümanlar modülünde de görünür.',
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
      ),
    ];
  }

  Widget _buildContractAmountField() {
    return TextFormField(
      controller: _contractAmount,
      decoration: const InputDecoration(labelText: 'Sözleşme Bedeli (TL)'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
  }

  Widget _buildLineItemsEditor() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('İş Kalemleri', style: TextStyle(fontWeight: FontWeight.w600))),
              TextButton.icon(onPressed: _addLineItem, icon: const Icon(Icons.add, size: 18), label: const Text('Kalem Ekle')),
            ],
          ),
          for (var i = 0; i < _lineItems.length; i++) _buildLineItemRow(i),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            value: _isInvoiced,
            title: const Text('İş Faturalı'),
            onChanged: (v) => setState(() => _isInvoiced = v ?? false),
          ),
          if (_isInvoiced)
            DropdownButtonFormField<int>(
              initialValue: _vatRate,
              decoration: const InputDecoration(labelText: 'KDV Oranı (%)'),
              items: vatRates.map((r) => DropdownMenuItem(value: r, child: Text('%$r'))).toList(),
              onChanged: (v) => setState(() => _vatRate = v ?? _vatRate),
            ),
          const Divider(height: 20),
          _summaryRow('Ara Toplam', _subtotal),
          if (_isInvoiced) _summaryRow('KDV Tutarı', _vatAmount),
          _summaryRow('Genel Toplam', _grandTotal, bold: true),
        ],
      ),
    );
  }

  Widget _buildLineItemRow(int index) {
    final item = _lineItems[index];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 24, child: Text('${item.sequenceNo}')),
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: item.itemName,
              decoration: const InputDecoration(labelText: 'İş Kalemi', isDense: true),
              onChanged: (v) => _updateLineItem(index, itemName: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: item.unit,
              decoration: const InputDecoration(labelText: 'Birim', isDense: true),
              onChanged: (v) => _updateLineItem(index, unit: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: item.quantity,
              decoration: const InputDecoration(labelText: 'Miktar', isDense: true),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => _updateLineItem(index, quantity: v),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: item.unitPrice,
              decoration: const InputDecoration(labelText: 'B.Fiyat', isDense: true),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => _updateLineItem(index, unitPrice: v),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 80,
            child: Text(_currency.format(item.totalValue), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12)),
          ),
          IconButton(icon: const Icon(Icons.close, size: 16), onPressed: () => _removeLineItem(index)),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(_currency.format(value), style: style),
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
