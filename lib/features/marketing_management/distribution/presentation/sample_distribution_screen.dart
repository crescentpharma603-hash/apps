import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../networks/api_acess.dart';
import '../../../../common_wigdets/app_toast.dart';
import 'model/distribution_models.dart';
import '../../pos/presentation/model/pos_models.dart';

class _SampleItemEntry {
  final ProductModel product;
  String batchNumber;
  int quantity;

  _SampleItemEntry({
    required this.product,
    this.batchNumber = '',
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() => {
        "productId": product.id,
        "batchNumber": batchNumber,
        "quantity": quantity,
      };
}

class SampleDistributionScreen extends StatefulWidget {
  const SampleDistributionScreen({super.key});

  @override
  State<SampleDistributionScreen> createState() =>
      _SampleDistributionScreenState();
}

class _SampleDistributionScreenState extends State<SampleDistributionScreen> {
  DoctorModel? _selectedDoctor;
  WarehouseModel? _selectedWarehouse;
  ProductModel? _selectedProduct;

  final List<_SampleItemEntry> _sampleItems = [];
  final _notesController = TextEditingController();

  final _doctorSearchController = TextEditingController();
  final _productSearchController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _batchController = TextEditingController();

  Timer? _debounce;
  bool _showDoctorResults = false;
  bool _showProductResults = false;

  @override
  void initState() {
    super.initState();
    getDoctorsRx.fetchDoctors();
    getWarehousesRx.fetchWarehouses();
    getDoctorSamplesRx.fetchMySamples();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _doctorSearchController.dispose();
    _productSearchController.dispose();
    _qtyController.dispose();
    _batchController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ───────────────────── Search Helpers ─────────────────────

  void _searchDoctors(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        getDoctorsRx.fetchDoctors(searchQuery: query);
        setState(() => _showDoctorResults = true);
      }
    });
  }

