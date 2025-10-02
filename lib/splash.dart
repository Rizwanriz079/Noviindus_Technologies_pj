import 'dart:async';
import 'dart:math';
import 'dart:ui'; // For BackdropFilter
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// -----------------------------------------------------------------------------
// CORE LAYER
// Contains constants and shared utilities.
// -----------------------------------------------------------------------------

/// Application Color Palette
class AppColors {
  static const Color primaryGreen = Color(0xFF6EAB42);
  static const Color secondaryGreen = Color(0xFF9CCC65);
  static const Color darkOverlay = Color(0xAA000000); // Semi-transparent black
  static const Color lightText = Colors.white;
}

/// Application Constants
class AppConstants {
  static const String logoAssetPath = 'assets/images/logo.png'; // Path for the logo
  static const String backgroundImagePath = 'assets/images/splash_bg.png'; // Path for the background image
  static const Duration splashDuration = Duration(seconds: 3); // Total time the splash screen is visible
  static const Duration navigationDelay = Duration(milliseconds: 500); // Short delay before navigation
}

// -----------------------------------------------------------------------------
// DOMAIN / DATA LAYER
// These classes simulate the business logic and data fetching, crucial for
// a production-ready clean architecture.
// -----------------------------------------------------------------------------

/// 1. DATA LAYER (Repository)
/// Simulates fetching data or performing initial setup from a data source.
abstract class AppRepository {
  Future<bool> initializeAppData();
}

class AppRepositoryImpl implements AppRepository {
  /// Simulates a complex asynchronous operation like:
  /// 1. Checking API health
  /// 2. Loading user session from local storage
  /// 3. Initializing remote config
  @override
  Future<bool> initializeAppData() async {
    // Simulate network delay and data processing
    await Future.delayed(Duration(seconds: 2));

    // Simulate an actual outcome (e.g., success or failure)
    final bool success = Random().nextBool(); // 50% chance of success for demonstration

    if (success) {
      print('App data initialized successfully.');
      return true;
    } else {
      // In a real app, this would throw a specific custom exception (e.g., InitFailedException)
      throw Exception('Initial app setup failed due to simulated network error.');
    }
  }
}

/// 2. DOMAIN LAYER (Use Case)
/// Coordinates the flow of data from the repository to the presentation layer.
class InitAppUsecase {
  final AppRepository repository;

  InitAppUsecase({required this.repository});

  Future<bool> execute() {
    return repository.initializeAppData();
  }
}

// -----------------------------------------------------------------------------
// PRESENTATION LAYER - PROVIDER
// Manages the state for the splash screen logic.
// -----------------------------------------------------------------------------

enum SplashState { loading, success, error }

class SplashProvider extends ChangeNotifier {
  final InitAppUsecase initAppUsecase;
  SplashState _state = SplashState.loading;
  String? _errorMessage;

  SplashProvider({required this.initAppUsecase});

  SplashState get state => _state;
  String? get errorMessage => _errorMessage;

  /// Handles the entire initialization process.
  Future<void> loadAppInitialization() async {
    _state = SplashState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Start the business logic (Use Case)
      final useCaseFuture = initAppUsecase.execute();

      // 2. Ensure minimum splash screen duration is met
      final minDurationFuture = Future.delayed(AppConstants.splashDuration);

      // Wait for BOTH the logic and the minimum duration
      await Future.wait([useCaseFuture, minDurationFuture]);

      _state = SplashState.success;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load: $e';
      _state = SplashState.error;
      print(_errorMessage);
      notifyListeners();
    }
  }
}

// -----------------------------------------------------------------------------
// PRESENTATION LAYER - SCREENS
// Contains the UI widgets.
// -----------------------------------------------------------------------------

