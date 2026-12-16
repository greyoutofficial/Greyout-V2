import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/nb_design_system.dart';

/// Refactored: UploadDocumentScreen
/// Redirects to PendingVerificationScreen after successful upload.
class UploadDocumentScreen extends StatefulWidget {
  const UploadDocumentScreen({super.key});

  @override
  State<UploadDocumentScreen> createState() => _UploadDocumentScreenState();
}

class _UploadDocumentScreenState extends State<UploadDocumentScreen> {
  final _cloudinary = CloudinaryService();
  final _picker = ImagePicker();
  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isUploading = false;

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      if (bytes.length > CloudinaryService.maxUploadBytes) {
        if (mounted) {
          _showSnackBar('Document image must be smaller than 5 MB.');
        }
        return;
      }
      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    }
  }

  Future<void> _upload() async {
    if (_selectedImage == null && _selectedImageBytes == null) return;

    setState(() => _isUploading = true);

    try {
      final url = _selectedImageBytes != null
          ? await _cloudinary.uploadImageBytes(
              _selectedImageBytes!,
              _selectedImage?.name ?? 'doc_${DateTime.now().millisecondsSinceEpoch}.jpg',
            )
          : await _cloudinary.uploadImage(_selectedImage!);
      if (url != null) {
        // Update Users node with document URL
        final userId = FirebaseAuth.instance.currentUser!.uid;
        await FirebaseDatabase.instance.ref('Users').child(userId).update({
          'verificationStatus': 'pending',
          'authenticationDocuments': url,
        });
        if (mounted) {
          // Flow update: After upload, go to Pending Screen
          context.go('/pending-verification');
        }
      } else {
        _showSnackBar('Upload failed. Please try again.');
      }
    } catch (e) {
      _showSnackBar('Error: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          context.go('/');
        }
      },
      child: Scaffold(
        backgroundColor: NB.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    NBPressable(
                      onTap: () => context.go('/'),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: NB.cardDecoration(
                          bg: NB.card,
                          radius: NB.radiusSm,
                          boxShadow: NB.shadowSm,
                        ),
                        child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'atrium verification',
                      style: NB.display(size: 20, color: NB.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const NBTiltPill(
                    label: 'ATRIUM ONLY',
                    bg: NB.acidLime,
                    textColor: NB.deepBlack,
                    angleRadians: 0.03,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Verify identity to unlock Atrium',
                style: NB.display(size: 26, color: NB.textPrimary),
              ),
              const SizedBox(height: 10),
              Text(
                'Atrium is an exclusive, verified underground space for safe 1-on-1 connections. Upload any government-issued ID (Aadhaar, Driver\'s License, Passport, Voter ID, or National ID) to unlock access. Only moderators see this—never shared with peers.',
                style: NB.body(size: 13),
              ),
              const SizedBox(height: 22),

              // Image preview / upload area
              Expanded(
                child: NBPressable(
                  onTap: _pickImage,
                  child: Container(
                    decoration: NB.cardDecoration(
                      bg: _selectedImageBytes != null ? NB.card : NB.cardSecondary,
                      borderColor: NB.borderBlack,
                      borderWidth: 2.5,
                      boxShadow: NB.shadow,
                    ),
                    child: _selectedImageBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.memory(
                              _selectedImageBytes!,
                              fit: BoxFit.contain,
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: NB.acidYellow,
                                  borderRadius: NB.radiusMd,
                                  border: Border.all(color: NB.borderBlack, width: 2),
                                ),
                                child: const Icon(
                                  Icons.add_photo_alternate_rounded,
                                  size: 34,
                                  color: NB.deepBlack,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Tap to select government ID',
                                style: NB.heading(size: 16, color: NB.textPrimary),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'JPG, PNG supported',
                                style: NB.caption(size: 12),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Privacy note card
              NBCard(
                bg: NB.mintGreen.withValues(alpha: 0.14),
                borderColor: NB.borderBlack,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shadow: NB.shadowSm,
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 18, color: NB.mintGreen),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Private & encrypted. Never shown to peers.',
                        style: NB.caption(size: 12, color: NB.textPrimary, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (_isUploading) ...[
                const LinearProgressIndicator(color: NB.electricPurple),
                const SizedBox(height: 14),
              ],

              NBButton(
                label: 'Submit for Verification',
                bg: NB.electricPurple,
                textColor: Colors.white,
                isLoading: _isUploading,
                onTap: (_selectedImage != null && !_isUploading) ? _upload : null,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go('/'),
                child: Text('Cancel', style: NB.label(color: NB.textSecondary)),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    ),
  );
  }
}