  void _searchProducts(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        getProductsRx.fetchProducts(searchQuery: query);
        setState(() => _showProductResults = true);
      }
    });
  }

  void _selectDoctor(DoctorModel doctor) {
    setState(() {
      _selectedDoctor = doctor;
      _doctorSearchController.text = doctor.name ?? '';
      _showDoctorResults = false;
    });
  }

  void _selectProduct(ProductModel product) {
    setState(() {
      _selectedProduct = product;
      _productSearchController.text = product.name ?? '';
      _showProductResults = false;
    });
  }

  // ───────────────────── Sample Items ─────────────────────

  void _addSampleItem() {
    if (_selectedProduct == null) return;
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final batch = _batchController.text.trim();
    if (qty <= 0 || batch.isEmpty) {
      AppToast.error('Please enter a valid quantity and batch number');
      return;
    }

    setState(() {
      _sampleItems.add(_SampleItemEntry(
        product: _selectedProduct!,
        batchNumber: batch,
        quantity: qty,
      ));
      _productSearchController.clear();
      _selectedProduct = null;
      _qtyController.text = '1';
      _batchController.clear();
    });
  }

  void _removeSampleItem(int index) {
    setState(() => _sampleItems.removeAt(index));
  }

  void _clearForm() {
    setState(() {
      _selectedDoctor = null;
      _doctorSearchController.clear();
      _selectedProduct = null;
      _productSearchController.clear();
      _qtyController.text = '1';
      _batchController.clear();
      _sampleItems.clear();
      _notesController.clear();
    });
    _selectedWarehouse = null;
  }

  // ───────────────────── API: Add New Doctor ─────────────────────

  Future<void> _addNewDoctor(Map<String, dynamic> data) async {
    EasyLoading.show(status: 'Adding Doctor...');
    try {
      await postDoctorRx.addDoctor(data);
      final doctor = await postDoctorRx.getDoctor.first;
      EasyLoading.dismiss();
      AppToast.success(
        'Doctor ${doctor.name ?? 'added'} registered successfully!',
      );
      _selectDoctor(doctor);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      // Error already handled by handleErrorWithReturn
    } finally {
      EasyLoading.dismiss();
    }
  }

  // ───────────────────── API: Issue Sample ─────────────────────

  Future<void> _issueSample() async {
    if (_selectedDoctor == null) {
      AppToast.error('Please select a doctor');
      return;
    }
    if (_selectedWarehouse == null) {
      AppToast.error('Please select a warehouse');
      return;
    }
    if (_sampleItems.isEmpty) {
      AppToast.error('Please add at least one product');
      return;
    }

    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final data = {
      "doctorId": _selectedDoctor!.id,
      "warehouseId": _selectedWarehouse!.id,
      "distributionDate": dateStr,
      "notes": _notesController.text.trim(),
      "items": _sampleItems.map((e) => e.toJson()).toList(),
    };

    EasyLoading.show(status: 'Issuing Sample...');
    try {
      await postDoctorSampleRx.issueSample(data);
      final sample = await postDoctorSampleRx.getSample.first;
      EasyLoading.dismiss();
      AppToast.success(
        'Sample ${sample.distributionNumber ?? 'issued'} for ${sample.doctorName ?? ''}!',
      );
      _clearForm();
      getDoctorSamplesRx.fetchMySamples();
    } catch (e) {
      // Error already handled by handleErrorWithReturn
    } finally {
      EasyLoading.dismiss();
    }
  }

  // ───────────────────── Dialog: Add New Doctor ─────────────────────

  void _showAddDoctorDialog() {
    final _nameCtrl = TextEditingController();
    final _degreesCtrl = TextEditingController();
    final _specialtyCtrl = TextEditingController();
    final _bmdcCtrl = TextEditingController();
    final _chamberCtrl = TextEditingController();
    final _addressCtrl = TextEditingController();
    final _phoneCtrl = TextEditingController();
    String _visitingShift = 'MORNING';

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add New Doctor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDialogTextField(_nameCtrl, 'Doctor Name'),
                const SizedBox(height: 8),
                _buildDialogTextField(_degreesCtrl, 'Degrees'),
                const SizedBox(height: 8),
                _buildDialogTextField(_specialtyCtrl, 'Specialty'),
                const SizedBox(height: 8),
                _buildDialogTextField(_bmdcCtrl, 'BMDC Reg. Number'),
                const SizedBox(height: 8),
                _buildDialogTextField(
                    _chamberCtrl, 'Chamber / Hospital Name'),
                const SizedBox(height: 8),
                _buildDialogTextField(_addressCtrl, 'Address'),
                const SizedBox(height: 8),
                _buildDialogTextField(_phoneCtrl, 'Phone',
                    keyboardType: TextInputType.phone),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _visitingShift,
                  decoration: const InputDecoration(
                    labelText: 'Visiting Shift',
                    border: OutlineInputBorder(),
                  ),
                  items: ['MORNING', 'EVENING']
                      .map((s) => DropdownMenuItem(
                          value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) =>
                      setDialogState(() => _visitingShift = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_nameCtrl.text.trim().isEmpty) {
                  AppToast.error('Doctor name is required');
                  return;
                }
                Navigator.pop(context);
                _addNewDoctor({
                  "name": _nameCtrl.text.trim(),
                  "degrees": _degreesCtrl.text.trim(),
                  "specialty": _specialtyCtrl.text.trim(),
                  "bmdcRegNumber": _bmdcCtrl.text.trim(),
                  "chamberOrHospitalName": _chamberCtrl.text.trim(),
                  "address": _addressCtrl.text.trim(),
                  "visitingShift": _visitingShift,
                  "phone": _phoneCtrl.text.trim(),
                });
              },
              child: const Text('Save Doctor'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogTextField(
    TextEditingController ctrl,
    String label, {
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  // ───────────────────── Build UI ─────────────────────

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sample Distribution'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final futures = <Future<dynamic>>[
            getDoctorsRx.fetchDoctors(),
            getWarehousesRx.fetchWarehouses(),
            getProductsRx.fetchProducts(),
            getDoctorSamplesRx.fetchMySamples(),
          ];
          await Future.wait(futures);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- STEP 1: Doctor Selection ---
              _buildDoctorSection(),
              const SizedBox(height: 24),

              // --- STEP 2: Product Selection ---
              _buildProductSection(),
              const SizedBox(height: 24),

              // --- Selected Sample Items ---
              if (_sampleItems.isNotEmpty) _buildSampleItems(),
              const SizedBox(height: 24),

              // --- Warehouse + Notes ---
              _buildWarehouseDropdown(),
              const SizedBox(height: 16),
              _buildNotesField(),
              const SizedBox(height: 16),

              // --- STEP 3: Submit ---
              _buildIssueButton(),
              const SizedBox(height: 32),

              // --- Distribution History ---
              _buildHistoryList(),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────── UI Sections ─────────────────────

  Widget _buildDoctorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step 1: Select Doctor',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _doctorSearchController,
                decoration: InputDecoration(
                  labelText: 'Search Doctor',
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (query) {
                  if (query.isEmpty) {
                    setState(() {
                      _showDoctorResults = false;
                    });
                  } else {
                    _searchDoctors(query);
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add, color: Colors.blue),
              onPressed: _showAddDoctorDialog,
              tooltip: 'Add New Doctor',
            ),
          ],
        ),
        if (_showDoctorResults)
          StreamBuilder<List<DoctorModel>>(
            stream: getDoctorsRx.getDoctorsData,
            builder: (context, snapshot) {
              final doctors = snapshot.data ?? [];
              if (doctors.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('No doctors found.'),
                );
              }
              return Container(
                height: 180,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: doctors.length,
                  itemBuilder: (context, index) {
                    final d = doctors[index];
                    return ListTile(
                      title: Text(d.name ?? 'Unknown'),
                      subtitle: Text(
                        '${d.specialty ?? ''} • ${d.chamberOrHospitalName ?? ''}',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      onTap: () => _selectDoctor(d),
                    );
                  },
                ),
              );
            },
          ),
        if (_selectedDoctor != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: Colors.green, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dr. ${_selectedDoctor!.name ?? 'Unknown'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.clear,
                      color: Colors.red, size: 20),
                  onPressed: () {
                    setState(() {
                      _selectedDoctor = null;
                      _doctorSearchController.clear();
                      _showDoctorResults = false;
                    });
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildProductSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Step 2: Add Sample Products',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _productSearchController,
          decoration: InputDecoration(
            labelText: 'Search Product',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
          ),
          onChanged: (query) {
            if (query.isEmpty) {
              setState(() {
                _showProductResults = false;
                _selectedProduct = null;
              });
            } else {
              _searchProducts(query);
            }
          },
        ),
        if (_showProductResults)
          StreamBuilder<List<ProductModel>>(
            stream: getProductsRx.getProductsData,
            builder: (context, snapshot) {
              final products = snapshot.data ?? [];
              if (products.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('No products found.'),
                );
              }
              return Container(
                height: 180,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final p = products[index];
                    return ListTile(
                      title: Text(p.name ?? 'Unknown'),
                      subtitle: Text(
                        '${p.genericName ?? ''} • ৳${p.sellingPrice ?? '0'}',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      onTap: () => _selectProduct(p),
                    );
                  },
                ),
              );
            },
          ),
        if (_selectedProduct != null) _buildSampleItemInput(),
      ],
    );
  }

  Widget _buildSampleItemInput() {
    final p = _selectedProduct!;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              p.name ?? 'Product',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _qtyController,
              decoration: InputDecoration(
                labelText: 'Quantity',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.format_list_numbered),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _batchController,
              decoration: InputDecoration(
                labelText: 'Batch Number',
                hintText: 'e.g. BATCH-2026-A1',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.inventory_2),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _addSampleItem,
              child: const Text('Add Sample Item'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSampleItems() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Selected Sample Items',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _sampleItems.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = _sampleItems[index];
            return ListTile(
              title: Text(item.product.name ?? 'Unknown'),
              subtitle: Text(
                'Qty: ${item.quantity}  |  Batch: ${item.batchNumber}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              trailing: IconButton(
                icon:
                    const Icon(Icons.remove_circle, color: Colors.red),
                onPressed: () => _removeSampleItem(index),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildWarehouseDropdown() {
    return StreamBuilder<List<WarehouseModel>>(
      stream: getWarehousesRx.getWarehousesData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final warehouses = snapshot.data ?? [];
        if (warehouses.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: Text('No warehouses available.'),
          );
        }
        if (_selectedWarehouse == null && warehouses.isNotEmpty) {
          _selectedWarehouse = warehouses.first;
        }
        return DropdownButtonFormField<WarehouseModel>(
          value: _selectedWarehouse,
          decoration: const InputDecoration(
            labelText: 'Warehouse',
            border: OutlineInputBorder(),
          ),
          items: warehouses
              .map((w) => DropdownMenuItem(
                  value: w,
                  child: Text(w.name ?? w.code ?? 'Warehouse')))
              .toList(),
          onChanged: (val) => setState(() => _selectedWarehouse = val),
        );
      },
    );
  }

  Widget _buildNotesField() {
    return TextField(
      controller: _notesController,
      maxLines: 3,
      decoration: InputDecoration(
        labelText: 'Notes',
        hintText: 'e.g. Evening chamber sample issue',
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _buildIssueButton() {
    final isEnabled = _sampleItems.isNotEmpty;

    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: isEnabled ? _issueSample : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
        ),
        child: const Text(
          'Issue Sample',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
    );
  }
  Widget _buildHistoryList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Distribution History',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, size: 20),
              onPressed: () {
                getDoctorSamplesRx.fetchMySamples();
                AppToast.info('Refreshing...');
              },
              tooltip: 'Refresh',
            ),
          ],
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<DoctorSampleModel>>(
          stream: getDoctorSamplesRx.getSamplesData,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 8),
                    Text(
                      'Error loading history',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => getDoctorSamplesRx.fetchMySamples(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            final samples = snapshot.data ?? [];
            if (samples.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(Icons.inbox, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text(
                      'No sample distributions yet',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: samples.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final s = samples[index];
                final itemCount = s.items?.length ?? 0;
                return ExpansionTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.medical_services, color: Colors.white),
                    backgroundColor: Colors.purple,
                  ),
                  title: Text(s.doctorName ?? 'Unknown Doctor'),
                  subtitle: Text(
                    '${s.distributionNumber ?? ''} • ${s.distributionDate ?? ''}'
                        '\n${s.doctorSpecialty ?? ''}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Distribution #: ${s.distributionNumber ?? 'N/A'}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          itemCount > 0
                              ? ListView.separated(
                            shrinkWrap: true,
                            physics:
                            const NeverScrollableScrollPhysics(),
                            itemCount: itemCount,
                            separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                            itemBuilder: (context, i) {
                              final item = s.items![i];
                              return ListTile(
                                title: Text(
                                    item.productName ?? 'Unknown'),
                                subtitle: Text(
                                  'Batch: ${item.batchNumber ?? ''}',
                                  style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12),
                                ),
                                trailing: Text(
                                  'Qty: ${item.quantity ?? 0}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              );
                            },
                          )
                              : Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8),
                            child: Text(
                              'No items in this distribution.',
                              style: TextStyle(
                                  color: Colors.grey.shade500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}
