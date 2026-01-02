import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'settings_screen.dart';
import '../models/photo.dart';
import 'edit_photo_screen.dart';
import 'sales_history_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Photo>>? _userPhotosFuture;

  @override
  void initState() {
    super.initState();
    if (_apiService.isLoggedIn && _apiService.currentUserRole == 'PHOTOGRAPHER') {
      _userPhotosFuture = _apiService.getUserPhotos(_apiService.currentUserId!);
    } else {
      _userPhotosFuture = null;
    }
  }

  void _refreshUserPhotos() {
    if (_apiService.isLoggedIn && _apiService.currentUserRole == 'PHOTOGRAPHER') {
       setState(() {
         _userPhotosFuture = _apiService.getUserPhotos(_apiService.currentUserId!);
       });
    }
  }

  void _logout() async {
    await _apiService.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }
  
  // Need to import basic stuff
  void _editPhoto(Photo photo) async {
    // Navigate to Edit Screen
    // Assuming edit_photo_screen.dart import needs to be added or dynamic route
    // For now let's just use the placeholder or simple dialog
    final result = await Navigator.push(
      context, 
      MaterialPageRoute(builder: (c) => EditPhotoScreen(photo: photo))
    );
    
    if (result == true) {
      _refreshUserPhotos();
    }
  }

  void _deletePhoto(int id) async {
     showDialog(
       context: context,
       builder: (ctx) => AlertDialog(
         title: const Text('Delete Photo?'),
         content: const Text('This action cannot be undone.'),
         actions: [
           TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
           ElevatedButton(
             style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
             onPressed: () async {
               Navigator.pop(ctx);
               try {
                 await _apiService.deletePhoto(id);
                 _refreshUserPhotos();
                 if (mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo deleted')));
                 }
               } catch (e) {
                 if (mounted) {
                   ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
                 }
               }
             }, 
             child: const Text('Delete')
           )
         ],
       )
     );
  }

  @override
  Widget build(BuildContext context) {
    // If Guest, show Login prompt
    if (!_apiService.isLoggedIn) {
       return Scaffold(
        appBar: AppBar(title: const Text('My Profile')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_circle, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('You are exploring as a Guest', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                   Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                    );
                },
                child: const Text('Login / Register'),
              )
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.person, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  _apiService.currentUserName ?? 'Guest',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _apiService.currentUserRole ?? 'User',
                    style: const TextStyle(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'User ID: #${_apiService.currentUserId}',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          
          // Wallet Section (Photographer Only)
          if (_apiService.isLoggedIn && _apiService.currentUserRole == 'PHOTOGRAPHER') ...[
            FutureBuilder<double>(
              future: _apiService.getWalletBalance(),
              builder: (context, snapshot) {
                 final balance = snapshot.data ?? 0.0;
                 return Container(
                   margin: const EdgeInsets.only(bottom: 24),
                   padding: const EdgeInsets.all(20),
                   decoration: BoxDecoration(
                     gradient: LinearGradient(colors: [Colors.deepPurple.shade700, Colors.deepPurple.shade400]),
                     borderRadius: BorderRadius.circular(20),
                     boxShadow: [BoxShadow(color: Colors.deepPurple.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
                   ),
                   child: Column(
                     children: [
                       const Text('My Wallet Balance', style: TextStyle(color: Colors.white70)),
                       const SizedBox(height: 8),
                       Text('Rp$balance', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                       const SizedBox(height: 16),
                       SizedBox(
                         width: double.infinity,
                         child: ElevatedButton(
                           onPressed: () {
                             Navigator.push(context, MaterialPageRoute(builder: (c) => const SalesHistoryScreen()));
                           },
                           style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.deepPurple),
                           child: const Text('View Sales History'),
                         ),
                       )
                     ],
                   ),
                 );
              }
            )
          ],
          
          // User Uploads Section (if Photographer)
          if (_userPhotosFuture != null) ...[
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Text("My Uploads", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            FutureBuilder<List<Photo>>(
              future: _userPhotosFuture,
              builder: (context, snapshot) {
                 if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                 } 
                 if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text("No uploads yet."));
                 }
                 
                 return GridView.builder(
                   shrinkWrap: true,
                   physics: const NeverScrollableScrollPhysics(),
                   gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                     crossAxisCount: 2,
                     childAspectRatio: 0.8,
                     crossAxisSpacing: 10,
                     mainAxisSpacing: 10,
                   ),
                   itemCount: snapshot.data!.length,
                   itemBuilder: (context, index) {
                     final photo = snapshot.data![index];
                     return Card(
                       clipBehavior: Clip.antiAlias,
                       child: Stack(
                         children: [
                           Column(
                             crossAxisAlignment: CrossAxisAlignment.stretch,
                             children: [
                               Expanded(
                                 child: Image.network(photo.previewUrl, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image)),
                               ),
                               Padding(
                                 padding: const EdgeInsets.all(8.0),
                                 child: Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                     Text(photo.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                                     Text("Rp${photo.price}", style: const TextStyle(color: Colors.deepPurple, fontSize: 12)),
                                   ],
                                 ),
                               )
                             ],
                           ),
                           Positioned(
                             right: 0,
                             top: 0,
                             child: PopupMenuButton<String>(
                               onSelected: (value) {
                                 if (value == 'edit') _editPhoto(photo);
                                 if (value == 'delete') _deletePhoto(photo.id);
                               },
                               itemBuilder: (context) => [
                                 const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                 const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                               ],
                               icon: const CircleAvatar(backgroundColor: Colors.white54, radius: 14, child: Icon(Icons.more_vert, size: 16, color: Colors.black)),
                             ),
                           )
                         ],
                       ),
                     );
                   },
                 );
              },
            ),
            const SizedBox(height: 16),
          ],
          
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
               Navigator.push(context, MaterialPageRoute(builder: (c) => const SettingsScreen()));
            },
          ),
          const Divider(),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('LOGOUT'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade50,
                foregroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          )
        ],
      ),
    );
  }
}
