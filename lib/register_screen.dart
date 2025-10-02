import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

// --- API Configuration ---
class ApiConfig {
  static const String baseUrl = 'https://flutter-amr.noviindus.in/api';
  static const String patientUpdateUrl = '$baseUrl/PatientUpdate';
}

// --- Styling Constants (Matching the green theme) ---
const Color kPrimaryColor = Color(0xFF044b2f);
const Color kInputFillColor = Color(0xFFf0f3f6);
const TextStyle kLabelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black54);
const double kInputHeight = 48.0;
const double kInputRadius = 8.0;

// --- 1. Register Screen (Main Form) ---

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // --- Controllers ---
  final TextEditingController _nameController = TextEditingController(text: 'Sdfsdf');
  final TextEditingController _whatsappController = TextEditingController(text: '32453242');
  final TextEditingController _addressController = TextEditingController(text: 'sdfsdf');
  final TextEditingController _totalAmountController = TextEditingController(text: '500.00');
  final TextEditingController _discountController = TextEditingController(text: '0.00');
  final TextEditingController _advanceController = TextEditingController(text: '33.00');
  final TextEditingController _balanceController = TextEditingController(text: '467.00');
  final TextEditingController _dateController = TextEditingController(text: '17/10/2025');

  // --- State Variables ---
  String? _selectedLocation;
  String? _selectedBranch = '163';
  String _paymentOption = 'Cash';
  String _selectedHour = '12';
  String _selectedMinute = '33';
  bool _isLoading = false;

  // --- Treatment State (To be populated by AddTreatmentsModal) ---
  int maleCount = 2;
  int femaleCount = 2;
  String treatmentName = 'Couple Combo Package is...';


  @override
  void initState() {
    super.initState();
    _discountController.addListener(_updateBalance);
    _advanceController.addListener(_updateBalance);
  }

  @override
  void dispose() {
    _discountController.removeListener(_updateBalance);
    _advanceController.removeListener(_updateBalance);
    _nameController.dispose();
    _whatsappController.dispose();
    _addressController.dispose();
    _totalAmountController.dispose();
    _discountController.dispose();
    _advanceController.dispose();
    _balanceController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  // --- Logic ---

  void _updateBalance() {
    double total = double.tryParse(_totalAmountController.text) ?? 0.0;
    double discount = double.tryParse(_discountController.text) ?? 0.0;
    double advance = double.tryParse(_advanceController.text) ?? 0.0;

    double balance = total - discount - advance;

    setState(() {
      _balanceController.text = balance.toStringAsFixed(2);
    });
  }

  // Uses showDialog for a floating pop-up
  void _showAddTreatmentsDialog() async {
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (BuildContext context) {
        // Use Dialog wrapper for the floating pop-up look
        return const Dialog(
          // Padding to keep the dialog from hitting screen edges
          insetPadding: EdgeInsets.all(24),
          // Match the rounded corners of the app design
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
          // The modal content itself
          child: AddTreatmentsModal(),
        );
      },
    );

    if (result != null) {
      setState(() {
        maleCount = result['male'] ?? 0;
        femaleCount = result['female'] ?? 0;
      });
      _updateBalance();
    }
  }

  Future<void> _submitPatientUpdate() async {
    if (_isLoading) return;

    // Validation
    if (_nameController.text.trim().isEmpty) {
      _showErrorSnackBar('Please enter patient name');
      return;
    }
    if (_whatsappController.text.trim().isEmpty) {
      _showErrorSnackBar('Please enter WhatsApp number');
      return;
    }
    if (_addressController.text.trim().isEmpty) {
      _showErrorSnackBar('Please enter address');
      return;
    }
    if (_selectedBranch == null) {
      _showErrorSnackBar('Please select a branch');
      return;
    }

    final double totalAmount = double.tryParse(_totalAmountController.text) ?? 0.0;
    final double discountAmount = double.tryParse(_discountController.text) ?? 0.0;
    final double advanceAmount = double.tryParse(_advanceController.text) ?? 0.0;
    final double balanceAmount = totalAmount - discountAmount - advanceAmount;

    final String dateAndTime = '${_dateController.text} $_selectedHour:$_selectedMinute:00';

    final Map<String, dynamic> requestBody = {
      'name': _nameController.text,
      'excecutive': 'sssssss',
      'payment': _paymentOption,
      'phone': _whatsappController.text,
      'address': _addressController.text,
      'total_amount': totalAmount.toStringAsFixed(2),
      'discount_amount': discountAmount.toStringAsFixed(2),
      'advance_amount': advanceAmount.toStringAsFixed(2),
      'balance_amount': balanceAmount.toStringAsFixed(2),
      'date_nd_time': dateAndTime,
      'branch': _selectedBranch,
      'treatments': '100',
      'male': maleCount > 0 ? maleCount.toString() : '',
      'female': femaleCount > 0 ? femaleCount.toString() : '',
      'id': '',
    };

    debugPrint('Submitting to PatientUpdate API: ${ApiConfig.patientUpdateUrl}');
    debugPrint('Request Body: ${jsonEncode(requestBody)}');

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.patientUpdateUrl),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Request timeout. Please check your internet connection.');
        },
      );

      debugPrint('Response Status Code: ${response.statusCode}');
      debugPrint('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Check if the response indicates success
        if (responseData['status'] == true || responseData['success'] == true) {
          _showSuccessSnackBar('Patient registered successfully!');

          // Clear form after successful submission
          _clearForm();
        } else {
          final errorMessage = responseData['message'] ?? 'Failed to register patient';
          _showErrorSnackBar(errorMessage);
        }
      } else if (response.statusCode == 401) {
        _showErrorSnackBar('Unauthorized. Please login again.');
      } else if (response.statusCode == 422) {
        final responseData = jsonDecode(response.body);
        final errorMessage = responseData['message'] ?? 'Validation error occurred';
        _showErrorSnackBar(errorMessage);
      } else {
        _showErrorSnackBar('Server error: ${response.statusCode}');
      }
    } on TimeoutException catch (e) {
      debugPrint('Timeout Error: $e');
      _showErrorSnackBar('Request timeout. Please try again.');
    } on http.ClientException catch (e) {
      debugPrint('Network Error: $e');
      _showErrorSnackBar('Network error. Please check your connection.');
    } on FormatException catch (e) {
      debugPrint('JSON Parse Error: $e');
      _showErrorSnackBar('Invalid response from server.');
    } catch (e) {
      debugPrint('Unexpected Error: $e');
      _showErrorSnackBar('An unexpected error occurred: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _whatsappController.clear();
    _addressController.clear();
    _totalAmountController.text = '0.00';
    _discountController.text = '0.00';
    _advanceController.text = '0.00';
    _balanceController.text = '0.00';
    setState(() {
      _selectedLocation = null;
      _selectedBranch = null;
      _paymentOption = 'Cash';
      maleCount = 0;
      femaleCount = 0;
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // --- UI Widgets ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          // Main Scrollable Content (No RenderFlex Overflow)
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFormGroup('Name', _nameController, hint: 'Enter your full name'),
                  _buildFormGroup('Whatsapp Number', _whatsappController, hint: 'Enter your whatsapp number', keyboardType: TextInputType.phone),
                  _buildFormGroup('Address', _addressController, hint: 'Enter your full address'),
                  _buildDropdownGroup(
                    'Location', _selectedLocation, ['Kochi', 'Thrissur'], (v) => setState(() => _selectedLocation = v),
                    hint: 'Choose your location',
                  ),
                  _buildDropdownGroup(
                    'Branch', _selectedBranch, ['163', '162'], (v) => setState(() => _selectedBranch = v),
                    hint: 'Select the branch',
                  ),
                  _buildTreatmentsSection(),
                  _buildFormGroup('Total Amount', _totalAmountController, isReadOnly: true, keyboardType: TextInputType.number),
                  _buildFormGroup('Discount Amount', _discountController, keyboardType: TextInputType.number),
                  _buildPaymentOption(),
                  _buildFormGroup('Advance Amount', _advanceController, keyboardType: TextInputType.number),
                  _buildFormGroup('Balance Amount', _balanceController, isReadOnly: true, keyboardType: TextInputType.number),
                  _buildTreatmentDate(),
                  _buildTreatmentTime(),
                  // Extra padding for the fixed bottom button
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
          // Fixed Bottom Button
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildSaveButton(),
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: const Text('Register', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 16.0),
          child: Icon(Icons.notifications_none_outlined),
        ),
      ],
    );
  }

  Widget _buildFormGroup(String label, TextEditingController controller, {String hint = '', bool isReadOnly = false, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: kLabelStyle),
          const SizedBox(height: 8),
          Container(
            height: kInputHeight,
            decoration: BoxDecoration(
              color: isReadOnly ? kInputFillColor : kInputFillColor,
              borderRadius: BorderRadius.circular(kInputRadius),
            ),
            child: TextField(
              controller: controller,
              readOnly: isReadOnly,
              keyboardType: keyboardType,
              style: TextStyle(color: isReadOnly ? Colors.black54 : Colors.black87),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12),
                hintText: hint,
                hintStyle: const TextStyle(color: Colors.black45, fontSize: 14),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownGroup(String label, String? value, List<String> items, Function(String?) onChanged, {String hint = ''}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: kLabelStyle),
          const SizedBox(height: 8),
          Container(
            height: kInputHeight,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            decoration: BoxDecoration(
              color: kInputFillColor,
              borderRadius: BorderRadius.circular(kInputRadius),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: value,
                hint: Text(hint, style: const TextStyle(color: Colors.black45, fontSize: 14)),
                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black54),
                onChanged: onChanged,
                items: items.map<DropdownMenuItem<String>>((String item) {
                  return DropdownMenuItem<String>(
                    value: item,
                    child: Text(item, style: const TextStyle(color: Colors.black87)),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreatmentsSection() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Treatments', style: kLabelStyle),
          const SizedBox(height: 8),
          // Treatment Display Card
          if (maleCount > 0 || femaleCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                decoration: BoxDecoration(
                  color: kInputFillColor,
                  borderRadius: BorderRadius.circular(kInputRadius),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '1. $treatmentName',
                            style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _buildPill('Male', maleCount),
                              const SizedBox(width: 16),
                              _buildPill('Female', femaleCount),
                            ],
                          )
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() {
                        maleCount = 0;
                        femaleCount = 0;
                        _updateBalance();
                      }),
                      child: const Icon(Icons.close, color: Colors.redAccent, size: 20),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _showAddTreatmentsDialog,
                      child: const Icon(Icons.edit, color: kPrimaryColor, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          // Add Treatments Button
          ElevatedButton.icon(
            onPressed: _showAddTreatmentsDialog,
            icon: const Icon(Icons.add, color: kPrimaryColor),
            label: const Text('Add Treatments', style: TextStyle(fontWeight: FontWeight.bold, color: kPrimaryColor)),
            style: ElevatedButton.styleFrom(
              backgroundColor: kInputFillColor,
              minimumSize: const Size(double.infinity, kInputHeight),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kInputRadius)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPill(String label, int count) {
    if (count == 0) return const SizedBox.shrink();
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: label == 'Male' ? Colors.blue.shade100 : Colors.pink.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(label, style: TextStyle(color: label == 'Male' ? Colors.blue.shade800 : Colors.pink.shade800, fontSize: 12)),
        ),
        const SizedBox(width: 4),
        Text('$count', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildPaymentOption() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Option', style: kLabelStyle),
          Row(
            children: ['Cash', 'Card', 'UPI'].map((String option) {
              return Expanded(
                child: Row(
                  children: [
                    Radio<String>(
                      value: option,
                      groupValue: _paymentOption,
                      onChanged: (String? newValue) => setState(() => _paymentOption = newValue!),
                      activeColor: kPrimaryColor,
                      visualDensity: VisualDensity.compact,
                    ),
                    Text(option, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTreatmentDate() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Treatment Date', style: kLabelStyle),
          const SizedBox(height: 8),
          Container(
            height: kInputHeight,
            decoration: BoxDecoration(
              color: kInputFillColor,
              borderRadius: BorderRadius.circular(kInputRadius),
            ),
            child: TextField(
              controller: _dateController,
              readOnly: true,
              onTap: () => debugPrint('Date picker opened'),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 12),
                hintText: 'DD/MM/YYYY',
                border: InputBorder.none,
                suffixIcon: Icon(Icons.calendar_today_outlined, color: Colors.black54, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreatmentTime() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Treatment Time', style: kLabelStyle),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildTimeDropdown('Hour', _selectedHour, List.generate(12, (index) => (index + 1).toString().padLeft(2, '0')), (v) => setState(() => _selectedHour = v!))),
              const SizedBox(width: 16),
              Expanded(child: _buildTimeDropdown('Minutes', _selectedMinute, List.generate(60, (index) => index.toString().padLeft(2, '0')), (v) => setState(() => _selectedMinute = v!))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeDropdown(String hint, String value, List<String> items, Function(String?) onChanged) {
    return Container(
      height: kInputHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      decoration: BoxDecoration(
        color: kInputFillColor,
        borderRadius: BorderRadius.circular(kInputRadius),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: Text(hint, style: const TextStyle(fontSize: 14)),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black54),
          onChanged: onChanged,
          items: items.map<DropdownMenuItem<String>>((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item, style: const TextStyle(color: Colors.black87)),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: EdgeInsets.only(left: 16.0, right: 16.0, bottom: MediaQuery.of(context).padding.bottom + 16.0, top: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitPatientUpdate,
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kInputRadius)),
          elevation: 4,
          disabledBackgroundColor: kPrimaryColor.withOpacity(0.5),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeWidth: 3,
                ),
              )
            : const Text(
                'Save',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }
}

// --- 2. Add Treatments Modal (Floating Pop-up Dialog) ---

class AddTreatmentsModal extends StatefulWidget {
  const AddTreatmentsModal({super.key});

  @override
  State<AddTreatmentsModal> createState() => _AddTreatmentsModalState();
}

class _AddTreatmentsModalState extends State<AddTreatmentsModal> {
  int _maleCount = 0;
  int _femaleCount = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          const Text('Choose Treatment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          // Dropdown
          _buildTreatmentDropdown(),
          const SizedBox(height: 24),
          // Add Patients Section
          const Text('Add Patients', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          // Male Counter
          _buildPatientCounter('Male', _maleCount, (count) => setState(() => _maleCount = count)),
          const SizedBox(height: 16),
          // Female Counter
          _buildPatientCounter('Female', _femaleCount, (count) => setState(() => _femaleCount = count)),
          const SizedBox(height: 32),
          // Save Button
          ElevatedButton(
            onPressed: () {
              // Return the selected counts to the main screen
              Navigator.pop(context, {'male': _maleCount, 'female': _femaleCount});
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimaryColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kInputRadius)),
              elevation: 4,
            ),
            child: const Text('Save', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildTreatmentDropdown() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: kInputFillColor,
        borderRadius: BorderRadius.circular(kInputRadius),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: 'Panchakarma', // Mock value
          hint: const Text('Choose preferred treatment', style: TextStyle(color: Colors.black45, fontSize: 14)),
          icon: const Icon(Icons.keyboard_arrow_down, color: kPrimaryColor),
          onChanged: (String? newValue) {
            // Handle selection
          },
          items: ['Panchakarma', 'Abhyanga', 'Shirodhara'].map<DropdownMenuItem<String>>((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPatientCounter(String label, int count, Function(int) onCountChanged) {
    return Row(
      children: [
        // Label Box
        Expanded(
          flex: 2,
          child: Container(
            height: 50,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(kInputRadius),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ),
        const SizedBox(width: 16),
        // Counter Controls
        Expanded(
          flex: 3,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Minus Button
              _buildCounterButton(Icons.remove, () {
                if (count > 0) onCountChanged(count - 1);
              }),
              // Count Display
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: kInputFillColor,
                  borderRadius: BorderRadius.circular(kInputRadius),
                ),
                child: Text('$count', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              // Plus Button
              _buildCounterButton(Icons.add, () => onCountChanged(count + 1)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCounterButton(IconData icon, VoidCallback onPressed) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.circular(kInputRadius),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(kInputRadius),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}
