import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pdfx/pdfx.dart';
import 'package:poortak/config/dimens.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/config/myTextStyle.dart';
import '../utils/pdfDownloader.dart';
import '../services/storage_service.dart';

class CustomPdfReader extends StatefulWidget {
  final String? fileKey;
  final String? decryptionFileId;
  final String? localPath;
  final String fileName;
  final String fileId;
  final String? bookId;
  final String? trialStorageKey;
  final bool allowTrialFallback;
  final bool isEncrypted;
  final bool showDownloadButton;
  final bool autoDownload;
  final bool usePublicUrl;
  final ContentDownloadSource downloadSource;
  final StorageService storageService;

  const CustomPdfReader({
    super.key,
    this.fileKey,
    this.decryptionFileId,
    this.localPath,
    required this.fileName,
    required this.fileId,
    this.bookId,
    this.trialStorageKey,
    this.allowTrialFallback = false,
    required this.storageService,
    this.isEncrypted = false,
    this.showDownloadButton = true,
    this.autoDownload = false,
    this.usePublicUrl = false,
    this.downloadSource = ContentDownloadSource.iknow,
  });

  @override
  State<CustomPdfReader> createState() => _CustomPdfReaderState();
}

class _CustomPdfReaderState extends State<CustomPdfReader> {
  PdfController? _pdfController;
  String? _currentPdfPath;
  bool _isDownloading = false;
  bool _isDecrypting = false;
  double _downloadProgress = 0.0;
  double _decryptionProgress = 0.0;
  bool _isLoading = true;
  String? _errorMessage;

  // Page navigation
  int _currentPage = 1;
  int _totalPages = 0;
  bool _isPageLoading = false;

  @override
  void initState() {
    super.initState();
    _initializePdf();
  }

