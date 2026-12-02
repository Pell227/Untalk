import 'package:flutter/material.dart';

class ProfilePhotoGrid extends StatelessWidget {
  final List<String> imageUrls;
  final Color cardColor;
  final Color placeholderColor;
  final VoidCallback onUploadTap;

  const ProfilePhotoGrid({
    super.key,
    required this.imageUrls,
    required this.cardColor,
    required this.placeholderColor,
    required this.onUploadTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhotos = imageUrls.isNotEmpty;
    final itemCount = imageUrls.length > 9 ? 9 : imageUrls.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Photo',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      GestureDetector(
                        onTap: onUploadTap,
                        child: const Text(
                          'Upload',
                          style: TextStyle(color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!hasPhotos)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Belum ada foto yang diunggah.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                          ),
                      itemCount: itemCount,
                      itemBuilder: (context, index) {
                        final imgUrl = imageUrls[index];
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            imgUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: placeholderColor),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
