import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart';

class ProductRequestItem {
  int productId = 0;
  int quantity = 0;
  String reason = "";

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'quantity': quantity,
    'reason': reason,
  };
}

class ProductRequestScreen extends StatefulWidget {
  @override
  State<ProductRequestScreen> createState() => _ProductRequestScreenState();
}

class _ProductRequestScreenState extends State<ProductRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<ProductRequestItem> _requests = [ProductRequestItem()];
  bool _isLoading = false;
  bool _isFetchingProducts = false;
  bool _isFetchingJobs = false;

  // Previous requests
  List<dynamic> _previousRequests = [];
  bool _isLoadingPrevious = false;

  // For job selection
  String? _jobType;
  int? _jobId;
  List<dynamic> _jobs = [];
  List<dynamic> _products = [];

  @override
  void initState() {
    super.initState();
    _fetchPreviousRequests();
  }

  Future<void> _fetchPreviousRequests() async {
    setState(() {
      _isLoadingPrevious = true;
      _previousRequests = [];
    });
    try {
      final token = Get.find<AuthController>().token;
      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/product-requests'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _previousRequests = data['data'] ?? [];
        });
      } else {
        throw Exception('Failed to fetch previous requests');
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to load previous requests: $e");
    } finally {
      setState(() => _isLoadingPrevious = false);
    }
  }

  Future<void> _fetchJobs(String type) async {
    setState(() {
      _isFetchingJobs = true;
      _jobs = [];
      _jobId = null;
      _products = [];
    });
    try {
      final token = Get.find<AuthController>().token;
      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/my-jobs/$type'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _jobs = data['data'];
        });
      } else {
        throw Exception('Failed to fetch jobs');
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to load jobs: $e");
    } finally {
      setState(() => _isFetchingJobs = false);
    }
  }

  Future<void> _fetchProducts() async {
    if (_jobType == null || _jobId == null) return;
    setState(() {
      _isFetchingProducts = true;
      _products = [];
    });
    try {
      final token = Get.find<AuthController>().token;
      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/jobs/$_jobType/$_jobId/products'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _products = data['data'];
        });
      } else {
        throw Exception('Failed to fetch products');
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to load products: $e");
    } finally {
      setState(() => _isFetchingProducts = false);
    }
  }