/// The main destination screen after the splash screen.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Main Application'),
        backgroundColor: AppColors.primaryGreen,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.check_circle_outline, size: 80, color: AppColors.primaryGreen),
            SizedBox(height: 20),
            Text(
              'Welcome to the App!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'This is the main content, accessible after successful initialization.',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The initial screen for app loading.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();
    // Start the loading process immediately
    Future.microtask(() => _initializeApp());
  }

  /// Calls the provider and sets up navigation.
  void _initializeApp() async {
    final provider = context.read<SplashProvider>();
    await provider.loadAppInitialization();

    // After loading is complete, determine where to navigate
    if (!mounted) return;

    if (provider.state == SplashState.success) {
      // A small delay for a smoother visual transition
      await Future.delayed(AppConstants.navigationDelay);
      _navigateToHome();
    }
    // If state is error, the UI will display the error message.
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watch the provider for state changes
    final provider = context.watch<SplashProvider>();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Background Image (Simulating the uploaded image)
          Image.asset(
            AppConstants.backgroundImagePath,
            fit: BoxFit.cover,
            // Fallback for demonstration if asset is missing
            errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
          ),

          // 2. Dark Overlay and Blur Effect (Mimicking the image style)
          ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
              child: Container(
                color: AppColors.darkOverlay,
              ),
            ),
          ),

          // 3. Centered Content (Logo and Status)
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo (Simulating the icon in the uploaded image)
                Image.asset(
                  AppConstants.logoAssetPath,
                  height: 120,
                  width: 120,
                  // Fallback: Use an attractive icon if the asset is missing
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.local_florist,
                    size: 120,
                    color: AppColors.secondaryGreen,
                  ),
                ),
                const SizedBox(height: 40),

                // Status Indicator
                _buildStatusWidget(provider.state, provider.errorMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Helper to build the status widget based on the provider state.
  Widget _buildStatusWidget(SplashState state, String? errorMessage) {
    switch (state) {
      case SplashState.loading:
        return Column(
          children: const [
            CircularProgressIndicator(color: AppColors.primaryGreen),
            SizedBox(height: 20),
            Text(
              'Initializing application...',
              style: TextStyle(color: AppColors.lightText, fontSize: 16),
            ),
          ],
        );

      case SplashState.success:
        return const Text(
          'Initialization Complete',
          style: TextStyle(color: AppColors.lightText, fontSize: 18, fontWeight: FontWeight.bold),
        );

      case SplashState.error:
        return Container(
          padding: const EdgeInsets.all(16.0),
          margin: const EdgeInsets.symmetric(horizontal: 32.0),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            errorMessage ?? 'An unknown error occurred during setup.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.lightText, fontSize: 16, fontWeight: FontWeight.w500),
          ),
        );
    }
  }
}

// -----------------------------------------------------------------------------
// APP ENTRY POINT
// -----------------------------------------------------------------------------
//
// void main() {
//   // Ensure Flutter binding is initialized before using services like assets
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(const MyApp());
// }
//
// class MyApp extends StatelessWidget {
//   const MyApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     // 1. Dependency Injection setup for the Repository and Use Case
//     final AppRepository repository = AppRepositoryImpl();
//     final InitAppUsecase usecase = InitAppUsecase(repository: repository);
//
//     // 2. Provider setup for the SplashProvider
//     return MultiProvider(
//       providers: [
//         ChangeNotifierProvider(
//           create: (_) => SplashProvider(initAppUsecase: usecase),
//         ),
//       ],
//       child: MaterialApp(
//         title: 'Clean Splash App',
//         debugShowCheckedModeBanner: false,
//         theme: ThemeData(
//           primaryColor: AppColors.primaryGreen,
//           colorScheme: ColorScheme.fromSwatch(
//             primarySwatch: MaterialColor(
//               AppColors.primaryGreen.value,
//               <int, Color>{
//                 50: AppColors.primaryGreen.withOpacity(0.1),
//                 100: AppColors.primaryGreen.withOpacity(0.2),
//                 200: AppColors.primaryGreen.withOpacity(0.3),
//                 300: AppColors.primaryGreen.withOpacity(0.4),
//                 400: AppColors.primaryGreen.withOpacity(0.6),
//                 500: AppColors.primaryGreen,
//                 600: AppColors.primaryGreen.withOpacity(0.8),
//                 700: AppColors.primaryGreen.withOpacity(0.9),
//                 800: AppColors.primaryGreen.withOpacity(1),
//                 900: AppColors.primaryGreen.withOpacity(1),
//               },
//             ),
//           ).copyWith(secondary: AppColors.secondaryGreen),
//           visualDensity: VisualDensity.adaptivePlatformDensity,
//           fontFamily: 'Inter',
//         ),
//         home: const SplashScreen(),
//       ),
//     );
//   }
// }

// NOTE: To make the image assets work, you must add these lines to your
// pubspec.yaml file and place the actual image files in the corresponding
// directory:
/*
flutter:
  assets:
    - assets/images/logo.png
    - assets/images/splash_bg.png
*/
