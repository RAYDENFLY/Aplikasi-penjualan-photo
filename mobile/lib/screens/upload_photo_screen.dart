import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class UploadPhotoScreen extends StatefulWidget {
  const UploadPhotoScreen({super.key});

  @override
  State<UploadPhotoScreen> createState() => _UploadPhotoScreenState();
}

class _UploadPhotoScreenState extends State<UploadPhotoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  // We keep controllers but we'll override if image is picked
  final _previewUrlController = TextEditingController(); 
  final _originalUrlController = TextEditingController();
  
  File? _pickedPreviewImage;
  File? _pickedOriginalImage;

  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();
  
  bool _isUploading = false;

  Future<void> _pickImage(bool isPreview) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      if (mounted) {
        setState(() {
          if (isPreview) {
            _pickedPreviewImage = File(image.path);
             // Clear manual text to avoid confusion, or keep it as fallback?
             // Ideally if file is picked, we ignore the text field or fill it with "Uploaded" status
             _previewUrlController.text = "Image Selected from Gallery";
          } else {
            _pickedOriginalImage = File(image.path);
            _originalUrlController.text = "Image Selected from Gallery";
          }
        });
      }
    }
  }

  Future<void> _upload() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isUploading = true;
      });

      try {
        // Check if we have files to upload directly
        if (_pickedPreviewImage != null && _pickedOriginalImage != null) {
          // Use new method: upload files directly
          await _apiService.uploadPhotoWithFiles(
            _titleController.text,
            double.parse(_priceController.text),
            _pickedPreviewImage!,
            _pickedOriginalImage!,
          );
        } else {
          // Use old method: upload URLs or files separately
          String previewUrl = _previewUrlController.text;
          String originalUrl = _originalUrlController.text;

          // Upload Preview Image if picked
          if (_pickedPreviewImage != null) {
             previewUrl = await _apiService.uploadImage(_pickedPreviewImage!);
          }
          
          // Upload Original Image if picked
          if (_pickedOriginalImage != null) {
             originalUrl = await _apiService.uploadImage(_pickedOriginalImage!);
          }

          // Now create the photo entry
          await _apiService.uploadPhoto(
            _titleController.text,
            double.parse(_priceController.text),
            previewUrl,
            originalUrl,
          );
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo uploaded successfully')),
          );
          _titleController.clear();
          _priceController.clear();
          _previewUrlController.clear();
          _originalUrlController.clear();
          setState(() {
             _pickedPreviewImage = null;
             _pickedOriginalImage = null;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isUploading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Photo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              side: BorderSide(color: Colors.grey.shade200),
              borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Sell Your Art',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: (value) => value == null || value.isEmpty ? 'Please enter title' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(
                      labelText: 'Price (Rp)',
                      prefixText: 'Rp ',
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Please enter price';
                      if (double.tryParse(value) == null) return 'Please enter valid number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  
                  // Preview Image Section
                  Text('Preview Image', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                  const SizedBox(height: 8),
                  if (_pickedPreviewImage != null)
                    Stack(
                      alignment: Alignment.topRight,
                      children: [
                         ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_pickedPreviewImage!, height: 150, width: double.infinity, fit: BoxFit.cover)),
                         IconButton(
                           onPressed: () => setState(() { _pickedPreviewImage = null; _previewUrlController.clear(); }),
                           icon: const Icon(Icons.cancel, color: Colors.red),
                         )
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _previewUrlController,
                            decoration: const InputDecoration(
                              hintText: 'Enter URL or Pick Image ->',
                            ),
                             validator: (value) => value == null || value.isEmpty ? 'Image required' : null,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _pickImage(true),
                          icon: const Icon(Icons.image, size: 32, color: Colors.deepPurple),
                          tooltip: 'Pick from Gallery',
                        )
                      ],
                    ),

                  const SizedBox(height: 24),
                   // Original Image Section
                  Text('Original Image', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                  const SizedBox(height: 8),
                  if (_pickedOriginalImage != null)
                     Stack(
                      alignment: Alignment.topRight,
                      children: [
                         ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_pickedOriginalImage!, height: 150, width: double.infinity, fit: BoxFit.cover)),
                         IconButton(
                           onPressed: () => setState(() { _pickedOriginalImage = null; _originalUrlController.clear(); }),
                           icon: const Icon(Icons.cancel, color: Colors.red),
                         )
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _originalUrlController,
                            decoration: const InputDecoration(
                              hintText: 'Enter URL or Pick Image ->',
                            ),
                             validator: (value) => value == null || value.isEmpty ? 'Image required' : null,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _pickImage(false),
                          icon: const Icon(Icons.image, size: 32, color: Colors.deepPurple),
                          tooltip: 'Pick from Gallery',
                        )
                      ],
                    ),

                  const SizedBox(height: 32),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isUploading ? null : _upload,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isUploading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('UPLOAD PHOTO'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