@override
Widget build(BuildContext context) {
  final theme = Theme.of(context);

  return Scaffold(
    appBar: AppBar(
      title: const Text("Product Request", style: TextStyle(fontWeight: FontWeight.bold)),
      centerTitle: true,
      elevation: 0,
    ),
    body: LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        return SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: availableHeight,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // PREVIOUS REQUESTS UI
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text("My Previous Product Requests",
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
                    ),
                    child: _buildPreviousRequests(),
                  ),
                  SizedBox(height: 18),
                  _buildJobTypeDropdown(theme),
                  SizedBox(height: 16),
                  _isFetchingJobs 
                      ? _buildLoadingShimmer(height: 60)
                      : _buildJobDropdown(theme),
                  SizedBox(height: 16),
                  Flexible(
                    child: _isFetchingProducts
                        ? _buildLoadingShimmer()
                        : _buildProductRequestsList(),
                  ),
                  _buildActionButtons(),
                  SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

// --- PREVIOUS REQUESTS GROUPED BY JOB TYPE/JOB ---
Widget _buildPreviousRequests() {
  if (_isLoadingPrevious) {
    return _buildLoadingShimmer(height: 60);
  }
  if (_previousRequests.isEmpty) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: Text(
        "No previous product requests found.",
        style: Theme.of(context).textTheme.bodyMedium,
        textAlign: TextAlign.center,
      ),
    );
  }

  // Group by job_type/job_id
  Map<String, List<dynamic>> grouped = {};
  for (var req in _previousRequests) {
    String groupKey = "${req['job_type'] ?? ''} #${req['job_id']}";
    if (!grouped.containsKey(groupKey)) grouped[groupKey] = [];
    grouped[groupKey]!.add(req);
  }

  return ExpansionPanelList.radio(
    elevation: 1,
    expandedHeaderPadding: EdgeInsets.zero,
    children: grouped.entries.map((entry) {
      final jobType = entry.key.split(' #').first;
      final jobId = entry.key.split(' #').last;
      final requests = entry.value;

      return ExpansionPanelRadio(
        value: entry.key,
        headerBuilder: (context, isOpen) => ListTile(
          title: Text(
            "${jobType.toUpperCase()} - Job #$jobId",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          trailing: Text("${requests.length} request(s)"),
        ),
        body: Column(
          children: requests.map((req) {
            final product = req['product'] ?? {};
            return ListTile(
              dense: true,
              leading: Icon(Icons.inventory_2, color: Colors.teal),
              title: Text("${product['name'] ?? 'Product #${req['product_id']}'}"),
              subtitle: Text(
                  "Qty: ${req['quantity']}\nStatus: ${req['status']?.toUpperCase() ?? 'N/A'}"),
              trailing: Text(
                  "${req['created_at'] != null ? req['created_at'].toString().substring(0, 10) : ''}",
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              isThreeLine: true,
            );
          }).toList(),
        ),
      );
    }).toList(),
  );
}

// --- FORM WIDGETS ---

  Widget _buildJobTypeDropdown(ThemeData theme) {
    return DropdownButtonFormField<String>(
      value: _jobType,
      decoration: InputDecoration(
        labelText: "Job Type",
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        filled: true,
        fillColor: theme.cardColor,
      ),
      items: [
        DropdownMenuItem(
          value: 'periodic',
          child: Text('Periodic', style: theme.textTheme.bodyMedium),
        ),
        DropdownMenuItem(
          value: 'adhoc',
          child: Text('Adhoc', style: theme.textTheme.bodyMedium),
        ),
        DropdownMenuItem(
          value: 'jobrequest',
          child: Text('JobRequest', style: theme.textTheme.bodyMedium),
        ),
      ],
      onChanged: (type) {
        setState(() {
          _jobType = type;
          _jobId = null;
          _products = [];
        });
        _fetchJobs(type!);
      },
      validator: (v) => v == null ? "Select job type" : null,
      style: theme.textTheme.bodyMedium,
      dropdownColor: theme.cardColor,
      borderRadius: BorderRadius.circular(12),
      icon: Icon(Icons.arrow_drop_down, color: theme.iconTheme.color),
    );
  }

  Widget _buildJobDropdown(ThemeData theme) {
    return DropdownButtonFormField<int>(
      value: _jobId,
      decoration: InputDecoration(
        labelText: "Job",
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        filled: true,
        fillColor: theme.cardColor,
      ),
      items: _jobs
          .map((job) => DropdownMenuItem<int>(
                value: job['id'],
                child: Text(
                  "${job['description'] ?? job['work_order_number'] ?? job['id']}",
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ))
          .toList(),
      onChanged: (id) {
        setState(() {
          _jobId = id;
          _requests.clear();
          _requests.add(ProductRequestItem());
        });
        _fetchProducts();
      },
      validator: (v) => v == null ? "Select job" : null,
      style: theme.textTheme.bodyMedium,
      dropdownColor: theme.cardColor,
      borderRadius: BorderRadius.circular(12),
      icon: Icon(Icons.arrow_drop_down, color: theme.iconTheme.color),
    );
  }

Widget _buildProductRequestsList() {
  return _requests.isEmpty
      ? Center(
          child: Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text(
              "Add products to your request",
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        )
      : ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: _requests.length,
          itemBuilder: (context, index) => _buildRequestItem(_requests[index], index),
        );
}

  Widget _buildRequestItem(ProductRequestItem item, int index) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor.withOpacity(0.1)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProductDropdown(item, index, theme),
            SizedBox(height: 16),
            TextFormField(
              decoration: InputDecoration(
                labelText: "Quantity",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) return "Enter quantity";
                final requested = int.tryParse(value) ?? 0;
                if (requested <= 0) return "Must be greater than zero";
                final selectedProduct = _products.firstWhere(
                  (p) => p['id'] == _requests[index].productId,
                  orElse: () => null,
                );
                if (selectedProduct != null) {
                  final available = int.tryParse(selectedProduct['quantity'].toString()) ?? 0;
                  if (requested > available) {
                    final unit = selectedProduct['unit'] ?? '';
                    return "Only $available $unit available";
                  }
                }
                return null;
              },
              onChanged: (value) {
                _requests[index].quantity = int.tryParse(value) ?? 0;
              },
            ),
            SizedBox(height: 16),
            TextFormField(
              decoration: InputDecoration(
                labelText: "Reason",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 2,
              validator: (value) => value == null || value.isEmpty ? "Enter reason" : null,
              onChanged: (value) {
                _requests[index].reason = value;
              },
            ),
            SizedBox(height: 16),
            if (_requests.length > 1)
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _removeRequest(index),
                ),
              ),
          ],
        ),
      ),
    );
  }

