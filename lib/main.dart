import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart'; // Needed for date formatting



/// Application Color Palette
class AppColors {
  static const Color primaryGreen = Color(0xFF00662A);
  static const Color secondaryGreen = Color(0xFF6EAB42);
  static const Color darkOverlay = Color(0xAA000000);
  static const Color lightText = Colors.white;
  static const Color accentBlue = Color(0xFF1E88E5);
  static const Color inputFill = Color(0xFFF5F5F5);
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color greyBackground = Color(0xFFF5F5F5);
  static const Color detailText = Colors.black54;
  static const Color lightGreenBackground = Color(0xFFF0F5F0); // For subtle backgrounds in PDF
}

/// Application Constants
class AppConstants {
  static const String logoAssetPath = 'assets/images/logo.png';
  static const String logoSvgPath = 'assets/images/logo.svg'; // Placeholder for SVG logo
  static const String backgroundImagePath = 'assets/images/splash_bg.png';
  static const Duration splashDuration = Duration(seconds: 2);
  static const Duration navigationDelay = Duration(milliseconds: 300);
  static const String loginApiUrl = 'https://flutter-amr.noviindus.in/api/Login';
  static const String patientListApiUrl = 'https://flutter-amr.noviindus.in/api/PatientList'; // Assuming this is correct
  static const String treatmentListApiUrl = 'https://flutter-amr.noviindus.in/api/TreatmentList';
  static const String branchListApiUrl = 'https://flutter-amr.noviindus.in/api/BranchList';
  static const String patientUpdateApiUrl = 'https://flutter-amr.noviindus.in/api/PatientUpdate';
}


class Patient {
  final int id;
  final String patientName;
  final String packageName;
  final String date;
  final String attenderName;
  // Simulated fields for detailed view/PDF
  final String address;
  final String whatsappNumber;
  final DateTime bookedDate;
  final DateTime treatmentDate;
  final List<TreatmentBooking> bookedTreatments;
  final double totalAmount;
  final double discount;
  final double advance;

  Patient({
    required this.id,
    required this.patientName,
    required this.packageName,
    required this.date,
    required this.attenderName,
    this.address = 'Nadakkave, Kozhikkode',
    this.whatsappNumber = '+91 9876543210',
    required this.bookedDate,
    required this.treatmentDate,
    required this.bookedTreatments,
    required this.totalAmount,
    required this.discount,
    required this.advance,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {

    final random = Random();
    final bookedDate = DateTime.now().subtract(Duration(days: random.nextInt(30)));
    final treatmentDate = bookedDate.add(Duration(days: 1 + random.nextInt(10)));

    // Simulated treatments
    final bookedTreatments = [
      TreatmentBooking(name: 'Panchakarma', price: 230, maleCount: 4, femaleCount: 4),
      TreatmentBooking(name: 'Njavara Kizhi Treatment', price: 230, maleCount: 4, femaleCount: 4),
      TreatmentBooking(name: 'Panchakarma', price: 230, maleCount: 4, femaleCount: 6),
    ];

    double calculatedTotal = bookedTreatments.fold(0.0, (sum, t) => sum + (t.price * (t.maleCount + t.femaleCount)));

    // Simulated financial details
    double simDiscount = 500.0;
    double simAdvance = 1200.0;

    return Patient(
      id: json['id'] as int? ?? 0,
      patientName: json['name'] as String? ?? 'N/A',
      packageName: json['treatment_name'] as String? ?? 'No Package',
      date: json['date_time'] as String? ?? 'N/A', // Use raw date for display
      attenderName: json['branch'] as String? ?? 'Jithesh',
      bookedDate: bookedDate,
      treatmentDate: treatmentDate,
      bookedTreatments: bookedTreatments,
      totalAmount: calculatedTotal,
      discount: simDiscount,
      advance: simAdvance,
    );
  }
}

class TreatmentBooking {
  final String name;
  final double price;
  final int maleCount;
  final int femaleCount;

  TreatmentBooking({
    required this.name,
    required this.price,
    required this.maleCount,
    required this.femaleCount,
  });

  double get total => price * (maleCount + femaleCount);
}

class Treatment {
  final int id;
  final String name;
  final int maleCount;
  final int femaleCount;
  final double amount; // Assuming amount is part of the data

  Treatment({
    required this.id,
    required this.name,
    this.maleCount = 0,
    this.femaleCount = 0,
    this.amount = 0.0,
  });

  factory Treatment.fromJson(Map<String, dynamic> json) {
    return Treatment(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? 'Unknown Treatment',
      amount: (json['amount'] as num? ?? 0.0).toDouble(),
    );
  }

  // Helper to create a copy when updating counts in the UI
  Treatment copyWith({int? maleCount, int? femaleCount}) {
    return Treatment(
      id: id,
      name: name,
      maleCount: maleCount ?? this.maleCount,
      femaleCount: femaleCount ?? this.femaleCount,
      amount: amount,
    );
  }

  int get totalPatients => maleCount + femaleCount;
}

class Branch {
  final int id;
  final String name;

  Branch({required this.id, required this.name});

  factory Branch.fromJson(Map<String, dynamic> json) {
    return Branch(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? 'Unknown Branch',
    );
  }
}

abstract class AppRepository { Future<bool> initializeAppData(); }
class AppRepositoryImpl implements AppRepository { @override Future<bool> initializeAppData() async { await Future.delayed(const Duration(milliseconds: 500)); return true; } }
class InitAppUsecase { final AppRepository repository; InitAppUsecase({required this.repository}); Future<bool> execute() => repository.initializeAppData(); }

// --- Auth ---
abstract class AuthRepository { Future<String> login(String username, String password); }
class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<String> login(String username, String password) async {
    final response = await http.post(
      Uri.parse(AppConstants.loginApiUrl),
      headers: <String, String>{'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == true) {
        final token = data['token'];
        if (token != null && token is String && token.isNotEmpty) {
          return token;
        } else {
          throw Exception('Login successful, but token not found in response.');
        }
      } else {
        throw Exception(data['message'] ?? 'Invalid username or password.');
      }
    } else {
      throw Exception('Server error: HTTP ${response.statusCode}');
    }
  }
}
class LoginUsecase { final AuthRepository repository; LoginUsecase({required this.repository}); Future<String> execute(String username, String password) => repository.login(username, password); }

// --- Patient List ---
abstract class PatientRepository { Future<List<Patient>> fetchPatients(String token); }
class PatientRepositoryImpl implements PatientRepository {
  @override
  Future<List<Patient>> fetchPatients(String token) async {
    final response = await http.get(
      Uri.parse(AppConstants.patientListApiUrl),
      headers: <String, String>{ 'Authorization': 'Bearer $token', },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      if (data['status'] == true && data['patient'] is List) {
        final List patientsJson = data['patient'];

        if (patientsJson.isEmpty) {
          return _getSimulatedPatients();
        }

        return patientsJson.map((json) => Patient.fromJson(json)).toList();
      } else {
        throw Exception(data['message'] ?? 'Failed to load patient list.');
      }
    } else {
      throw Exception('Server error: HTTP ${response.statusCode}');
    }
  }

