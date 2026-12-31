import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'dart:typed_data';

import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/customer_service/data/repositories/customer_service_repository.dart';
import 'package:ekaplus_ekatunggal/features/customer_service/domain/entities/customer_service_submission.dart';
import 'package:ekaplus_ekatunggal/features/customer_service/presentation/widgets/customer_service_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:image_picker/image_picker.dart';

enum CustomerServiceFormType { feedback, complaint }

class CustomerServiceFormPage extends StatefulWidget {
  const CustomerServiceFormPage({super.key, required this.type});

  final CustomerServiceFormType type;

  @override
  State<CustomerServiceFormPage> createState() =>
      _CustomerServiceFormPageState();
}

class _CustomerServiceFormPageState extends State<CustomerServiceFormPage> {
  static const _inputTextStyle = TextStyle(
    fontFamily: AppFonts.primaryFont,
    color: Color(0xFF1E293B),
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _messageController = TextEditingController();
  final _imagePicker = ImagePicker();

  int? _selectedCategory;
  XFile? _attachment;
  Uint8List? _attachmentBytes;
  bool _isPickingAttachment = false;
  bool _isSubmitting = false;
  bool _isLoadingName = true;
  late Future<List<FeedbackCategory>> _categoriesFuture;
  final _repository = CustomerServiceRepository();

  bool get _isFeedback => widget.type == CustomerServiceFormType.feedback;

  Future<List<FeedbackCategory>> _loadCategories() => _repository
      .getCategories(
        _isFeedback
            ? CustomerServiceSubmissionType.feedback
            : CustomerServiceSubmissionType.complaint,
      )
      .timeout(const Duration(seconds: 20));

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _loadCategories();
    _loadCurrentUserName();
  }