  Future<void> _initializePdf() async {
    try {
      // First check if we have a local file for this specific fileKey
      final localPath =
          await PdfDownloader.getLocalPdfPathByFileId(widget.fileId);

      if (localPath != null) {
        print("Found existing local file: $localPath");
        _loadLocalPdf(localPath);
        return;
      }

      // If no local file and we have a fileKey, check if we should auto-download
      if (widget.autoDownload && _canDownload()) {
        // Start downloading immediately
        _downloadPdf();
      } else if (widget.fileKey != null) {
        // Load from URL directly (will be fetched from StorageService)
        _loadUrlPdf();
      } else {
        setState(() {
          _errorMessage = 'No PDF source available';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error initializing PDF: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadLocalPdf(String path) async {
    if (!await PdfDownloader.isValidPdfFile(path)) {
      print("Invalid PDF at $path, removing and re-downloading");
      await PdfDownloader.deletePdfByFileId(widget.fileId);
      if (widget.autoDownload && _canDownload()) {
        await _downloadPdf();
      } else {
        setState(() {
          _errorMessage = 'فایل PDF نامعتبر است. لطفاً دوباره دانلود کنید.';
          _isLoading = false;
        });
      }
      return;
    }

    _pdfController?.dispose();
    _pdfController = PdfController(
      document: PdfDocument.openFile(path),
    );

    try {
      final document = await _pdfController!.document;
      if (!mounted) return;
      setState(() {
        _currentPdfPath = path;
        _isLoading = false;
        _totalPages = document.pagesCount;
        _errorMessage = null;
      });
      print("Total pages: $_totalPages");
    } catch (e) {
      print("Error getting page count: $e");
      _pdfController?.dispose();
      _pdfController = null;
      await PdfDownloader.deletePdfByFileId(widget.fileId);
      if (!mounted) return;
      if (widget.autoDownload && _canDownload()) {
        await _downloadPdf();
      } else {
        setState(() {
          _errorMessage = 'خطا در باز کردن فایل PDF. لطفاً دوباره تلاش کنید.';
          _isLoading = false;
        });
      }
    }
  }

  bool _canDownload() {
    if (widget.usePublicUrl) {
      return widget.fileKey != null && widget.fileKey!.trim().isNotEmpty;
    }
    return widget.bookId != null && widget.bookId!.trim().isNotEmpty;
  }

  String _resolveBookId() {
    if (widget.bookId != null && widget.bookId!.trim().isNotEmpty) {
      return widget.bookId!.trim();
    }
    if (widget.fileId.startsWith('book_full_')) {
      return widget.fileId.substring('book_full_'.length);
    }
    if (widget.fileId.startsWith('book_')) {
      return widget.fileId.substring('book_'.length);
    }
    return widget.fileId;
  }

  String? _resolveDecryptionFileId() {
    final fileId = widget.decryptionFileId?.trim();
    if (fileId != null && fileId.isNotEmpty) return fileId;
    return null;
  }

  void _loadUrlPdf() async {
    setState(() {
      _isLoading = false;
    });

    try {
      if (widget.usePublicUrl) {
        // Use public URL for trial files (DO NOT TOUCH - this is correct)
        await widget.storageService.callGetDownloadPublicUrl(widget.fileKey!);
      } else if (widget.downloadSource == ContentDownloadSource.kavoosh) {
        await widget.storageService.callDownloadKavooshBook(_resolveBookId());
      } else {
        // Use new API endpoint for purchased book files
        await widget.storageService.callDownloadBookFile(_resolveBookId());
      }

      // For now, we'll use a placeholder and let the user download the PDF
      // The actual PDF viewing will happen after download
      setState(() {
        _errorMessage = 'برای مشاهده کتاب، ابتدا آن را دانلود کنید';
        _isLoading = false;
      });

      // Show a snackbar to guide the user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('برای مشاهده کتاب، روی دکمه دانلود کلیک کنید'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading PDF: $e';
        _isLoading = false;
      });
    }
  }

  // Page navigation methods
  void _goToNextPage() {
    if (_currentPage < _totalPages) {
      setState(() {
        _currentPage++;
        _isPageLoading = true;
      });
      _pdfController?.jumpToPage(_currentPage - 1);
      setState(() {
        _isPageLoading = false;
      });
    }
  }

  void _goToPreviousPage() {
    if (_currentPage > 1) {
      setState(() {
        _currentPage--;
        _isPageLoading = true;
      });
      _pdfController?.jumpToPage(_currentPage - 1);
      setState(() {
        _isPageLoading = false;
      });
    }
  }

  void _goToPage(int page) {
    if (page >= 1 && page <= _totalPages) {
      setState(() {
        _currentPage = page;
        _isPageLoading = true;
      });

      try {
        _pdfController?.jumpToPage(page - 1);
        print("Jumped to page: $page");
      } catch (e) {
        print("Error jumping to page: $e");
      }

      // Reset loading state after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _isPageLoading = false;
          });
        }
      });
    } else {
      // Show error for invalid page number
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('شماره صفحه باید بین 1 و $_totalPages باشد'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _downloadPdf() async {
    if (!_canDownload()) return;

    setState(() {
      _isLoading = false;
      _isDownloading = true;
      _isDecrypting = false;
      _downloadProgress = 0.0;
      _decryptionProgress = 0.0;
      _errorMessage = null;
    });

    try {
      await PdfDownloader.downloadAndStorePdf(
        storageService: widget.storageService,
        fileName: widget.fileName,
        fileId: widget.fileId,
        bookId: _resolveBookId(),
        usePublicUrl: widget.usePublicUrl,
        publicStorageKey: widget.fileKey,
        decryptionFileId: _resolveDecryptionFileId(),
        trialStorageKey: widget.trialStorageKey,
        allowTrialFallback: widget.allowTrialFallback,
        downloadSource: widget.downloadSource,
        onProgress: (progress) {
          setState(() {
            _downloadProgress = progress;
          });
        },
        onDecrypting: (isDecrypting) {
          setState(() {
            _isDecrypting = isDecrypting;
            if (isDecrypting) {
              _isDownloading = false;
            }
          });
        },
        onDecryptionProgress: (progress) {
          setState(() {
            _decryptionProgress = progress;
          });
        },
        onDownloadCompleted: (path) {
          setState(() {
            _isDownloading = false;
            _isDecrypting = false;
            _downloadProgress = 1.0;
            _decryptionProgress = 1.0;
          });
          _loadLocalPdf(path);

          // Show success message only if not auto-downloading
          if (mounted && !widget.autoDownload) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('کتاب با موفقیت دانلود شد'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
        onDownloadError: (error) {
          setState(() {
            _isDownloading = false;
            _isDecrypting = false;
            _errorMessage = error;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('خطا در دانلود: $error'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      );
    } catch (e) {
      setState(() {
        _isDownloading = false;
        _isDecrypting = false;
        _errorMessage = 'خطا در دانلود: $e';
      });
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor =
        isDark ? MyColors.darkTextPrimary : MyColors.textMatn1;
    final secondaryTextColor =
        isDark ? MyColors.darkTextSecondary : MyColors.text3;
    final errorColor = isDark ? MyColors.darkError : MyColors.error;
    final controlsBackground = isDark
        ? MyColors.pdfReaderControlsBackgroundDark
        : MyColors.pdfReaderControlsBackgroundLight;

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64.r,
              color: errorColor,
            ),
            SizedBox(height: Dimens.medium),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style:
                    MyTextStyle.body16For(context).copyWith(color: errorColor),
              ),
            ),
            if (_canDownload() && !widget.autoDownload) ...[
              SizedBox(height: Dimens.medium),
              ElevatedButton.icon(
                onPressed: _downloadPdf,
                icon: const Icon(Icons.download),
                label: const Text('دانلود کتاب'),
                style: ElevatedButton.styleFrom(
                  padding:
                      EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (_isDownloading || _isDecrypting) {
      final progress = _isDecrypting ? _decryptionProgress : _downloadProgress;
      final statusText = _isDecrypting
          ? 'در حال رمزگشایی کتاب... ${(progress * 100).toInt()}%'
          : 'در حال دانلود کتاب... ${(progress * 100).toInt()}%';

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              value: progress > 0 ? progress : null,
              color: Theme.of(context).colorScheme.primary,
            ),
            SizedBox(height: Dimens.medium),
            Text(
              statusText,
              style: MyTextStyle.body16For(context),
            ),
            SizedBox(height: Dimens.small),
            Text(
              _isDecrypting
                  ? 'لطفاً صبر کنید'
                  : 'فایل رمزگذاری‌شده در حال دریافت است',
              style: MyTextStyle.body14SecondaryFor(context),
            ),
          ],
        ),
      );
    }

    if (_pdfController == null) {
      return Center(
        child: Text(
          'PDF not loaded',
          style: MyTextStyle.body16For(context),
        ),
      );
    }

    return Column(
      children: [
        // PDF Viewer with custom builders
        Expanded(
          child: Column(
            children: [
              // Page navigation controls
              if (_totalPages > 0)
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: controlsBackground,
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: _currentPage > 1 ? _goToPreviousPage : null,
                        icon: Icon(
                          Icons.arrow_back_ios,
                          color: primaryTextColor,
                        ),
                        tooltip: 'صفحه قبل',
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'صفحه $_currentPage از $_totalPages',
                              style: MyTextStyle.textMatn14BoldFor(context),
                            ),
                            SizedBox(width: Dimens.medium),
                            SizedBox(
                              width: 80.w,
                              child: TextField(
                                controller: TextEditingController(
                                    text: _currentPage.toString()),
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: primaryTextColor,
                                  fontSize: 14.sp,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'صفحه',
                                  hintStyle: TextStyle(
                                    color: secondaryTextColor,
                                  ),
                                  filled: true,
                                  fillColor: isDark
                                      ? MyColors.pdfReaderInputFillDark
                                      : Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8.r),
                                    borderSide: BorderSide(
                                      color: isDark
                                          ? MyColors.pdfReaderInputBorderDark
                                          : MyColors.inputBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8.r),
                                    borderSide: BorderSide(
                                      color: isDark
                                          ? MyColors.pdfReaderInputBorderDark
                                          : MyColors.inputBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8.r),
                                    borderSide: BorderSide(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 8.w, vertical: 4.h),
                                  isDense: true,
                                ),
                                onSubmitted: (value) {
                                  final page = int.tryParse(value);
                                  if (page != null) {
                                    _goToPage(page);
                                  } else {
                                    // Reset to current page if invalid input
                                    setState(() {});
                                  }
                                },
                                onChanged: (value) {
                                  // Update current page display as user types
                                  final page = int.tryParse(value);
                                  if (page != null &&
                                      page >= 1 &&
                                      page <= _totalPages) {
                                    setState(() {
                                      _currentPage = page;
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed:
                            _currentPage < _totalPages ? _goToNextPage : null,
                        icon: Icon(
                          Icons.arrow_forward_ios,
                          color: primaryTextColor,
                        ),
                        tooltip: 'صفحه بعد',
                      ),
                    ],
                  ),
                ),

              // PDF content
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: PdfView(
                        controller: _pdfController!,
                        onPageChanged: (page) {
                          setState(() {
                            _currentPage = page;
                          });
                        },
                        builders: PdfViewBuilders<DefaultBuilderOptions>(
                          options: const DefaultBuilderOptions(
                            loaderSwitchDuration: Duration(milliseconds: 500),
                          ),
                          documentLoaderBuilder: (_) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          pageLoaderBuilder: (_) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          errorBuilder: (_, error) => Center(
                            child: Text(
                              'Error loading PDF: $error',
                              style: MyTextStyle.body16For(context).copyWith(
                                color: errorColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Page loading indicator
                    if (_isPageLoading)
                      Positioned(
                        top: 10.h,
                        right: 16.w,
                        child: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: const CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ),

                    // Zoom info
                    Positioned(
                      bottom: 16.h,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'برای زوم: دو انگشت را روی صفحه بکشید',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Bottom controls - only show if not auto-downloading
        if (widget.showDownloadButton &&
            _canDownload() &&
            _currentPdfPath == null &&
            !widget.autoDownload)
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _downloadPdf,
                    icon: const Icon(Icons.download),
                    label: const Text('دانلود کتاب'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