  List<Patient> _getSimulatedPatients() {
    // Create 3 detailed simulated patients for PDF demo purposes
    final DateTime today = DateTime.now();

    return [
      Patient(
        id: 1,
        patientName: 'Vikram Singh',
        packageName: 'Couple Combo Package (Rejuvenating)',
        date: DateFormat('dd/MM/yyyy').format(today.subtract(const Duration(days: 3))),
        attenderName: 'Jithesh',
        bookedDate: today.subtract(const Duration(days: 4)),
        treatmentDate: today.add(const Duration(hours: 4)),
        bookedTreatments: [TreatmentBooking(name: 'Panchakarma', price: 230, maleCount: 1, femaleCount: 1)],
        totalAmount: 460.0, discount: 0.0, advance: 100.0,
      ),
      Patient(
        id: 2,
        patientName: 'Priya Sharma',
        packageName: 'Single Relaxation Therapy',
        date: DateFormat('dd/MM/yyyy').format(today.subtract(const Duration(days: 1))),
        attenderName: 'Ramesh',
        bookedDate: today.subtract(const Duration(days: 2)),
        treatmentDate: today.add(const Duration(days: 1)),
        bookedTreatments: [
          TreatmentBooking(name: 'Single Therapy', price: 500, maleCount: 0, femaleCount: 1),
          TreatmentBooking(name: 'Foot Massage', price: 100, maleCount: 0, femaleCount: 1),
        ],
        totalAmount: 600.0, discount: 50.0, advance: 50.0,
      ),
      Patient(
        id: 3,
        patientName: 'Rajesh Kumar',
        packageName: 'Full Body Ayurvedic Treatment',
        date: DateFormat('dd/MM/yyyy').format(today),
        attenderName: 'Deepa',
        bookedDate: today,
        treatmentDate: today.add(const Duration(days: 7)),
        bookedTreatments: [
          TreatmentBooking(name: 'Full Body Treatment', price: 1500, maleCount: 2, femaleCount: 0),
          TreatmentBooking(name: 'Herbal Steam', price: 150, maleCount: 2, femaleCount: 2),
        ],
        totalAmount: 3300.0, discount: 300.0, advance: 1000.0,
      ),
    ];
  }
}
class FetchPatientsUsecase { final PatientRepository repository; FetchPatientsUsecase({required this.repository}); Future<List<Patient>> execute(String token) => repository.fetchPatients(token); }

// --- Treatment List ---
abstract class TreatmentRepository { Future<List<Treatment>> fetchTreatments(String token); }
class TreatmentRepositoryImpl implements TreatmentRepository {
  @override
  Future<List<Treatment>> fetchTreatments(String token) async {
    final response = await http.get(
      Uri.parse(AppConstants.treatmentListApiUrl),
      headers: <String, String>{ 'Authorization': 'Bearer $token', },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      if (data['status'] == true && data['treatments'] is List) {
        final List treatmentsJson = data['treatments'];
        return treatmentsJson.map((json) => Treatment.fromJson(json)).toList();
      } else {
        throw Exception(data['message'] ?? 'Failed to load treatment list.');
      }
    } else {
      throw Exception('Server error: HTTP ${response.statusCode}');
    }
  }
}
class FetchTreatmentsUsecase { final TreatmentRepository repository; FetchTreatmentsUsecase({required this.repository}); Future<List<Treatment>> execute(String token) => repository.fetchTreatments(token); }

// --- Branch List (Locations) ---
abstract class BranchRepository { Future<List<Branch>> fetchBranches(String token); }
class BranchRepositoryImpl implements BranchRepository {
  @override
  Future<List<Branch>> fetchBranches(String token) async {
    final response = await http.get(
      Uri.parse(AppConstants.branchListApiUrl),
      headers: <String, String>{ 'Authorization': 'Bearer $token', },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);

      if (data['status'] == true && data['branches'] is List) {
        final List branchesJson = data['branches'];
        return branchesJson.map((json) => Branch.fromJson(json)).toList();
      } else {
        throw Exception(data['message'] ?? 'Failed to load branch list.');
      }
    } else {
      throw Exception('Server error: HTTP ${response.statusCode}');
    }
  }
}
class FetchBranchesUsecase { final BranchRepository repository; FetchBranchesUsecase({required this.repository}); Future<List<Branch>> execute(String token) => repository.fetchBranches(token); }

// --- Patient Registration ---
abstract class RegistrationRepository {
  Future<void> registerPatient(String token, Map<String, String> formData, List<Treatment> selectedTreatments);
}

class RegistrationRepositoryImpl implements RegistrationRepository {
  @override
  Future<void> registerPatient(String token, Map<String, String> formData, List<Treatment> selectedTreatments) async {
    final Map<String, String> body = Map.from(formData);

    final treatmentsIds = selectedTreatments.map((t) => t.id.toString()).join(',');
    body['treatments'] = treatmentsIds;

    final maleIds = selectedTreatments.where((t) => t.maleCount > 0).map((t) => t.id.toString()).join(',');
    body['male'] = maleIds;

    final femaleIds = selectedTreatments.where((t) => t.femaleCount > 0).map((t) => t.id.toString()).join(',');
    body['female'] = femaleIds;

    body['id'] = '';

    print('Submitting to PatientUpdate API with body: $body');

    final response = await http.post(
      Uri.parse(AppConstants.patientUpdateApiUrl),
      headers: <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data['status'] == true) {
        return; // Success
      } else {
        throw Exception(data['message'] ?? 'Patient registration failed.');
      }
    } else {
      throw Exception('Server error during registration: HTTP ${response.statusCode}');
    }
  }
}

class RegisterPatientUsecase {
  final RegistrationRepository repository;
  RegisterPatientUsecase({required this.repository});
  Future<void> execute(String token, Map<String, String> formData, List<Treatment> selectedTreatments) =>
      repository.registerPatient(token, formData, selectedTreatments);
}


enum SplashState { loading, success, error }
class SplashProvider extends ChangeNotifier {
  final InitAppUsecase initAppUsecase;
  SplashState _state = SplashState.loading;
  String? _errorMessage;
  SplashProvider({required this.initAppUsecase});
  SplashState get state => _state;
  String? get errorMessage => _errorMessage;
  Future<void> loadAppInitialization() async {
    _state = SplashState.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final useCaseFuture = initAppUsecase.execute();
      final minDurationFuture = Future.delayed(AppConstants.splashDuration);
      await Future.wait([useCaseFuture, minDurationFuture]);
      _state = SplashState.success;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load: ${e.toString().contains(':') ? e.toString().split(':').last.trim() : e}';
      _state = SplashState.error;
      notifyListeners();
    }
  }
}