  Future<void> _refresh() async {
    if (_isSubmitting) return;
    try {
      final rows = await _loadCategories();
      if (!mounted) return;
      setState(() {
        if (!rows.any((row) => row.id == _selectedCategory)) {
          _selectedCategory = null;
        }
        _categoriesFuture = Future.value(rows);
      });
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          message: 'Gagal memuat kategori.',
          type: AppSnackbarType.error,
        );
      }
    }
  }

  Future<void> _loadCurrentUserName() async {
    try {
      final user = await SessionManager.getCurrentUser();
      final fullName = '${user?['full_name'] ?? ''}'.trim();
      final firstName = '${user?['first_name'] ?? ''}'.trim();
      final lastName = '${user?['last_name'] ?? ''}'.trim();
      if (!mounted) return;
      _nameController.text = fullName.isNotEmpty
          ? fullName
          : '$firstName $lastName'.trim();
    } catch (_) {
      // The form will show a clear validation message if the session is absent.
    } finally {
      if (mounted) setState(() => _isLoadingName = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCategory == null) {
      AppSnackbar.show(
        context,
        message: 'Tunggu kategori tersedia, lalu pilih jenis pengajuan.',
        type: AppSnackbarType.warning,
      );
      return;
    }
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final categories = await _categoriesFuture;
      final category = categories.firstWhere(
        (item) => item.id == _selectedCategory,
      );
      await _repository.createSubmission(
        type: _isFeedback
            ? CustomerServiceSubmissionType.feedback
            : CustomerServiceSubmissionType.complaint,
        category: category,
        customerName: _nameController.text.trim(),
        description: _messageController.text.trim(),
        attachmentBytes: _attachmentBytes,
        attachmentName: _attachment?.name,
      );
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Pengajuan berhasil dikirim.',
        type: AppSnackbarType.success,
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Gagal mengirim pengajuan: $error',
        type: AppSnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickAttachment() async {
    if (_isPickingAttachment) return;
    setState(() => _isPickingAttachment = true);

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (image == null) return;

      final length = await image.length();
      const maxBytes = 5 * 1024 * 1024;
      if (length > maxBytes) {
        if (!mounted) return;
        AppSnackbar.show(
          context,
          message: 'Ukuran gambar maksimal 5 MB',
          type: AppSnackbarType.warning,
        );
        return;
      }

      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _attachment = image;
        _attachmentBytes = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Gambar tidak dapat dipilih. Silakan coba lagi.',
        type: AppSnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _isPickingAttachment = false);
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachment = null;
      _attachmentBytes = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _isFeedback ? 'BERI MASUKAN' : 'LAPORKAN KENDALA';
    final detailLabel = _isFeedback ? 'Masukan Anda' : 'Kendala Anda';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 52,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.primaryColor,
            size: 22,
          ),
        ),
        titleSpacing: 0,
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: AppFonts.primaryFont,
            color: AppColors.blackColor,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Image.asset(
              'assets/icons/icon_app.png',
              width: 34,
              height: 34,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<FeedbackCategory>>(
        future: _categoriesFuture,
        builder: (context, categoriesSnapshot) {
          if ((!categoriesSnapshot.hasData &&
                  categoriesSnapshot.connectionState != ConnectionState.done) ||
              _isLoadingName) {
            return const CustomerServiceFormSkeleton();
          }
          return SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: AppRefresh(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                  children: [
                    _FormIntro(isFeedback: _isFeedback),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF0E4E7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel('Nama'),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _nameController,
                            style: _inputTextStyle,
                            readOnly: true,
                            showCursor: false,
                            enableInteractiveSelection: false,
                            decoration:
                                _inputDecoration(
                                  hintText: 'Nama akun tidak tersedia',
                                  prefixIcon: Icons.person_outline_rounded,
                                ).copyWith(
                                  suffixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    size: 17,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                            validator: (value) {
                              final name = value?.trim() ?? '';
                              if (name.isEmpty) {
                                return 'Nama akun tidak tersedia. Silakan masuk kembali.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _FieldLabel(
                            _isFeedback ? 'Jenis Masukan' : 'Jenis Kendala',
                          ),
                          const SizedBox(height: 7),
                          _buildCategoryField(categoriesSnapshot),
                          const SizedBox(height: 16),
                          _FieldLabel(detailLabel),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _messageController,
                            style: _inputTextStyle,
                            minLines: 5,
                            maxLines: 7,
                            maxLength: 500,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _inputDecoration(
                              hintText: _isFeedback
                                  ? 'Tulis masukan atau saran Anda di sini'
                                  : 'Ceritakan kendala yang Anda alami',
                              alignLabelWithHint: true,
                            ),
                            validator: (value) {
                              final message = value?.trim() ?? '';
                              if (message.isEmpty) {
                                return _isFeedback
                                    ? 'Masukan wajib diisi'
                                    : 'Kendala wajib diisi';
                              }
                              if (message.length < 10) {
                                return 'Tuliskan minimal 10 karakter';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          const _FieldLabel(
                            'Lampiran Gambar',
                            isRequired: false,
                          ),
                          const SizedBox(height: 7),
                          _AttachmentField(
                            image: _attachmentBytes,
                            fileName: _attachment?.name,
                            isLoading: _isPickingAttachment,
                            onPick: _pickAttachment,
                            onRemove: _removeAttachment,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: _isSubmitting ? null : _submit,
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: Text(
                                _isFeedback ? 'KIRIM MASUKAN' : 'KIRIM LAPORAN',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                textStyle: const TextStyle(
                                  fontFamily: AppFonts.primaryFont,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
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
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryField(AsyncSnapshot<List<FeedbackCategory>> snapshot) {
    if (snapshot.hasError || (snapshot.data?.isEmpty ?? true)) {
      return TextButton(
        onPressed: () => setState(() {
          _selectedCategory = null;
          _categoriesFuture = _loadCategories();
        }),
        child: const Text('Gagal memuat kategori. Coba lagi'),
      );
    }
    final categories = snapshot.data!;
    return LayoutBuilder(
      builder: (context, constraints) => DropdownButtonFormField2<int>(
        value: _selectedCategory,
        isExpanded: true,
        style: _inputTextStyle,
        hint: Text(
          _isFeedback ? 'Pilih jenis masukan' : 'Pilih jenis kendala',
          style: _inputTextStyle.copyWith(color: const Color(0xFF94A3B8)),
        ),
        iconStyleData: const IconStyleData(
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF64748B),
            size: 20,
          ),
        ),
        decoration: _inputDecoration(
          hintText: '',
          prefixIcon: _isFeedback
              ? Icons.rate_review_outlined
              : Icons.report_problem_outlined,
        ),
        dropdownStyleData: DropdownStyleData(
          width: constraints.maxWidth,
          maxHeight: 280,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 48,
          padding: EdgeInsets.symmetric(horizontal: 16),
        ),
        items: categories
            .map(
              (category) => DropdownMenuItem<int>(
                value: category.id,
                child: Text(
                  category.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (value) => setState(() => _selectedCategory = value),
        validator: (value) => value == null
            ? (_isFeedback ? 'Pilih jenis masukan' : 'Pilih jenis kendala')
            : null,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    IconData? prefixIcon,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      alignLabelWithHint: alignLabelWithHint,
      hintStyle: const TextStyle(
        fontFamily: AppFonts.primaryFont,
        color: Color(0xFF94A3B8),
        fontSize: 11,
        height: 1.35,
        fontWeight: FontWeight.w400,
      ),
      errorStyle: const TextStyle(
        fontFamily: AppFonts.primaryFont,
        fontSize: 10,
        height: 1.25,
        fontWeight: FontWeight.w400,
      ),
      counterStyle: const TextStyle(
        fontFamily: AppFonts.primaryFont,
        color: Color(0xFF94A3B8),
        fontSize: 10,
        fontWeight: FontWeight.w400,
      ),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, color: AppColors.primaryColor, size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _fieldBorder(const Color(0xFFE2E8F0)),
      enabledBorder: _fieldBorder(const Color(0xFFE2E8F0)),
      focusedBorder: _fieldBorder(AppColors.primaryColor, width: 1.4),
      errorBorder: _fieldBorder(const Color(0xFFDC2626)),
      focusedErrorBorder: _fieldBorder(const Color(0xFFDC2626), width: 1.4),
    );
  }

  OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

class _FormIntro extends StatelessWidget {
  const _FormIntro({required this.isFeedback});

  final bool isFeedback;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFBEFF2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isFeedback
                  ? Icons.rate_review_outlined
                  : Icons.report_problem_outlined,
              color: AppColors.primaryColor,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isFeedback
                  ? 'Masukan Anda membantu kami meningkatkan kualitas layanan Ekatunggal.'
                  : 'Sampaikan kendala secara jelas agar dapat kami tindak lanjuti dengan tepat.',
              style: const TextStyle(
                color: Color(0xFF7F1D2D),
                fontSize: 11,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.isRequired = true});

  final String text;
  final bool isRequired;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        isRequired ? '$text *' : text,
        style: const TextStyle(
          fontFamily: AppFonts.primaryFont,
          color: Color(0xFF334155),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      if (!isRequired) ...[
        const SizedBox(width: 6),
        const Text(
          '(Opsional)',
          style: TextStyle(
            fontFamily: AppFonts.primaryFont,
            color: Color(0xFF94A3B8),
            fontSize: 10,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    ],
  );
}

class _AttachmentField extends StatelessWidget {
  const _AttachmentField({
    required this.image,
    required this.fileName,
    required this.isLoading,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? image;
  final String? fileName;
  final bool isLoading;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (image == null) {
      return Material(
        color: const Color(0xFFF8FAFC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        child: InkWell(
          onTap: isLoading ? null : onPick,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: isLoading
                      ? const CustomerServiceIconSkeleton()
                      : const Icon(
                          Icons.add_photo_alternate_outlined,
                          color: AppColors.primaryColor,
                          size: 22,
                        ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih gambar dari galeri',
                        style: TextStyle(
                          fontFamily: AppFonts.primaryFont,
                          color: Color(0xFF1E293B),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'JPG atau PNG, maksimal 5 MB',
                        style: TextStyle(
                          fontFamily: AppFonts.primaryFont,
                          color: Color(0xFF94A3B8),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFCBD5E1),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.memory(
              image!,
              width: 64,
              height: 64,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName ?? 'Lampiran gambar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.primaryFont,
                    color: Color(0xFF1E293B),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                InkWell(
                  onTap: isLoading ? null : onPick,
                  borderRadius: BorderRadius.circular(7),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                    child: Text(
                      'Ganti gambar',
                      style: TextStyle(
                        fontFamily: AppFonts.primaryFont,
                        color: AppColors.primaryColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hapus lampiran',
            onPressed: isLoading ? null : onRemove,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.primaryColor,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }
}
