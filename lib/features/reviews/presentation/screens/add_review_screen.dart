import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../data/models/review_model.dart';
import '../../../../data/services/storage_service.dart';
import '../../../../features/reviews/presentation/providers/review_provider.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

class AddReviewScreen extends ConsumerStatefulWidget {
  final String productId;
  final String orderId;

  const AddReviewScreen({
    super.key,
    required this.productId,
    required this.orderId,
  });

  @override
  ConsumerState<AddReviewScreen> createState() => _AddReviewScreenState();
}

class _AddReviewScreenState extends ConsumerState<AddReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reviewController = TextEditingController();
  double _rating = 5.0;
  final List<File> _images = [];
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_images.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 3 images allowed')),
      );
      return;
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      setState(() => _images.add(File(picked.path)));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _error = null; });

    try {
      final user = ref.read(currentUserProvider).valueOrNull;
      if (user == null) {
        setState(() {
          _error = 'Please sign in to write a review.';
          _isLoading = false;
        });
        return;
      }

      // Upload images
      List<String> imageUrls = [];
      if (_images.isNotEmpty) {
        // Review doc id == reviewer uid (one review per product per user).
        final reviewId = user.uid;
        for (final img in _images) {
          final url = await ref.read(storageServiceProvider)
              .uploadReviewImage(reviewId: reviewId, file: img);
          imageUrls.add(url);
        }
      }

      final review = ReviewModel(
        id: '',
        productId: widget.productId,
        userId: user.uid,
        userName: user.fullName,
        userImage: user.profileImage,
        orderId: widget.orderId,
        rating: _rating,
        review: _reviewController.text.trim(),
        images: imageUrls,
        isApproved: false, // Admin approval required
        createdAt: DateTime.now(),
      );

      await ref.read(reviewNotifierProvider.notifier).createReview(review);

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Review submitted! It will appear after approval.'),
          ),
        );
      }
    } on AppException catch (e) {
      setState(() { _error = e.message; _isLoading = false; });
    } catch (e) {
      setState(() {
        _error = 'Failed to submit review. Please try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Write a Review')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rating
              Center(
                child: Column(
                  children: [
                    Text('Your Rating',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    RatingBar.builder(
                      initialRating: _rating,
                      minRating: 1,
                      direction: Axis.horizontal,
                      allowHalfRating: true,
                      itemCount: 5,
                      itemSize: 44,
                      itemBuilder: (ctx, _) =>
                          const Icon(Icons.star_rounded, color: AppColors.starColor),
                      onRatingUpdate: (r) => setState(() => _rating = r),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _ratingLabel(_rating),
                      style: const TextStyle(
                          color: AppColors.starColor, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Error
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error)),
                ),

              Text('Your Review',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _reviewController,
                maxLines: 5,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText:
                      'Share your experience with this product. What did you like or dislike?',
                  alignLabelWithHint: true,
                ),
                validator: (v) => v == null || v.trim().length < 10
                    ? 'Please write at least 10 characters'
                    : null,
              ),
              const SizedBox(height: 20),

              // Images
              Text('Add Photos (Optional)',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Row(
                children: [
                  ..._images.asMap().entries.map((entry) => Stack(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            margin: const EdgeInsets.only(right: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              image: DecorationImage(
                                image: FileImage(entry.value),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: -4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => setState(() => _images.removeAt(entry.key)),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.close,
                                    size: 10, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      )),
                  if (_images.length < 3)
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          border: Border.all(
                              color: AppColors.grey300,
                              style: BorderStyle.solid),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                color: AppColors.grey400),
                            Text('Add',
                                style: TextStyle(
                                    color: AppColors.grey400, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Submit Review',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  String _ratingLabel(double rating) {
    if (rating >= 4.5) return 'Excellent!';
    if (rating >= 4.0) return 'Very Good';
    if (rating >= 3.0) return 'Good';
    if (rating >= 2.0) return 'Fair';
    return 'Poor';
  }
}