Widget _buildProductDropdown(ProductRequestItem item, int index, ThemeData theme) {
  return DropdownButtonFormField<int>(
    decoration: InputDecoration(
      labelText: "Product",
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 12),
    ),
    value: item.productId != 0 ? item.productId : null,
    isExpanded: true,
    items: _products.map((product) {
      final productName = product['name'] ?? '';
      final serial = product['serial_number'] ?? '-';

      return DropdownMenuItem<int>(
        value: product['id'],
        child: Row(
          children: [
            Flexible(
              flex: 7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    productName,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: 8),
            Flexible(
              flex: 4,
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  "Serial: $serial",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.hintColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList(),
    onChanged: (value) {
      setState(() {
        _requests[index].productId = value!;
      });
    },
    validator: (value) => value == null ? "Select a product" : null,
    style: theme.textTheme.bodyMedium,
    dropdownColor: theme.cardColor,
    borderRadius: BorderRadius.circular(12),
    icon: Icon(Icons.arrow_drop_down, color: theme.iconTheme.color),
    menuMaxHeight: 300,
  );
}


  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            icon: Icon(Icons.add),
            label: Text("Add Product"),
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _isFetchingProducts ? null : _addNewRequest,
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            icon: _isLoading 
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2, 
                      color: Colors.white))
                : Icon(Icons.save),
            label: Text("Submit Request"),
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _isLoading ? null : _submitRequests,
          ),
        ),
      ],
    );
  }

 Widget _buildLoadingShimmer({double height = 100}) {
  return ListView.builder(
    shrinkWrap: true,
    physics: NeverScrollableScrollPhysics(),
    itemCount: 3,
    itemBuilder: (_, __) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Shimmer.fromColors(
        baseColor: Theme.of(context).cardColor,
        highlightColor: Theme.of(context).highlightColor,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}

  void _addNewRequest() {
    setState(() {
      _requests.add(ProductRequestItem());
    });
  }

  void _removeRequest(int index) {
    setState(() {
      _requests.removeAt(index);
    });
  }

 Future<void> _submitRequests() async {
  if (!_formKey.currentState!.validate()) return;
  if (_jobType == null || _jobId == null) {
    Get.snackbar("Error", "Select job type and job");
    return;
  }

  setState(() => _isLoading = true);

  try {
    final token = Get.find<AuthController>().token;
    for (final req in _requests) {
      final response = await http.post(
        Uri.parse('https://clean.qldqualityclean.com.au/api/jobs/$_jobType/$_jobId/product-requests'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'product_id': req.productId,
          'job_type': _jobType,
          'job_id': _jobId,
          'quantity': req.quantity,
          'reason': req.reason,
        }),
      );

      if (response.statusCode != 200) {
        final errorData = json.decode(response.body);
        String msg = errorData['message']?.toString() ??
            errorData['error']?.toString() ??
            errorData['data']?.toString() ??
            response.body;
        throw Exception(msg.isEmpty ? "Failed to submit request" : msg);
      }
    }

    // Refresh previous requests after submitting
    await _fetchPreviousRequests();

    Get.back();
    Get.snackbar("Success", "Product request submitted successfully");
  } catch (e) {
    Get.snackbar("Error", "Failed to submit product request: $e");
  } finally {
    setState(() => _isLoading = false);
  }
}

}
