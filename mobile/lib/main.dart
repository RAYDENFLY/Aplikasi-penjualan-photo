import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/upload_photo_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photo Marketplace',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        // Modern card theme
        // cardTheme: CardTheme(
        //   elevation: 4,
        //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        // ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: ApiService().isLoggedIn 
          ? const MainScreen() 
          // Allow Guest Entry via Login Screen Skip Button, initially Landing on Login
          : const LoginScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  final bool isGuest;
  const MainScreen({super.key, this.isGuest = false});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  
  // Dynamic User Role
  bool get _isPhotographer => ApiService().currentUserRole == 'PHOTOGRAPHER';

  List<Widget> get _widgetOptions {
    final list = <Widget>[
      const HomeScreen(),
    ];

    // If Guest, don't show My Orders or Upload
    // NOTE: The bottom nav index logic needs to match this list.
    // If I just conditionally add widgets, the index might mismatch if the BottomNavBarItems are static.
    // Better strategy:
    // 1. HomeScreen (Always)
    // 2. My Orders (If !Guest)
    // 3. Upload (If !Guest && Photographer)
    // 4. Profile (Always)
    
    // BUT BottomNavigationBar expects items and widgets to map 1:1 by index.
    
    // Let's rebuild the logic in build() to be safe.
    return []; 
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 1. Build Navigation Items conditionally
    List<BottomNavigationBarItem> navItems = [
      const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
    ];

    // 2. Build Widget list confirming to indices
    List<Widget> screens = [
      const HomeScreen(),
    ];

    if (!widget.isGuest) {
      navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.shopping_bag), label: 'My Orders'));
      screens.add(const MyOrdersScreen());

      if (_isPhotographer) {
        navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.cloud_upload), label: 'Upload'));
        screens.add(const UploadPhotoScreen());
      }
    }

    navItems.add(const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'));
    screens.add(const ProfileScreen());

    return Scaffold(
      body: screens.length > _selectedIndex ? screens[_selectedIndex] : screens[0],
      bottomNavigationBar: BottomNavigationBar(
        items: navItems,
        currentIndex: _selectedIndex >= navItems.length ? 0 : _selectedIndex,
        selectedItemColor: Colors.deepPurple,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
