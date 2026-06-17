import 'dart:convert';
import 'dart:typed_data';

// ignore: implementation_imports
import 'package:cloudinary_api/src/request/model/uploader_params.dart';
import 'package:cloudinary_api/uploader/cloudinary_uploader.dart';
import 'package:cloudinary_url_gen/cloudinary.dart';

import '../../../../core/error/app_exception.dart';

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
  });

  final String secureUrl;
  final String publicId;
}

abstract interface class ImageUploadDataSource {
  Future<CloudinaryUploadResult> uploadChatImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
  });
}

class CloudinaryImageDataSource implements ImageUploadDataSource {
  CloudinaryImageDataSource({
    required String cloudName,
    required String uploadPreset,
  })  : _cloudName = cloudName,
        _uploadPreset = uploadPreset;

  final String _cloudName;
  final String _uploadPreset;

  Cloudinary? _cloudinary;

  @override
  Future<CloudinaryUploadResult> uploadChatImage({
    required String roomId,
    required Uint8List imageBytes,
    required String fileName,
    required String contentType,
  }) async {
    if (imageBytes.isEmpty) {
      throw const AppException('Khong doc duoc anh da chon.');
    }
    if (_cloudName.isEmpty || _uploadPreset.isEmpty) {
      throw const AppException(
        'Thieu cau hinh Cloudinary. Hay truyen CLOUDINARY_CLOUD_NAME va CLOUDINARY_UPLOAD_PRESET.',
      );
    }

    final cloudinary = _cloudinary ??= Cloudinary.fromCloudName(
      cloudName: _cloudName,
    );
    final safeFileName = _safeFileName(fileName);
    final publicId =
        '${DateTime.now().millisecondsSinceEpoch}_${_nameWithoutExtension(safeFileName)}';
    final dataUri = 'data:$contentType;base64,${base64Encode(imageBytes)}';

    try {
      final response = await cloudinary.uploader().upload(
            dataUri,
            params: UploadParams(
              unsigned: true,
              uploadPreset: _uploadPreset,
              folder: 'chat_images/$roomId',
              publicId: publicId,
              resourceType: 'image',
            ),
          );
      final result = response?.data;
      final secureUrl = result?.secureUrl;
      final uploadedPublicId = result?.publicId;

      if (secureUrl == null || secureUrl.isEmpty) {
        throw AppException(
          response?.error?.message ?? 'Cloudinary khong tra ve secureUrl.',
        );
      }

      return CloudinaryUploadResult(
        secureUrl: secureUrl,
        publicId: uploadedPublicId ?? 'chat_images/$roomId/$publicId',
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException('Khong upload duoc anh len Cloudinary.');
    }
  }

  String _safeFileName(String fileName) {
    final cleanName =
        fileName.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (cleanName.isEmpty) {
      return 'image.jpg';
    }
    return cleanName;
  }

  String _nameWithoutExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0) {
      return fileName;
    }
    return fileName.substring(0, dotIndex);
  }
}