// --- Login Provider ---
class LoginProvider extends ChangeNotifier {
  final LoginUsecase loginUsecase;
  bool _isLoading = false;
  String? _error;
  String? _authToken;
  LoginProvider({required this.loginUsecase});
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get authToken => _authToken;
  void setError(String? message) { _error = message; notifyListeners(); }
  Future<bool> handleLogin(String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final token = await loginUsecase.execute(username, password);
      _authToken = token;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.contains('Exception:')) {
        errorMsg = errorMsg.substring(errorMsg.indexOf('Exception:') + 'Exception:'.length).trim();
      }
      _error = errorMsg;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void logout() {
    _authToken = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}

// --- Patient List Provider ---
class PatientListProvider extends ChangeNotifier {
  final FetchPatientsUsecase fetchPatientsUsecase;
  List<Patient> _patients = [];
  bool _isLoading = false;
  String? _error;
  PatientListProvider({required this.fetchPatientsUsecase});
  List<Patient> get patients => _patients;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isEmpty => _patients.isEmpty && !_isLoading && _error == null;
  Future<void> loadPatients(String token) async {
    if (_patients.isEmpty) { _isLoading = true; }
    _error = null;
    notifyListeners();
    try {
      _patients = await fetchPatientsUsecase.execute(token);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      String errorMsg = e.toString().contains('Exception:')
          ? e.toString().split('Exception:').last.trim()
          : 'Failed to fetch patients. Ensure your token is valid.';
      _error = errorMsg;
      _isLoading = false;
      _patients = [];
      notifyListeners();
    }
  }
  Future<void> refreshPatients(String token) async { await loadPatients(token); }
}

// --- Registration Data Provider ---
class RegistrationDataProvider extends ChangeNotifier {
  final FetchTreatmentsUsecase fetchTreatmentsUsecase;
  final FetchBranchesUsecase fetchBranchesUsecase;
  final RegisterPatientUsecase registerPatientUsecase;

  List<Treatment> _availableTreatments = [];
  List<Branch> _availableBranches = [];
  List<Treatment> _selectedTreatments = [];

  bool _isDataLoading = false;
  String? _dataError;
  bool _isSubmitting = false;
  String? _submitError;

  RegistrationDataProvider({
    required this.fetchTreatmentsUsecase,
    required this.fetchBranchesUsecase,
    required this.registerPatientUsecase,
  });

  List<Treatment> get availableTreatments => _availableTreatments;
  List<Branch> get availableBranches => _availableBranches;
  List<Treatment> get selectedTreatments => _selectedTreatments;
  bool get isDataLoading => _isDataLoading;
  String? get dataError => _dataError;
  bool get isSubmitting => _isSubmitting;
  String? get submitError => _submitError;

  // Calculates total amount for all selected treatments
  double get totalTreatmentCost {
    return _selectedTreatments.fold(
      0.0,
          (sum, t) => sum + (t.amount * t.totalPatients),
    );
  }

  // Initial load for treatments and branches
  Future<void> loadInitialData(String token) async {
    _isDataLoading = true;
    _dataError = null;
    notifyListeners();
    try {
      await Future.wait([
        _loadTreatments(token),
        _loadBranches(token),
      ]);
      _isDataLoading = false;
    } catch (e) {
      _dataError = 'Failed to load initial data: ${e.toString().split('Exception:').last.trim()}';
      _isDataLoading = false;
    }
    notifyListeners();
  }

  Future<void> _loadTreatments(String token) async {
    _availableTreatments = await fetchTreatmentsUsecase.execute(token);
  }

  Future<void> _loadBranches(String token) async {
    _availableBranches = await fetchBranchesUsecase.execute(token);
  }

  // Called from the Treatment selection modal
  void updateSelectedTreatments(List<Treatment> updatedList) {
    _selectedTreatments = updatedList;
    notifyListeners();
  }

