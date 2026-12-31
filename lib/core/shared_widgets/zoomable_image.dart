import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

class ZoomableImage extends StatelessWidget {
  const ZoomableImage({
    super.key,
    required this.imageProvider,
    this.onScaleChanged,
    this.errorBuilder,
  });

  final ImageProvider imageProvider;
  final ValueChanged<PhotoViewScaleState>? onScaleChanged;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) => PhotoView(
    imageProvider: imageProvider,
    initialScale: PhotoViewComputedScale.contained,
    minScale: PhotoViewComputedScale.contained,
    maxScale: PhotoViewComputedScale.covered * 4,
    backgroundDecoration: const BoxDecoration(color: Colors.black),
    scaleStateChangedCallback: onScaleChanged,
    loadingBuilder: (_, _) =>
        const Center(child: AppLoadingBar(width: 160, height: 160)),
    errorBuilder:
        errorBuilder ??
        (_, _, _) => const Center(
          child: Icon(Icons.image_outlined, color: Colors.white54, size: 80),
        ),
  );
}
