import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/features/information/data/static_information_data.dart';
import 'package:flutter/material.dart';

class LegalInformationPage extends StatelessWidget {
  const LegalInformationPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final selectedTab = initialTab.clamp(0, 1);
    return DefaultTabController(
      length: 2,
      initialIndex: selectedTab,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F7F9),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.primaryColor,
            ),
          ),
          titleSpacing: 0,
          title: const Text(
            'INFORMASI LEGAL',
            style: TextStyle(
              fontFamily: AppFonts.primaryFont,
              color: AppColors.blackColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          bottom: const TabBar(
            indicatorColor: AppColors.primaryColor,
            labelColor: AppColors.primaryColor,
            unselectedLabelColor: Color(0xFF64748B),
            labelStyle: TextStyle(
              fontFamily: AppFonts.primaryFont,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
            tabs: [
              Tab(text: 'Syarat & Ketentuan'),
              Tab(text: 'Kebijakan Privasi'),
            ],
          ),
        ),
        body: const SafeArea(
          top: false,
          child: TabBarView(
            children: [
              _LegalDocumentView(document: termsDocument),
              _LegalDocumentView(document: privacyDocument),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalDocumentView extends StatelessWidget {
  const _LegalDocumentView({required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: document.hasContent
            ? ListView(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 30),
                children: [
                  _DocumentHeader(document: document),
                  if (document.introduction.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ContentCard(
                      child: Text(
                        document.introduction,
                        style: _paragraphStyle,
                      ),
                    ),
                  ],
                  for (final section in document.sections) ...[
                    const SizedBox(height: 10),
                    _ContentCard(child: _LegalSectionView(section: section)),
                  ],
                ],
              )
            : _PendingDocument(document: document),
      ),
    );
  }
}

class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) => _ContentCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          document.title,
          style: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (document.subtitle.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            document.subtitle,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: .25,
            ),
          ),
        ],
        if (document.lastUpdated.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            '${document.dateLabel}: ${document.lastUpdated}',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5),
          ),
        ],
      ],
    ),
  );
}

class _LegalSectionView extends StatelessWidget {
  const _LegalSectionView({required this.section});

  final LegalSection section;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        section.title,
        style: const TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
      ),
      for (final paragraph in section.paragraphs) ...[
        const SizedBox(height: 9),
        Text(paragraph, style: _paragraphStyle),
      ],
      for (final point in section.bulletPoints) ...[
        const SizedBox(height: 7),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Icon(Icons.circle, size: 5, color: AppColors.primaryColor),
            ),
            const SizedBox(width: 9),
            Expanded(child: Text(point, style: _paragraphStyle)),
          ],
        ),
      ],
    ],
  );
}

class _PendingDocument extends StatelessWidget {
  const _PendingDocument({required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF1F2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.description_outlined,
              color: AppColors.primaryColor,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            document.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Dokumen resmi sedang disiapkan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE5EAF0)),
    ),
    child: child,
  );
}

const _paragraphStyle = TextStyle(
  fontFamily: AppFonts.primaryFont,
  color: Color(0xFF475569),
  fontSize: 10.5,
  height: 1.7,
);
