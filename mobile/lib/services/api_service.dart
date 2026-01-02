import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart'; // For MediaType
import 'package:shared_preferences/shared_preferences.dart';
import '../models/photo.dart';
import '../models/order.dart';

class ApiService {
  // CONFIGURATION URL
  // 1. For Android Emulator: Use 'http://10.0.2.2:3000'
  // 2. For iOS Simulator: Use 'http://localhost:3000'
  // 3. For Physical Device (Ngrok/LAN): Use your Ngrok URL (e.g., 'https://xxxx.ngrok-free.app') or LAN IP
  
  // static const String baseUrl = 'http://10.0.2.2:3000'; // Android Emulator Default
  static const String baseUrl = 'https://deaa5f2d831c.ngrok-free.app'; // Change this if using Ngrok 

  // Auth State
  int? _currentUserId;
  String? _currentUserRole;
  String? _currentUserName;

  int? get currentUserId => _currentUserId;
  String? get currentUserRole => _currentUserRole;
  String? get currentUserName => _currentUserName;
  bool get isLoggedIn => _currentUserId != null;

  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getInt('user_id');
    _currentUserRole = prefs.getString('user_role');
    _currentUserName = prefs.getString('user_name');
  }

  // Helper to handle response and errors
  dynamic _processResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return null;
    } else {
      // Return detailed error with status code
      throw Exception('Request Failed [${response.statusCode}]: ${response.reasonPhrase}');
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = _processResponse(response);
      _currentUserId = data['id'];
      _currentUserRole = data['role'];
      _currentUserName = data['name'];
        
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_id', _currentUserId!);
      await prefs.setString('user_role', _currentUserRole!);
      if (_currentUserName != null) {
        await prefs.setString('user_name', _currentUserName!);
      }
      return true;
    } catch (e) {
      print('Login error: $e');
      if (e.toString().contains('SocketException')) {
        throw Exception('Connection Failed: Cannot reach server. Please check your internet or server status.');
      }
      rethrow;
    }
  }

  Future<bool> register(String name, String email, String password, String role) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'role': role
        }),
      );

      _processResponse(response);
      return true;
    } catch (e) {
      print('Register error: $e');
      if (e.toString().contains('SocketException')) {
        throw Exception('Connection Failed: Cannot reach server.');
      }
       rethrow;
    }
  }

  Future<void> logout() async {
    _currentUserId = null;
    _currentUserRole = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Helper to ensure URL is absolute (prepends baseUrl if relative)
  String _ensureAbsoluteUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url; // Already absolute
    // Ensure relative path doesn't double slash
    String path = url.startsWith('/') ? url.substring(1) : url;
    return '$baseUrl/$path';
  }

  Future<String> uploadImage(File imageFile) async {
    if (!isLoggedIn) throw Exception('User not logged in [401]');

    var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
    String ext = imageFile.path.split('.').last.toLowerCase();
    MediaType mediaType = MediaType('image', ext == 'png' ? 'png' : 'jpeg');

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: mediaType,
      ),
    );

    try {
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      
      final data = _processResponse(response);
      return data['url']; // RETURN RELATIVE PATH (e.g., uploads/xxx.jpg)
    } catch (e) {
       print('Upload error: $e');
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
       rethrow;
    }
  }

  Future<List<Photo>> getPhotos() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/photos'));
      List<dynamic> body = _processResponse(response);
      return body.map((dynamic item) {
        final photo = Photo.fromJson(item);
        return Photo(
          id: photo.id,
          title: photo.title,
          price: photo.price,
          previewUrl: _ensureAbsoluteUrl(photo.previewUrl),
          originalUrl: _ensureAbsoluteUrl(photo.originalUrl),
          photographerId: photo.photographerId,
          photographerName: photo.photographerName,
          isOwned: photo.isOwned,
        );
      }).toList();
    } catch (e) {
      if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  Future<Photo> getPhotoDetail(int id) async {
    try {
      final response = await http.get(
          Uri.parse('$baseUrl/photos/$id'),
          headers: _currentUserId != null ? {'x-user-id': _currentUserId.toString()} : null,
      );
      final photo = Photo.fromJson(_processResponse(response));
      return Photo(
        id: photo.id,
        title: photo.title,
        price: photo.price,
        previewUrl: _ensureAbsoluteUrl(photo.previewUrl),
        originalUrl: _ensureAbsoluteUrl(photo.originalUrl),
        photographerId: photo.photographerId,
        photographerName: photo.photographerName,
        isOwned: photo.isOwned,
      );
    } catch (e) {
      if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  Future<void> createOrder(int photoId) async {
    if (!isLoggedIn) throw Exception('User not logged in [401]');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'user_id': _currentUserId!,
          'photo_id': photoId,
        }),
      );
      _processResponse(response);
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  Future<List<Order>> getMyOrders() async {
    if (!isLoggedIn) throw Exception('User not logged in [401]');

    try {
      final response = await http.get(Uri.parse('$baseUrl/users/$_currentUserId/orders'));
      List<dynamic> body = _processResponse(response);
      return body.map((dynamic item) {
        final order = Order.fromJson(item);
        return Order(
          id: order.id,
          userId: order.userId,
          photoId: order.photoId,
          status: order.status,
          createdAt: order.createdAt,
          photoTitle: order.photoTitle,
          photoPreviewUrl: _ensureAbsoluteUrl(order.photoPreviewUrl),
          originalUrl: _ensureAbsoluteUrl(order.originalUrl),
          price: order.price,
        );
      }).toList();
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  // New method: Upload photo with files directly
  Future<void> uploadPhotoWithFiles(String title, double price, File? previewFile, File? originalFile) async {
    if (!isLoggedIn) throw Exception('User not logged in [401]');
    if (_currentUserRole != 'PHOTOGRAPHER') throw Exception('Only photographers can upload [403]');
    
    if (previewFile == null || originalFile == null) {
      throw Exception('Both preview and original images are required');
    }

    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/photos/upload'));
      
      // Add form fields
      request.fields['title'] = title;
      request.fields['price'] = price.toString();
      request.fields['photographer_id'] = _currentUserId.toString();

      // Add preview image
      String previewExt = previewFile.path.split('.').last.toLowerCase();
      MediaType previewMediaType = MediaType('image', previewExt == 'png' ? 'png' : 'jpeg');
      request.files.add(
        await http.MultipartFile.fromPath(
          'preview',
          previewFile.path,
          contentType: previewMediaType,
        ),
      );

      // Add original image
      String originalExt = originalFile.path.split('.').last.toLowerCase();
      MediaType originalMediaType = MediaType('image', originalExt == 'png' ? 'png' : 'jpeg');
      request.files.add(
        await http.MultipartFile.fromPath(
          'original',
          originalFile.path,
          contentType: originalMediaType,
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      
      _processResponse(response);
    } catch (e) {
      print('Upload error: $e');
      if (e.toString().contains('SocketException')) {
        throw Exception('Connection Failed: Cannot reach server.');
      }
      rethrow;
    }
  }

  Future<void> uploadPhoto(String title, double price, String previewUrl, String originalUrl) async {
    if (!isLoggedIn) throw Exception('User not logged in [401]');
    if (_currentUserRole != 'PHOTOGRAPHER') throw Exception('Only photographers can upload [403]');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/photos'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'title': title,
          'price': price,
          'preview_url': previewUrl,
          'original_url': originalUrl,
          'photographer_id': _currentUserId,
        }),
      );
      _processResponse(response);
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }
  Future<List<Photo>> getUserPhotos(int userId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/photos/user/$userId'));
      List<dynamic> body = _processResponse(response);
      return body.map((dynamic item) {
        final photo = Photo.fromJson(item);
        return Photo(
          id: photo.id,
          title: photo.title,
          price: photo.price,
          previewUrl: _ensureAbsoluteUrl(photo.previewUrl),
          originalUrl: _ensureAbsoluteUrl(photo.originalUrl),
          photographerId: photo.photographerId,
          photographerName: photo.photographerName,
          isOwned: photo.isOwned,
        );
      }).toList();
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  Future<void> updatePhoto(int id, String title, double price) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/photos/$id'),
        headers: {
          'Content-Type': 'application/json',
          'x-user-id': _currentUserId.toString(),
        },
        body: jsonEncode({'title': title, 'price': price}),
      );
      _processResponse(response);
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  Future<void> deletePhoto(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/photos/$id'),
        headers: {
          'x-user-id': _currentUserId.toString(),
        },
      );
      _processResponse(response);
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }
  Future<double> getWalletBalance() async {
     try {
      final response = await http.get(Uri.parse('$baseUrl/users/$_currentUserId/wallet'));
      final data = _processResponse(response);
      return double.parse(data['balance'].toString());
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getSalesHistory() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/users/$_currentUserId/sales'));
      List<dynamic> body = _processResponse(response);
      return body.cast<Map<String, dynamic>>();
    } catch (e) {
       if (e.toString().contains('SocketException')) {
         throw Exception('Connection Failed: Cannot reach server.');
       }
      rethrow;
    }
  }
}