  // Handle patient registration submission
  Future<bool> register(String token, Map<String, String> formData) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    try {
      await registerPatientUsecase.execute(token, formData, _selectedTreatments);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _submitError = 'Submission failed: ${e.toString().split('Exception:').last.trim()}';
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }
}

class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({required this.child, super.key});
  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          AppConstants.backgroundImagePath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
        ),
        ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
            child: Container( color: AppColors.darkOverlay, ),
          ),
        ),
        child,
      ],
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
    Future.microtask(() => _loadData());
  }

  void _loadData() async {
    final provider = context.read<SplashProvider>();
    await provider.loadAppInitialization();
    if (!mounted) return;

    if (provider.state == SplashState.success) {
      // Navigate to Login Screen after successful initialization
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SplashProvider>();
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                AppConstants.logoAssetPath,
                height: 120,
                width: 120,
                errorBuilder: (context, error, stackTrace) => const Icon(Icons.local_florist, size: 120, color: AppColors.secondaryGreen),
              ),
              const SizedBox(height: 20),
              if (provider.state == SplashState.loading)
                const CircularProgressIndicator(color: AppColors.secondaryGreen),
              if (provider.state == SplashState.error)
                Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      const Text('Initialization Error', style: TextStyle(color: Colors.red, fontSize: 18)),
                      Text(provider.errorMessage ?? 'Unknown error occurred.', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.lightText)),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: _loadData,
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                        child: const Text('Retry', style: TextStyle(color: AppColors.lightText)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _authToken;

  @override
  void initState() {
    super.initState();
    _authToken = context.read<LoginProvider>().authToken;
    if (_authToken != null) {
      Future.microtask(() => _fetchPatients());
    } else {
      context.read<PatientListProvider>()._error = 'Authentication token missing.';
    }
  }

  Future<void> _fetchPatients() async {
    if (_authToken != null) {
      await context.read<PatientListProvider>().loadPatients(_authToken!);
    }
  }

  Future<void> _refreshPatients() async {
    if (_authToken != null) {
      await context.read<PatientListProvider>().refreshPatients(_authToken!);
    }
  }

  void _navigateToRegistration() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RegisterPatientScreen()),
    );
  }

  // New navigation function to Booking Details
  void _navigateToBookingDetails(Patient patient) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookingDetailScreen(patient: patient)),
    );
  }

  // Logout functionality
  void _handleLogout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                // Clear auth token
                context.read<LoginProvider>().logout();
                // Close dialog
                Navigator.pop(context);
                // Navigate to login screen and remove all previous routes
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientListProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () {
                // Navigate back to login
                Navigator.pop(context);
              },
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.notifications_outlined, color: Colors.black),
              onPressed: () {},
            ),
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.black),
              onPressed: _handleLogout,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildSearchAndSortArea(context),
          Expanded(
            child: provider.isLoading && provider.patients.isEmpty
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
                : provider.error != null
                ? _buildErrorState(provider.error!)
                : provider.patients.isEmpty
                ? _buildEmptyState()
                : _buildPatientList(provider),
          ),
          _buildRegisterNowButton(),
        ],
      ),
    );
  }

  Widget _buildSearchAndSortArea(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search for treatments',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: AppColors.greyBackground,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () { /* Handle search action */ },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: const Text('Search', style: TextStyle(color: AppColors.lightText)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Sort by : ', style: TextStyle(fontSize: 14, color: Colors.black87)),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.inputBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: 'Date',
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primaryGreen),
                      items: <String>['Date', 'Name', 'Package']
                          .map<DropdownMenuItem<String>>((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value, style: const TextStyle(fontSize: 14)),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        // Handle sort change
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            'No patients registered yet.',
            style: TextStyle(fontSize: 18, color: Colors.black54),
          ),
          const Text(
            'Pull down to refresh.',
            style: TextStyle(fontSize: 14, color: Colors.black38),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Failed to load patient data.',
              style: TextStyle(fontSize: 18, color: Colors.black87, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Error: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.red),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _refreshPatients,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Try Again', style: TextStyle(color: AppColors.lightText)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPatientList(PatientListProvider provider) {
    return RefreshIndicator(
      onRefresh: _refreshPatients,
      color: AppColors.primaryGreen,
      child: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: provider.patients.length,
        itemBuilder: (context, index) {
          final patient = provider.patients[index];
          return _buildPatientCard(context, index + 1, patient);
        },
      ),
    );
  }

  Widget _buildPatientCard(BuildContext context, int number, Patient patient) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: () => _navigateToBookingDetails(patient), // Navigate to details screen
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$number. ${patient.patientName}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              Text(
                patient.packageName,
                style: const TextStyle(fontSize: 14, color: AppColors.secondaryGreen),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 14, color: AppColors.detailText),
                  const SizedBox(width: 4),
                  Text(patient.date, style: const TextStyle(fontSize: 14, color: AppColors.detailText)),
                  const SizedBox(width: 16),
                  const Icon(Icons.people_alt, size: 14, color: AppColors.detailText),
                  const SizedBox(width: 4),
                  Text(patient.attenderName, style: const TextStyle(fontSize: 14, color: AppColors.detailText)),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'View Booking details',
                    style: TextStyle(fontSize: 14, color: AppColors.primaryGreen),
                  ),
                  Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.primaryGreen),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterNowButton() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      width: double.infinity,
      child: SizedBox(
        height: 56,
        child: ElevatedButton(
          onPressed: _navigateToRegistration, // Navigation added here
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 5,
          ),
          child: const Text(
            'Register Now',
            style: TextStyle(
              color: AppColors.lightText,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

/// The screen for user authentication.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController(text: 'test_user');
  final TextEditingController _passwordController = TextEditingController(text: '12345678');

  void _handleLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    if (username.isEmpty || password.isEmpty) {
      context.read<LoginProvider>().setError('Please enter both username and password.');
      return;
    }
    context.read<LoginProvider>().setError(null);
    final provider = context.read<LoginProvider>();
    final success = await provider.handleLogin(username, password);
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _buildTextField(
      BuildContext context, {
        required String label,
        required TextEditingController controller,
        TextInputType keyboardType = TextInputType.text,
        bool obscureText = false,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.lightText,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: const TextStyle(color: Colors.black),
          decoration: InputDecoration(
            hintText: 'Enter your $label'.toLowerCase(),
            hintStyle: TextStyle(color: Colors.grey[500]),
            filled: true,
            fillColor: AppColors.inputFill,
            contentPadding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(color: AppColors.inputBorder, width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2.0),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoginProvider>();
    final size = MediaQuery.of(context).size;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            child: Container(
              constraints: BoxConstraints(minHeight: size.height - MediaQuery.of(context).padding.top),
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  Center(
                    child: Image.asset(
                      AppConstants.logoAssetPath,
                      height: 80,
                      width: 80,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.local_florist, size: 80, color: AppColors.secondaryGreen),
                    ),
                  ),
                  const SizedBox(height: 60),
                  const Text(
                    'Login Or Register To Book\nYour Appointments',
                    style: TextStyle(color: AppColors.lightText, fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 40),
                  _buildTextField(context, label: 'Username', controller: _usernameController, keyboardType: TextInputType.text),
                  const SizedBox(height: 24),
                  _buildTextField(context, label: 'Password', controller: _passwordController, obscureText: true),
                  if (provider.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10.0),
                      child: Text('Error: ${provider.error!}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                    ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: provider.isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 5,
                      ),
                      child: provider.isLoading
                          ? const CircularProgressIndicator(color: AppColors.lightText)
                          : const Text('Login', style: TextStyle(color: AppColors.lightText, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  SizedBox(height: max(32.0, size.height * 0.15 - 50)),
                  Center(
                    child: RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        text: 'By creating or logging into an account you are agreeing\nwith our ',
                        style: const TextStyle(color: AppColors.lightText, fontSize: 13, height: 1.4),
                        children: [
                          TextSpan(
                            text: 'Terms and Conditions',
                            style: TextStyle(color: AppColors.accentBlue, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                          ),
                          const TextSpan(text: ' and '),
                          TextSpan(
                            text: 'Privacy Policy.',
                            style: TextStyle(color: AppColors.accentBlue, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// NEW SCREEN: Booking Detail Screen (for PDF generation)
// -----------------------------------------------------------------------------

class BookingDetailScreen extends StatelessWidget {
  final Patient patient;
  const BookingDetailScreen({required this.patient, super.key});

  Future<void> _generateAndPrintPdf(Patient patient) async {
    // *************************************************************************
    // NOTE: This function provides the implementation structure for PDF
    // generation using the 'pdf' package conventions (pw. and Printing).
    // It is commented out because we cannot add the package dependencies.
    // This code block is for demonstration of the requested UI replication.
    // *************************************************************************

    /*
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          // Define primary colors for the PDF design to match the app
          final PdfColor primaryColor = PdfColor.fromInt(AppColors.primaryGreen.value);
          final PdfColor secondaryColor = PdfColor.fromInt(AppColors.secondaryGreen.value);

          // Helper for row padding
          final rowPadding = const pw.EdgeInsets.symmetric(vertical: 5);

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // --- HEADER SECTION (Logo and Clinic Info) ---
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Logo (Placeholder - requires image data in real implementation)
                  pw.Container(
                    width: 60, height: 60,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(color: secondaryColor, width: 2)
                    ),
                    child: pw.Center(
                      child: pw.Text('LOGO', style: pw.TextStyle(color: primaryColor, fontSize: 8)),
                    ),
                  ),

                  // Clinic Info
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('KUMARAKOM', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 5),
                      pw.Text('Cheepunkal P.O. Kumarakom, Kottayam, Kerala - 686563', style: pw.TextStyle(fontSize: 8)),
                      pw.Text('e-mail: unknown@gmail.com', style: pw.TextStyle(fontSize: 8)),
                      pw.Text('Mob: ${patient.whatsappNumber} | ${patient.whatsappNumber.substring(0, patient.whatsappNumber.length - 1)}ZW', style: pw.TextStyle(fontSize: 8)),
                      pw.Text('GST No: 32AABCU9603R1ZW', style: pw.TextStyle(fontSize: 8)),
                    ],
                  ),
                ],
              ),
              pw.Divider(height: 30),

              // --- PATIENT DETAILS ---
              pw.Text('Patient Details', style: pw.TextStyle(fontSize: 12, color: primaryColor, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),

              pw.Padding(
                padding: pw.EdgeInsets.only(left: 10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      children: [
                        pw.SizedBox(width: 80, child: pw.Text('Name', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.SizedBox(width: 10, child: pw.Text(':', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Expanded(child: pw.Text(patient.patientName, style: pw.TextStyle(fontSize: 9))),

                        pw.SizedBox(width: 80, child: pw.Text('Booked On', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.SizedBox(width: 10, child: pw.Text(':', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Expanded(child: pw.Text(DateFormat('dd/MM/yyyy | hh:mm a').format(patient.bookedDate), style: pw.TextStyle(fontSize: 9))),
                      ],
                    ),
                    pw.SizedBox(height: 5),

                    pw.Row(
                      children: [
                        pw.SizedBox(width: 80, child: pw.Text('Address', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.SizedBox(width: 10, child: pw.Text(':', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Expanded(child: pw.Text(patient.address, style: pw.TextStyle(fontSize: 9))),

                        pw.SizedBox(width: 80, child: pw.Text('Treatment Date', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.SizedBox(width: 10, child: pw.Text(':', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Expanded(child: pw.Text(DateFormat('dd/MM/yyyy').format(patient.treatmentDate), style: pw.TextStyle(fontSize: 9))),
                      ],
                    ),
                    pw.SizedBox(height: 5),

                    pw.Row(
                      children: [
                        pw.SizedBox(width: 80, child: pw.Text('WhatsApp Number', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.SizedBox(width: 10, child: pw.Text(':', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Expanded(child: pw.Text(patient.whatsappNumber, style: pw.TextStyle(fontSize: 9))),

                        pw.SizedBox(width: 80, child: pw.Text('Treatment Time', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.SizedBox(width: 10, child: pw.Text(':', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
                        pw.Expanded(child: pw.Text(DateFormat('hh:mm a').format(patient.treatmentDate), style: pw.TextStyle(fontSize: 9))),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              // --- TREATMENT TABLE ---
              pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
                child: pw.Table.fromTextArray(
                  headerDecoration: pw.BoxDecoration(color: PdfColors.grey100),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: primaryColor),
                  cellStyle: const pw.TextStyle(fontSize: 9),
                  headers: [
                    'Treatment',
                    'Price',
                    'Male',
                    'Female',
                    'Total',
                  ],
                  data: patient.bookedTreatments.map((t) => [
                    t.name,
                    '₹${t.price.toStringAsFixed(2)}',
                    t.maleCount.toString(),
                    t.femaleCount.toString(),
                    '₹${t.total.toStringAsFixed(2)}',
                  ]).toList(),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FlexColumnWidth(1.5),
                    2: const pw.FlexColumnWidth(1),
                    3: const pw.FlexColumnWidth(1.5),
                    4: const pw.FlexColumnWidth(1.5),
                  },
                ),
              ),

              pw.SizedBox(height: 20),

              // --- FINANCIAL SUMMARY ---
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 250,
                    child: pw.Column(
                      children: [
                        _buildSummaryRow(
                          'Total Amount',
                          '₹${patient.totalAmount.toStringAsFixed(2)}',
                          pw.FontWeight.bold,
                          PdfColors.black,
                          rowPadding
                        ),
                        _buildSummaryRow(
                          'Discount',
                          '₹${patient.discount.toStringAsFixed(2)}',
                          pw.FontWeight.normal,
                          PdfColors.black,
                          rowPadding
                        ),
                        _buildSummaryRow(
                          'Advance',
                          '₹${patient.advance.toStringAsFixed(2)}',
                          pw.FontWeight.normal,
                          PdfColors.black,
                          rowPadding
                        ),
                        pw.Divider(height: 10),
                        _buildSummaryRow(
                          'Balance',
                          '₹${(patient.totalAmount - patient.discount - patient.advance).toStringAsFixed(2)}',
                          pw.FontWeight.bold,
                          primaryColor,
                          rowPadding
                        ),
                      ],
                    )
                  )
                ]
              ),

              pw.SizedBox(height: 40),

              // --- FOOTER/MESSAGE ---
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Thank you for choosing us',
                      style: pw.TextStyle(fontSize: 14, color: primaryColor, fontWeight: pw.FontWeight.bold)
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      'Your well-being is our commitment, and we\'re honored\nyou\'ve entrusted us with your health journey',
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500)
                    ),
                    pw.SizedBox(height: 20),
                    // Signature Placeholder
                    pw.Text('Signature', style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic)),
                    pw.SizedBox(height: 40),
                    pw.Divider(height: 10),
                    pw.Text(
                      'Booking amount is non-refundable, and it\'s important to arrive on the allotted time for your treatment',
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                    )
                  ]
                )
              )

            ],
          );
        },
      ),
    );

    // Get the PDF file bytes
    // final bytes = await doc.save();

    // In a real app, you would use Printing.sharePdf or Printing.layout
    // await Printing.sharePdf(bytes: bytes, filename: 'booking_details_${patient.id}.pdf');
    */

    // --- Placeholder for Environment ---
    print('--- SIMULATED PDF GENERATION ---');
    print('PDF for Patient ID: ${patient.id} - ${patient.patientName}');
    print('Total Amount: ₹${patient.totalAmount.toStringAsFixed(2)}');
    print('PDF design is ready, but external package functionality is simulated.');
    // Show a confirmation dialog instead of generating the PDF
    if (navigatorKey.currentContext != null) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('PDF structure is defined, but printing is simulated (external package needed).'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  // --- Helper to build the summary rows for the simulated PDF structure ---
  // pw.Widget _buildSummaryRow(String label, String value, pw.FontWeight weight, PdfColor color, pw.EdgeInsets padding) {
  //   return pw.Padding(
  //     padding: padding,
  //     child: pw.Row(
  //       mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  //       children: [
  //         pw.Text(label, style: pw.TextStyle(fontWeight: weight, fontSize: 10, color: color)),
  //         pw.Text(value, style: pw.TextStyle(fontWeight: weight, fontSize: 10, color: color)),
  //       ],
  //     ),
  //   );
  // }


  @override
  Widget build(BuildContext context) {
    // Calculate financial summary for display
    final balance = patient.totalAmount - patient.discount - patient.advance;

    // Fallback widget for SVG (since Flutter doesn't support SVG asset without package)
    Widget _buildLogo() {
      return Image.asset(
        AppConstants.logoAssetPath, // Fallback to PNG
        height: 60,
        width: 60,
        errorBuilder: (context, error, stackTrace) => const Icon(Icons.spa, size: 60, color: AppColors.secondaryGreen),
      );
    }

    // UI elements to match the PDF design for display
    Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.w500, fontSize: 13, color: Colors.black87)),
            ),
            const Text(' : ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
            Expanded(
              child: Text(value, style: TextStyle(fontSize: 13, color: Colors.black54)),
            ),
          ],
        ),
      );
    }

    Widget _buildFinancialSummaryRow(String label, String value, Color color, {FontWeight weight = FontWeight.normal}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 14, fontWeight: weight, color: Colors.black87)),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: weight, color: color)),
          ],
        ),
      );
    }


    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Booking Details', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          // Button to trigger the PDF generation
          TextButton.icon(
            onPressed: () => _generateAndPrintPdf(patient),
            icon: const Icon(Icons.picture_as_pdf, color: AppColors.primaryGreen),
            label: const Text('Generate PDF', style: TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, spreadRadius: 1)],
          ),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HEADER SECTION ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLogo(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('KUMARAKOM', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      const Text('Cheepunkal P.O. Kumarakom, Kottayam, Kerala - 686563', style: TextStyle(fontSize: 10)),
                      const Text('e-mail: unknown@gmail.com', style: TextStyle(fontSize: 10)),
                      Text('Mob: ${patient.whatsappNumber} | ${patient.whatsappNumber.substring(0, patient.whatsappNumber.length - 1)}ZW', style: const TextStyle(fontSize: 10)),
                      const Text('GST No: 32AABCU9603R1ZW', style: TextStyle(fontSize: 10)),
                    ],
                  ),
                ],
              ),
              const Divider(height: 30, color: Colors.black12),

              // --- PATIENT DETAILS ---
              Text('Patient Details', style: TextStyle(fontSize: 16, color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),

              _buildDetailRow('Name', patient.patientName, isBold: true),
              _buildDetailRow('Address', patient.address),
              _buildDetailRow('WhatsApp Number', patient.whatsappNumber),
              const SizedBox(height: 5),

              // Booking and Treatment Dates
              Row(
                children: [
                  Expanded(
                    child: _buildDetailRow(
                      'Booked On',
                      DateFormat('dd/MM/yyyy | hh:mm a').format(patient.bookedDate),
                    ),
                  ),
                  Expanded(
                    child: _buildDetailRow(
                      'Treatment Date',
                      DateFormat('dd/MM/yyyy').format(patient.treatmentDate),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Expanded(child: SizedBox.shrink()), // Alignment spacer
                  Expanded(
                    child: _buildDetailRow(
                      'Treatment Time',
                      DateFormat('hh:mm a').format(patient.treatmentDate),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // --- TREATMENT TABLE ---
              Text('Treatment', style: TextStyle(fontSize: 16, color: AppColors.primaryGreen, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),

              _buildTreatmentTable(patient.bookedTreatments),

              const SizedBox(height: 30),

              // --- FINANCIAL SUMMARY ---
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 250,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        border: Border.all(color: AppColors.inputBorder),
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.lightGreenBackground
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildFinancialSummaryRow('Total Amount', '₹${patient.totalAmount.toStringAsFixed(2)}', Colors.black, weight: FontWeight.bold),
                        const Divider(height: 10, color: Colors.black12),
                        _buildFinancialSummaryRow('Discount', '₹${patient.discount.toStringAsFixed(2)}', Colors.black),
                        _buildFinancialSummaryRow('Advance', '₹${patient.advance.toStringAsFixed(2)}', Colors.black),
                        const Divider(height: 10, color: Colors.black),
                        _buildFinancialSummaryRow('Balance', '₹${balance.toStringAsFixed(2)}', AppColors.primaryGreen, weight: FontWeight.bold),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // --- FOOTER/MESSAGE ---
              Center(
                  child: Column(
                      children: [
                        Text(
                            'Thank you for choosing us',
                            style: TextStyle(fontSize: 18, color: AppColors.primaryGreen, fontWeight: FontWeight.bold)
                        ),
                        const SizedBox(height: 10),
                        const Text(
                            'Your well-being is our commitment, and we\'re honored\nyou\'ve entrusted us with your health journey',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: Colors.black54)
                        ),
                        const SizedBox(height: 20),
                        // Signature Placeholder
                        Image.network(
                          'https://placehold.co/100x40/000000/FFFFFF/png?text=Signature',
                          height: 40,
                          errorBuilder: (context, error, stackTrace) => const Text('_______________', style: TextStyle(color: Colors.black54, fontSize: 16)),
                        ),
                        const SizedBox(height: 50),
                        const Divider(height: 10),
                        const Text(
                          'Booking amount is non-refundable, and it\'s important to arrive on the allotted time for your treatment',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: Colors.black54),
                        )
                      ]
                  )
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTreatmentTable(List<TreatmentBooking> treatments) {
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder.all(color: AppColors.inputBorder),
      columnWidths: const {
        0: FlexColumnWidth(3), // Treatment
        1: FlexColumnWidth(1.5), // Price
        2: FlexColumnWidth(1), // Male
        3: FlexColumnWidth(1.5), // Female
        4: FlexColumnWidth(1.5), // Total
      },
      children: [
        // Header Row
        TableRow(
          decoration: BoxDecoration(color: AppColors.greyBackground),
          children: [
            _buildTableCell('Treatment', isHeader: true),
            _buildTableCell('Price', isHeader: true),
            _buildTableCell('Male', isHeader: true),
            _buildTableCell('Female', isHeader: true),
            _buildTableCell('Total', isHeader: true),
          ],
        ),
        // Data Rows
        ...treatments.map((t) => TableRow(
          children: [
            _buildTableCell(t.name),
            _buildTableCell('₹${t.price.toStringAsFixed(2)}'),
            _buildTableCell(t.maleCount.toString()),
            _buildTableCell(t.femaleCount.toString()),
            _buildTableCell('₹${t.total.toStringAsFixed(2)}'),
          ],
        )),
      ],
    );
  }

  Widget _buildTableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
          color: isHeader ? AppColors.primaryGreen : Colors.black87,
        ),
      ),
    );
  }
}

/// The screen for registering a new patient.
class RegisterPatientScreen extends StatefulWidget {
  const RegisterPatientScreen({super.key});

  @override
  State<RegisterPatientScreen> createState() => _RegisterPatientScreenState();
}

class _RegisterPatientScreenState extends State<RegisterPatientScreen> {
  // Controllers for form fields
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _executiveController = TextEditingController();
  final _discountController = TextEditingController(text: '0'); // Default to 0
  final _advanceController = TextEditingController(text: '0'); // Default to 0

  Branch? _selectedBranch;
  String? _selectedPaymentMode = 'Cash'; // Static payment modes
  DateTime _selectedDate = DateTime.now();

  String? _authToken;

  @override
  void initState() {
    super.initState();
    _authToken = context.read<LoginProvider>().authToken;
    // Load treatments and branches when the screen initializes
    if (_authToken != null) {
      Future.microtask(() => context.read<RegistrationDataProvider>().loadInitialData(_authToken!));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    _executiveController.dispose();
    _discountController.dispose();
    _advanceController.dispose();
    super.dispose();
  }

  // Helper to build a standard text field
  Widget _buildFormField(String label, TextEditingController controller, {TextInputType type = TextInputType.text, bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: type,
          readOnly: readOnly,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.inputFill,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: const BorderSide(color: AppColors.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: readOnly ? BorderSide.none : const BorderSide(color: AppColors.inputBorder),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // --- Treatment Selection Modal ---
  void _openTreatmentModal() async {
    final provider = context.read<RegistrationDataProvider>();

    if (provider.isDataLoading) return;

    final result = await showModalBottomSheet<List<Treatment>>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _TreatmentModal(
        availableTreatments: provider.availableTreatments,
        initialSelectedTreatments: provider.selectedTreatments,
      ),
    );

    if (result != null) {
      provider.updateSelectedTreatments(result);
    }
  }

  // --- Form Submission Logic ---
  void _submitRegistration(RegistrationDataProvider provider) async {
    if (_authToken == null) {
      provider._submitError = 'Authentication token is missing. Please log in again.';
      return;
    }

    // Basic validation
    if (_nameController.text.isEmpty ||
        _mobileController.text.isEmpty ||
        _addressController.text.isEmpty ||
        _selectedBranch == null ||
        provider.selectedTreatments.isEmpty) {
      provider._submitError = 'Please fill all required fields (Name, Mobile, Address, Location, and Treatments).';
      return;
    }

    final totalAmount = provider.totalTreatmentCost;
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    final advance = double.tryParse(_advanceController.text) ?? 0.0;
    final balance = totalAmount - discount - advance;

    // Construct form data map
    final formData = {
      'name': _nameController.text,
      'excecutive': _executiveController.text.isEmpty ? 'N/A' : _executiveController.text,
      'payment': _selectedPaymentMode!,
      'phone': _mobileController.text,
      'address': _addressController.text,
      'total_amount': totalAmount.toStringAsFixed(2),
      'discount_amount': discount.toStringAsFixed(2),
      'advance_amount': advance.toStringAsFixed(2),
      'balance_amount': balance.toStringAsFixed(2),
      'date_nd_time': DateFormat('dd/MM/yyyy HH:mm:ss').format(_selectedDate),
      'branch': _selectedBranch!.id.toString(), // Branch ID
    };

    final success = await provider.register(_authToken!, formData);

    if (success) {
      _showSuccessDialog(formData);
    }
    // Error is handled and displayed by the provider's watch state
  }

  void _showSuccessDialog(Map<String, String> formData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registration Successful!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Patient registered successfully. Summary of data submitted:'),
            const Divider(),
            Text('Name: ${formData['name']}'),
            Text('Total Cost: ₹${formData['total_amount']}'),
            Text('Balance: ₹${formData['balance_amount']}'),
            // --- PDF Generation Placeholder ---
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () {
                // In a real app, this would trigger PDF generation logic
                print('Simulating PDF Generation for patient: ${formData['name']}');
              },
              icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
              label: const Text('Generate Booking PDF (Placeholder)'),
            ),
            // --- End Placeholder ---
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to Dashboard/PatientList
            },
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RegistrationDataProvider>();
    final selectedTreatments = provider.selectedTreatments;
    final totalCost = provider.totalTreatmentCost;
    final discount = double.tryParse(_discountController.text) ?? 0.0;
    final advance = double.tryParse(_advanceController.text) ?? 0.0;
    final balance = totalCost - discount - advance;

    // Determine the selected treatment display string
    String treatmentDisplay;
    if (selectedTreatments.isEmpty) {
      treatmentDisplay = 'Choose preferred treatment';
    } else {
      final totalPatients = selectedTreatments.fold(0, (sum, t) => sum + t.totalPatients);
      final treatmentsCount = selectedTreatments.length;
      treatmentDisplay = '$treatmentsCount treatments for $totalPatients patients';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Register Patient', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: provider.isDataLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
          : provider.dataError != null
          ? Center(child: Text('Data Load Error: ${provider.dataError!}'))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Patient Details ---
            _buildFormField('Patient Name', _nameController),
            _buildFormField('Mobile Number', _mobileController, type: TextInputType.phone),
            _buildFormField('Address', _addressController),

            // --- Branch/Location Dropdown ---
            const Text('Location', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Branch>(
                  isExpanded: true,
                  hint: const Text('Choose your location'),
                  value: _selectedBranch,
                  items: provider.availableBranches.map((branch) {
                    return DropdownMenuItem<Branch>(
                      value: branch,
                      child: Text(branch.name),
                    );
                  }).toList(),
                  onChanged: (Branch? newValue) {
                    setState(() {
                      _selectedBranch = newValue;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // --- Treatment Selection Button ---
            const Text('Treatment', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _openTreatmentModal,
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(treatmentDisplay, style: const TextStyle(color: Colors.black54)),
                    const Icon(Icons.keyboard_arrow_down, color: AppColors.primaryGreen),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // --- Date and Time ---
            const Text('Date and Time', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2030),
                );
                if (date != null) {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(_selectedDate),
                  );
                  if (time != null) {
                    setState(() {
                      _selectedDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                    });
                  }
                }
              },
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(DateFormat('dd/MM/yyyy hh:mm a').format(_selectedDate)),
                    const Icon(Icons.calendar_today, size: 20, color: AppColors.primaryGreen),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // --- Payment Details ---
            _buildFormField('Executive', _executiveController),
            _buildFormField('Total Amount', TextEditingController(text: '₹${totalCost.toStringAsFixed(2)}'), type: TextInputType.number, readOnly: true), // Auto-calculated
            _buildFormField('Discount Amount', _discountController, type: TextInputType.number),
            _buildFormField('Advance Amount', _advanceController, type: TextInputType.number),
            _buildFormField('Balance Amount', TextEditingController(text: '₹${balance.toStringAsFixed(2)}'), type: TextInputType.number, readOnly: true), // Auto-calculated

            const Text('Payment Mode', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black87)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(color: AppColors.inputBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedPaymentMode,
                  items: ['Cash', 'Card', 'UPI'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedPaymentMode = newValue;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 24),

            // --- Submission Button ---
            if (provider.submitError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Text('Error: ${provider.submitError!}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
              ),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: provider.isSubmitting ? null : () => _submitRegistration(provider),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: provider.isSubmitting
                    ? const CircularProgressIndicator(color: AppColors.lightText)
                    : const Text('Save', style: TextStyle(color: AppColors.lightText, fontSize: 18)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

/// Modal for choosing treatments and specifying male/female counts.
class _TreatmentModal extends StatefulWidget {
  final List<Treatment> availableTreatments;
  final List<Treatment> initialSelectedTreatments;

  const _TreatmentModal({
    required this.availableTreatments,
    required this.initialSelectedTreatments,
  });

  @override
  State<_TreatmentModal> createState() => _TreatmentModalState();
}

class _TreatmentModalState extends State<_TreatmentModal> {
  // Map<TreatmentId, Treatment> for easy lookup and modification
  late Map<int, Treatment> _selectedTreatmentsMap;
  Treatment? _currentTreatment;

  @override
  void initState() {
    super.initState();
    // Initialize the map with the counts from the parent state
    _selectedTreatmentsMap = {
      for (var t in widget.initialSelectedTreatments) t.id: t
    };

    // Set the initial dropdown value
    if (widget.availableTreatments.isNotEmpty) {
      // Prioritize an already selected treatment, otherwise default to the first available item
      _currentTreatment = widget.availableTreatments.firstWhere(
            (t) => _selectedTreatmentsMap.containsKey(t.id),
        orElse: () => widget.availableTreatments.first,
      );

      // Ensure the current treatment selection is tracking its counts in the map
      if (!_selectedTreatmentsMap.containsKey(_currentTreatment!.id)) {
        _selectedTreatmentsMap[_currentTreatment!.id] = _currentTreatment!;
      }
    }
  }

  void _updateTreatmentCounts({int? male, int? female}) {
    if (_currentTreatment == null) return;

    setState(() {
      final current = _selectedTreatmentsMap[_currentTreatment!.id]!;

      final newMale = male ?? current.maleCount;
      final newFemale = female ?? current.femaleCount;

      final updated = current.copyWith(
        maleCount: max(0, newMale),
        femaleCount: max(0, newFemale),
      );

      _selectedTreatmentsMap[_currentTreatment!.id] = updated;
    });
  }

  void _saveAndClose() {
    // Filter out treatments with zero total patients before returning
    final finalSelection = _selectedTreatmentsMap.values
        .where((t) => t.totalPatients > 0)
        .toList();
    Navigator.pop(context, finalSelection);
  }

  @override
  Widget build(BuildContext context) {
    // Current counts for the selected treatment
    final currentCounts = _currentTreatment != null
        ? _selectedTreatmentsMap[_currentTreatment!.id]
        : null;

    final maleCount = currentCounts?.maleCount ?? 0;
    final femaleCount = currentCounts?.femaleCount ?? 0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.5,
      padding: const EdgeInsets.all(24.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Text(
            'Choose Treatment',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Treatment Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Treatment>(
                isExpanded: true,
                hint: const Text('Choose preferred treatment'),
                value: _currentTreatment,
                icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.primaryGreen),
                items: widget.availableTreatments.map((treatment) {
                  return DropdownMenuItem<Treatment>(
                    value: treatment,
                    child: Text(treatment.name),
                  );
                }).toList(),
                onChanged: (Treatment? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _currentTreatment = newValue;
                      // Ensure the newly selected treatment is in the map for tracking,
                      // or use existing state if available.
                      if (!_selectedTreatmentsMap.containsKey(newValue.id)) {
                        _selectedTreatmentsMap[newValue.id] = newValue;
                      }
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Add Patients Section
          const Text(
            'Add Patients',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),

          // Male Patients Counter
          _buildPatientCounter(
            context,
            'Male',
            maleCount,
            onAdd: () => _updateTreatmentCounts(male: maleCount + 1),
            onRemove: () => _updateTreatmentCounts(male: maleCount - 1),
          ),
          const SizedBox(height: 16),

          // Female Patients Counter
          _buildPatientCounter(
            context,
            'Female',
            femaleCount,
            onAdd: () => _updateTreatmentCounts(female: femaleCount + 1),
            onRemove: () => _updateTreatmentCounts(female: femaleCount - 1),
          ),
          const Spacer(),

          // Save Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _saveAndClose,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Save', style: TextStyle(color: AppColors.lightText, fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }

  // Helper to build the increment/decrement counter
  Widget _buildPatientCounter(
      BuildContext context,
      String label,
      int count, {
        required VoidCallback onAdd,
        required VoidCallback onRemove,
      }) {
    return Row(
      children: [
        // Label Box
        Expanded(
          flex: 3,
          child: Container(
            height: 50,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: Text(label, style: const TextStyle(fontSize: 16)),
          ),
        ),
        const SizedBox(width: 16),

        // Counter Group
        Expanded(
          flex: 4,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Remove Button
              _buildCounterButton(Icons.remove, AppColors.primaryGreen, onRemove, count <= 0),

              // Count Display
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.inputBorder),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('$count', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),

              // Add Button
              _buildCounterButton(Icons.add, AppColors.primaryGreen, onAdd, false),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCounterButton(IconData icon, Color color, VoidCallback onPressed, bool disabled) {
    return ElevatedButton(
      onPressed: disabled ? null : onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        backgroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
      child: Icon(icon, color: AppColors.lightText),
    );
  }
}

// Global Key for SnackBar in simulated PDF action
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// -----------------------------------------------------------------------------
// APP ENTRY POINT
// -----------------------------------------------------------------------------

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Dependency Injection setup for all use cases and repositories
    final AppRepository appRepo = AppRepositoryImpl();
    final InitAppUsecase initUsecase = InitAppUsecase(repository: appRepo);

    final AuthRepository authRepo = AuthRepositoryImpl();
    final LoginUsecase loginUsecase = LoginUsecase(repository: authRepo);

    final PatientRepository patientRepo = PatientRepositoryImpl();
    final FetchPatientsUsecase fetchPatientsUsecase = FetchPatientsUsecase(repository: patientRepo);

    // New dependencies for Registration
    final TreatmentRepository treatmentRepo = TreatmentRepositoryImpl();
    final FetchTreatmentsUsecase fetchTreatmentsUsecase = FetchTreatmentsUsecase(repository: treatmentRepo);

    final BranchRepository branchRepo = BranchRepositoryImpl();
    final FetchBranchesUsecase fetchBranchesUsecase = FetchBranchesUsecase(repository: branchRepo);

    final RegistrationRepository registrationRepo = RegistrationRepositoryImpl();
    final RegisterPatientUsecase registerPatientUsecase = RegisterPatientUsecase(repository: registrationRepo);


    // Provider setup for all state managers
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SplashProvider(initAppUsecase: initUsecase),
        ),
        ChangeNotifierProvider(
          create: (_) => LoginProvider(loginUsecase: loginUsecase),
        ),
        ChangeNotifierProvider(
          create: (_) => PatientListProvider(fetchPatientsUsecase: fetchPatientsUsecase),
        ),
        ChangeNotifierProvider(
          create: (_) => RegistrationDataProvider(
            fetchTreatmentsUsecase: fetchTreatmentsUsecase,
            fetchBranchesUsecase: fetchBranchesUsecase,
            registerPatientUsecase: registerPatientUsecase,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Patient Management',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primaryColor: AppColors.primaryGreen,
          colorScheme: ColorScheme.fromSwatch(
            primarySwatch: MaterialColor(
              AppColors.primaryGreen.value,
              <int, Color>{
                50: AppColors.primaryGreen.withOpacity(0.1),
                100: AppColors.primaryGreen.withOpacity(0.2),
                200: AppColors.primaryGreen.withOpacity(0.3),
                300: AppColors.primaryGreen.withOpacity(0.4),
                400: AppColors.primaryGreen.withOpacity(0.6),
                500: AppColors.primaryGreen,
                600: AppColors.primaryGreen.withOpacity(0.8),
                700: AppColors.primaryGreen.withOpacity(0.9),
                800: AppColors.primaryGreen.withOpacity(1),
                900: AppColors.primaryGreen.withOpacity(1),
              },
            ),
          ).copyWith(secondary: AppColors.secondaryGreen),
          visualDensity: VisualDensity.adaptivePlatformDensity,
          fontFamily: 'Inter',
          textSelectionTheme: const TextSelectionThemeData(
            cursorColor: AppColors.primaryGreen,
            selectionHandleColor: AppColors.primaryGreen,
          ),
        ),
        navigatorKey: navigatorKey, // Attach navigator key for SnackBar
        home: const SplashScreen(),
      ),
    );
  }
}
