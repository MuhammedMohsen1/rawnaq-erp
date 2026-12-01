import 'package:rawnaq/core/network/workspace_files.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

class ImageGalleryWidget extends StatelessWidget {
  final List<String> imageUrls;
  final int selectedIndex;
  final ValueChanged<int>? onImageSelected;
  final VoidCallback? onAddImage;

  const ImageGalleryWidget({
    super.key,
    required this.imageUrls,
    this.selectedIndex = 0,
    this.onImageSelected,
    this.onAddImage,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrls.isEmpty) {
      return _buildEmptyGallery(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Image
        Container(
          height: 339.78,
          decoration: BoxDecoration(
            color: AppColors.of(context).surfaceColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.of(context).border),
          ),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrls[selectedIndex],
                  headers: WorkspaceFiles.headers(imageUrls[selectedIndex]),
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: AppColors.of(context).inputBackground,
                      child: Center(
                        child: Icon(
                          Icons.image_outlined,
                          color: AppColors.of(context).textMuted,
                          size: 48,
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Image Counter Overlay
              Positioned(
                top: 9,
                left: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    ArabicNumberTransformer.transform(
                      '${selectedIndex + 1}/${imageUrls.length} Photos',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Menlo',
                      fontSize: 11.8,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Thumbnail Strip
        SizedBox(
          height: 72,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: imageUrls.length + (onAddImage != null ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == imageUrls.length && onAddImage != null) {
                return _buildAddImageButton(context);
              }
              return _buildThumbnail(context, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildThumbnail(BuildContext context, int index) {
    final isSelected = index == selectedIndex;
    return GestureDetector(
      onTap: () => onImageSelected?.call(index),
      child: Container(
        width: 64,
        height: 64,
        margin: EdgeInsets.only(right: index < imageUrls.length - 1 ? 8 : 0),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? const Color(0xFF135BEC)
                : AppColors.of(context).border,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              Image.network(
                imageUrls[index],
                headers: WorkspaceFiles.headers(imageUrls[index]),
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppColors.of(context).inputBackground,
                    child: Icon(
                      Icons.image_outlined,
                      color: AppColors.of(context).textMuted,
                      size: 24,
                    ),
                  );
                },
              ),
              if (!isSelected) Container(color: Colors.black.withOpacity(0.4)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddImageButton(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.of(context).textDisabled),
        borderRadius: BorderRadius.circular(4),
      ),
      child: InkWell(
        onTap: onAddImage,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: AppColors.of(context).textMuted, size: 24),
            const SizedBox(height: 4),
            Text(
              'Add',
              style: AppTextStyles.of(context).caption.copyWith(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: AppColors.of(context).textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyGallery(BuildContext context) {
    return Container(
      height: 339.78,
      decoration: BoxDecoration(
        color: AppColors.of(context).surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.of(context).border),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_outlined,
              color: AppColors.of(context).textMuted,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد صور',
              style: AppTextStyles.of(
                context,
              ).bodyMedium.copyWith(color: AppColors.of(context).textMuted),
            ),
            if (onAddImage != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onAddImage,

                icon: const Icon(Icons.add, size: 20),
                label: const Text('إضافة صورة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.of(context).cardBackground,
                  foregroundColor: AppColors.of(context).textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
