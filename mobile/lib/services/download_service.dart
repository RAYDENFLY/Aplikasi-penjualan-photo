import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

class DownloadService {
  static final Dio _dio = Dio();

  static Future<bool> _requestPermissions() async {
    if (Platform.isAndroid) {
      // For Android 13+ (API 33+)
      if (await Permission.photos.request().isGranted) {
        return true;
      }
      // For older Android versions
      if (await Permission.storage.request().isGranted) {
        return true;
      }
      return false;
    } else if (Platform.isIOS) {
      // iOS doesn't need explicit storage permission for saving to gallery
      return true;
    }
    return false;
  }

  static Future<String> downloadAndSaveToGallery(String url, String fileName) async {
    try {
      // Request permissions
      bool hasPermission = await _requestPermissions();
      if (!hasPermission) {
        throw Exception('Storage permission denied. Please enable storage access in app settings.');
      }

      // Ensure proper URL format
      if (!url.startsWith('http')) {
        // Assume it's a relative path, need to add base URL
        url = 'https://deaa5f2d831c.ngrok-free.app/$url';
      }

      // Get temporary directory
      Directory tempDir = await getTemporaryDirectory();
      String tempPath = '${tempDir.path}/$fileName';

      // Download file with timeout
      await _dio.download(
        url,
        tempPath,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
          sendTimeout: const Duration(minutes: 2),
        ),
        onReceiveProgress: (received, total) {
          if (total != -1) {
            if (kDebugMode) {
              print('Download progress: ${(received / total * 100).toStringAsFixed(0)}%');
            }
          }
        },
      );

      // Check if file was downloaded successfully
      File downloadedFile = File(tempPath);
      if (!await downloadedFile.exists()) {
        throw Exception('File download failed');
      }

      // Save to gallery
      await Gal.putImage(tempPath);

      // Clean up temporary file
      if (await downloadedFile.exists()) {
        await downloadedFile.delete();
      }

      return 'Image saved to gallery successfully';
    } catch (e) {
      if (kDebugMode) {
        print('Download error: $e');
      }
      
      if (e.toString().contains('permission') || e.toString().contains('Permission')) {
        throw Exception('Permission denied. Please allow storage access in app settings.');
      } else if (e.toString().contains('timeout')) {
        throw Exception('Download timeout. Please check your internet connection.');
      } else if (e.toString().contains('network') || e.toString().contains('connection')) {
        throw Exception('Network error. Please check your internet connection.');
      } else {
        throw Exception('Download failed: ${e.toString()}');
      }
    }
  }

  static Future<String> downloadFile(String url, String fileName) async {
    try {
      // Request permissions for Android
      if (Platform.isAndroid) {
        bool hasPermission = await _requestPermissions();
        if (!hasPermission) {
          throw Exception('Storage permission denied. Please enable storage access in app settings.');
        }
      }

      // Ensure proper URL format
      if (!url.startsWith('http')) {
        // Assume it's a relative path, need to add base URL
        url = 'https://deaa5f2d831c.ngrok-free.app/$url';
      }

      // Get downloads directory
      Directory? downloadsDir;
      
      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else {
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      if (downloadsDir == null) {
        throw Exception('Could not access download directory');
      }

      String filePath = '${downloadsDir.path}/$fileName';

      // Download file with timeout
      await _dio.download(
        url,
        filePath,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
          sendTimeout: const Duration(minutes: 2),
        ),
        onReceiveProgress: (received, total) {
          if (total != -1) {
            if (kDebugMode) {
              print('Download progress: ${(received / total * 100).toStringAsFixed(0)}%');
            }
          }
        },
      );

      // Check if file was downloaded successfully
      File downloadedFile = File(filePath);
      if (!await downloadedFile.exists()) {
        throw Exception('File download failed');
      }

      return 'File downloaded to: $filePath';
    } catch (e) {
      if (kDebugMode) {
        print('Download error: $e');
      }
      
      if (e.toString().contains('permission') || e.toString().contains('Permission')) {
        throw Exception('Permission denied. Please allow storage access in app settings.');
      } else if (e.toString().contains('timeout')) {
        throw Exception('Download timeout. Please check your internet connection.');
      } else {
        throw Exception('Download failed: ${e.toString()}');
      }
    }
  }
}
