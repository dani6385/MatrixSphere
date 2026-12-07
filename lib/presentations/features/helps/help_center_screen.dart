import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpFaqItem {
  final String category;
  final String question;
  final String answer;

  const HelpFaqItem({
    required this.category,
    required this.question,
    required this.answer,
  });
}

class HelpCenterScreen extends StatefulWidget {
  final String supportEmail;
  final String supportWhatsAppNumber; // Format internasional tanpa '+', misal: 6281234567890
  final List<HelpFaqItem>? customFaqs;

  const HelpCenterScreen({
    super.key,
    this.supportEmail = 'bantuan@matrixsphere.id',
    this.supportWhatsAppNumber = '6281234567890',
    this.customFaqs,
  });

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final Logger _logger = Logger();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  static const List<String> _categories = [
    'Semua',
    'Akun & Login',
    'Pengaturan',
    'Kendala Teknis',
  ];

  static const List<HelpFaqItem> _defaultFaqs = [
    HelpFaqItem(
      category: 'Akun & Login',
      question: 'Bagaimana cara keluar (Logout) dari akun?',
      answer:
          'Buka menu samping (drawer), pilih opsi Logout, lalu konfirmasikan pada dialog yang muncul agar sesi akun aktif diakhiri dengan aman.',
    ),
    HelpFaqItem(
      category: 'Akun & Login',
      question: 'Apa yang harus dilakukan jika gagal masuk atau sesi terputus?',
      answer:
          'Periksa koneksi internet perangkat Anda, pastikan email dan kata sandi sudah benar, lalu coba muat ulang aplikasi. Jika masalah berlanjut, hubungi tim dukungan.',
    ),
    HelpFaqItem(
      category: 'Pengaturan',
      question: 'Di mana saya bisa mengubah preferensi atau pengaturan aplikasi?',
      answer:
          'Buka menu Setting / Pengaturan Aplikasi melalui drawer navigasi untuk menyesuaikan preferensi yang tersedia pada akun dan perangkat Anda.',
    ),
    HelpFaqItem(
      category: 'Kendala Teknis',
      question: 'Mengapa data atau tampilan tidak langsung diperbarui?',
      answer:
          'Pastikan jaringan stabil dan tarik layar ke bawah untuk menyegarkan data jika tersedia. Jika gangguan masih terjadi, catat pesan error dan kirimkan ke tim bantuan.',
    ),
  ];

  List<HelpFaqItem> get _allFaqs => widget.customFaqs ?? _defaultFaqs;

  List<HelpFaqItem> get _filteredFaqs {
    return _allFaqs.where((item) {
      final matchesCategory =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;
      final query = _searchQuery.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          item.question.toLowerCase().contains(query) ||
          item.answer.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openExternalUri(Uri uri, String fallbackLabel) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showSnack('Tidak dapat membuka $fallbackLabel.', isError: true);
      }
    } catch (e) {
      _logger.e('Gagal membuka $fallbackLabel: $e');
      if (mounted) {
        _showSnack('Gagal membuka $fallbackLabel: $e', isError: true);
      }
    }
  }

  Future<void> _copyToClipboard(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showSnack('$label disalin ke papan klip.');
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final faqs = _filteredFaqs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pusat Bantuan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Banner
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.support_agent,
                      size: 28,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ada yang bisa kami bantu?',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Cari jawaban cepat pada FAQ atau hubungi tim dukungan.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Kolom Pencarian
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Cari topik atau pertanyaan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
            ),
          ),
          const SizedBox(height: 12),

          // Filter Kategori
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _selectedCategory = category);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),

          // Judul Bagian FAQ
          Text(
            'Pertanyaan Umum (FAQ)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),

          // Daftar FAQ
          if (faqs.isEmpty)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 36),
                    SizedBox(height: 8),
                    Text(
                      'Tidak ada pertanyaan yang cocok.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Coba kata kunci lain atau pilih kategori "Semua".',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...faqs.map(
              (item) => Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ExpansionTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  collapsedShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: Text(
                    item.question,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      item.category,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.answer,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Bagian Kontak Dukungan
          Text(
            'Butuh Bantuan Langsung?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),

          Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: const Text('Chat WhatsApp Dukungan'),
              subtitle: Text('+${widget.supportWhatsAppNumber}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Salin nomor',
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () => _copyToClipboard(
                      '+${widget.supportWhatsAppNumber}',
                      'Nomor WhatsApp',
                    ),
                  ),
                  const Icon(Icons.open_in_new, size: 20),
                ],
              ),
              onTap: () {
                final waUri = Uri.parse(
                  'https://wa.me/${widget.supportWhatsAppNumber}?text=${Uri.encodeComponent('Halo tim dukungan, saya butuh bantuan terkait aplikasi.')}',
                );
                _openExternalUri(waUri, 'WhatsApp');
              },
            ),
          ),

          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email Dukungan'),
              subtitle: Text(widget.supportEmail),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Salin email',
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () => _copyToClipboard(
                      widget.supportEmail,
                      'Alamat email',
                    ),
                  ),
                  const Icon(Icons.open_in_new, size: 20),
                ],
              ),
              onTap: () {
                final mailUri = Uri(
                  scheme: 'mailto',
                  path: widget.supportEmail,
                  queryParameters: {
                    'subject': 'Bantuan Aplikasi',
                  },
                );
                _openExternalUri(mailUri, 'aplikasi email');
              },
            ),
          ),
        ],
      ),
    );
  }
}