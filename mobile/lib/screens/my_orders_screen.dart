import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../models/order.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Order>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = _apiService.getMyOrders();
  }

  Future<void> _refreshOrders() async {
    setState(() {
      _ordersFuture = _apiService.getMyOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Collection')),
      body: RefreshIndicator(
        onRefresh: _refreshOrders,
        child: FutureBuilder<List<Order>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text('You haven\'t bought any videos yet.', style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = snapshot.data![index];
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: order.photoPreviewUrl != null
                          ? Image.network(
                              order.photoPreviewUrl!,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => Container(color: Colors.grey.shade200, width: 60, height: 60),
                            )
                          : Container(color: Colors.grey.shade200, width: 60, height: 60),
                    ),
                    title: Text(
                      order.photoTitle ?? 'Unknown Photo',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                order.status,
                                style: TextStyle(color: Colors.green.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              order.createdAt != null 
                                  ? order.createdAt!.substring(0, 10) 
                                  : '',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      icon: CircleAvatar(
                        backgroundColor: Colors.deepPurple.shade50,
                        child: const Icon(Icons.download, color: Colors.deepPurple),
                      ),
                      onSelected: (String choice) async {
                        if (order.originalUrl != null) {
                          try {
                            // Extract filename from URL or create a unique one
                            String fileName = 'photo_${order.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
                            
                            String message;
                            if (choice == 'gallery') {
                              message = await DownloadService.downloadAndSaveToGallery(
                                order.originalUrl!, 
                                fileName
                              );
                            } else {
                              message = await DownloadService.downloadFile(
                                order.originalUrl!, 
                                fileName
                              );
                            }
                            
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(message)),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Download failed: $e')),
                              );
                            }
                          }
                        } else {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Download link not available')),
                            );
                          }
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem<String>(
                          value: 'gallery',
                          child: Row(
                            children: [
                              Icon(Icons.photo_library, color: Colors.deepPurple),
                              SizedBox(width: 8),
                              Text('Save to Gallery'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'download',
                          child: Row(
                            children: [
                              Icon(Icons.download, color: Colors.deepPurple),
                              SizedBox(width: 8),
                              Text('Download to Files'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
