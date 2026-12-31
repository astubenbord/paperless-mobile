import 'dart:io';

import 'package:flutter/material.dart';

/// Full-screen preview of the pages of a scan. Swipe left and right to move
/// between pages (#716); pinch to zoom into a page.
///
/// While a page is zoomed in, swiping pans the page instead of turning it.
class ScanPagesPreview extends StatefulWidget {
  final List<File> pages;
  final int initialPage;

  const ScanPagesPreview({super.key, required this.pages, this.initialPage = 0})
    : assert(pages.length > 0);

  @override
  State<ScanPagesPreview> createState() => _ScanPagesPreviewState();
}

class _ScanPagesPreviewState extends State<ScanPagesPreview> {
  late final PageController _pageController;
  late int _currentPage;
  final TransformationController _transformationController =
      TransformationController();
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, widget.pages.length - 1);
    _pageController = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    // The controller belongs to the page that is shown, so start the next
    // page unzoomed.
    _transformationController.value = Matrix4.identity();
    setState(() {
      _currentPage = page;
      _isZoomed = false;
    });
  }

  void _onInteractionEnd(ScaleEndDetails details) {
    final isZoomed = _transformationController.value.getMaxScaleOnAxis() > 1.01;
    if (isZoomed != _isZoomed) {
      setState(() => _isZoomed = isZoomed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_currentPage + 1} / ${widget.pages.length}'),
      ),
      body: PageView.builder(
        controller: _pageController,
        physics: _isZoomed ? const NeverScrollableScrollPhysics() : null,
        onPageChanged: _onPageChanged,
        itemCount: widget.pages.length,
        itemBuilder: (context, index) {
          return InteractiveViewer(
            transformationController: index == _currentPage
                ? _transformationController
                : null,
            minScale: 1.0,
            maxScale: 5.0,
            onInteractionEnd: _onInteractionEnd,
            child: Center(
              child: Image.file(
                widget.pages[index],
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.broken_image_outlined, size: 64),
              ),
            ),
          );
        },
      ),
    );
  }
}
