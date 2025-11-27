import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/restaurant_model.dart';
import 'screens/login_page.dart';
import 'screens/home_page.dart'; // Import ini dipindahkan ke paling atas

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Init Hive
  await Hive.initFlutter();
  
  // 2. Register Adapter
  // Pastikan Anda sudah menjalankan 'dart run build_runner build' di terminal
  // agar RestaurantAdapter ter-generate.
  Hive.registerAdapter(RestaurantAdapter());

  // 3. Open Boxes
  await Hive.openBox('users');       // Menyimpan username & password
  await Hive.openBox('session');     // Menyimpan sesi login aktif
  await Hive.openBox<Restaurant>('favorites'); // Menyimpan restoran favorit

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Menghilangkan banner debug
      title: 'Restaurant App',
      theme: ThemeData(
        primarySwatch: Colors.orange,
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white, // Warna teks/icon di AppBar putih
        ),
      ),
      home: const CheckSession(), // Cek apakah sudah login
    );
  }
}

class CheckSession extends StatelessWidget {
  const CheckSession({super.key});

  @override
  Widget build(BuildContext context) {
    var sessionBox = Hive.box('session');
    // Cek apakah 'isLoggedIn' bernilai true
    bool isLoggedIn = sessionBox.get('isLoggedIn', defaultValue: false);
    
    // Jika sudah login arahkan ke HomePageWrapper, jika belum ke LoginPage
    return isLoggedIn ? const HomePageWrapper() : const LoginPage(); 
  }
}

// Wrapper ini bertugas mengambil username dari Hive sebelum memanggil HomePage
class HomePageWrapper extends StatelessWidget {
  const HomePageWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    var sessionBox = Hive.box('session');
    // Ambil username yang tersimpan, defaultnya 'User' jika null
    String username = sessionBox.get('username', defaultValue: 'User');
    
    return HomePage(username: username);
  }
}