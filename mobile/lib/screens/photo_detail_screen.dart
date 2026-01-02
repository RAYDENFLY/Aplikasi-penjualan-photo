import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../models/photo.dart';
import 'login_screen.dart';
import 'public_profile_screen.dart';

class PhotoDetailScreen extends StatefulWidget {
  final int photoId;

  const PhotoDetailScreen({super.key, required this.photoId});

  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  final ApiService _apiService = ApiService();
  late Future<Photo> _photoFuture;
  bool _isBuying = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _photoFuture = _apiService.getPhotoDetail(widget.photoId);
  }

  Future<void> _buyPhoto() async {
    // 1. Check if Guest
    if (!_apiService.isLoggedIn) {
       showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Login Required'),
            content: const Text('You need to login to purchase photos.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                },
                child: const Text('Login'),
              )
            ],
          ),
        );
       return;
    }

    // 2. Show Payment Dialog
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Select Payment Method'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.account_balance, color: Colors.blue),
                title: const Text('Bank Transfer (BCA)'),
                onTap: () {
                  Navigator.pop(context);
                  _processPurchase('Transfer');
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.qr_code_2, color: Colors.black),
                title: const Text('QRIS'),
                onTap: () {
                   Navigator.pop(context);
                   _processPurchase('QRIS');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _processPurchase(String method) async {
    setState(() {
      _isBuying = true;
    });

    try {
      await _apiService.createOrder(widget.photoId);
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Success!'),
            content: Text('Payment via $method successful.\nYou have purchased this photo.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop(); // Close dialog
                  Navigator.of(context).pop(); // Close Detail Screen
                },
                child: const Text('OK'),
              )
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to purchase: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBuying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // Transparent AppBar effect
      appBar: AppBar(
        title: const Text(''), // Transparent, back button only
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.8),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: FutureBuilder<Photo>(
        future: _photoFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData) {
            return const Center(child: Text('Photo not found'));
          }

          final photo = snapshot.data!;

          return Column(
            children: [
              // Hero Image
              Expanded(
                flex: 5,
                child: Hero(
                  tag: 'photo-${photo.id}', // Need to add tag in Home for effect
                  child: Image.network(
                    photo.previewUrl,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (context, error, stackTrace) =>
                        const Center(child: Icon(Icons.broken_image, size: 100)),
                  ),
                ),
              ),
              
              // Details Container
              Expanded(
                flex: 4,
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                     color: Colors.white,
                     borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                     boxShadow: [
                       BoxShadow(
                         color: Colors.black12,
                         blurRadius: 10,
                         offset: Offset(0, -5)
                       )
                     ]
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2)
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          photo.title,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87
                          ),
                        ),
                        const SizedBox(height: 8),

                        // --- NEW: PUBLIC PROFILE LINK ---
                        InkWell(
                          onTap: () {
                             if (mounted) {
                               Navigator.push(
                                 context,
                                 MaterialPageRoute(
                                   builder: (context) => PublicProfileScreen(
                                     photographerId: photo.photographerId,
                                     photographerName: photo.photographerName,
                                   ),
                                 ),
                               );
                             }
                          },
                          child: Row(
                            children: [
                               CircleAvatar(
                                 radius: 16,
                                 backgroundColor: Colors.deepPurple.shade100,
                                 child: Text(
                                   photo.photographerName.isNotEmpty ? photo.photographerName[0].toUpperCase() : '?',
                                   style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
                                 ),
                               ),
                               const SizedBox(width: 8),
                               Column(
                                 crossAxisAlignment: CrossAxisAlignment.start,
                                 children: [
                                   const Text('Uploaded by', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                   Text(
                                     photo.photographerName,
                                     style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, decoration: TextDecoration.underline),
                                   ),
                                 ],
                               ),
                            ],
                          ),
                        ),
                        // --------------------------------

                        const SizedBox(height: 24),
                        Text(
                          'Original Quality • Instant Download',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Price',
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                ),
                                Text(
                                  'Rp${photo.price}', // CURRENCY UPDATE
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: Theme.of(context).primaryColor
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              child: SizedBox(
                                height: 56,
                                child: _buildActionButton(context, photo),
                              ),
                            )
                          ],
                        ),
                        const SizedBox(height: 16),
                       ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, Photo photo) {
    // 1. Own Photo
    if (_apiService.isLoggedIn && _apiService.currentUserId == photo.photographerId) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey.shade300,
          foregroundColor: Colors.grey,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: const Text('Your Photo', style: TextStyle(fontWeight: FontWeight.bold)),
      );
    }

    // 2. Already Purchased (Owned)
    if (photo.isOwned) {
       return ElevatedButton(
        onPressed: _isDownloading ? null : () async {
            setState(() {
              _isDownloading = true;
            });

            try {
              final result = await DownloadService.downloadAndSaveToGallery(
                photo.originalUrl,
                '${photo.title}.jpg'
              );
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(result)),
                );
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Download failed: $e')),
                );
              }
            } finally {
              if (mounted) {
                setState(() {
                  _isDownloading = false;
                });
              }
            }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green, // Green for success/owned
          foregroundColor: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isDownloading
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text('Downloading...', style: TextStyle(fontSize: 16)),
                ],
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text('Download', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                   SizedBox(width: 8),
                   Icon(Icons.download_done_rounded)
                ],
              ),
      );
    }

    // 3. Buy Now
    return ElevatedButton(
      onPressed: _isBuying ? null : _buyPhoto,
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 8,
        shadowColor: Theme.of(context).primaryColor.withOpacity(0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: _isBuying
          ? const CircularProgressIndicator(color: Colors.white)
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Buy Now',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(width: 8),
                Icon(Icons.shopping_cart_checkout)
              ],
            ),
    );
  }
}
