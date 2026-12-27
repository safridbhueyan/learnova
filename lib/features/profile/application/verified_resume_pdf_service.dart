import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class VerifiedResumeData {
  final String fullName;
  final String email;
  final String phone;
  final String location;
  final String portfolioUrl;
  final String summary;
  final String university;
  final String department;
  final String semester;
  final String targetCareer;
  final String cgpa;
  final int completedCredits;
  final int roadmapCompleted;
  final int roadmapTotal;
  final int codeLabXp;
  final List<String> skills;
  final List<String> topCourses;
  final List<String> experience;
  final List<String> certifications;
  final List<({String title, String description})> projects;
  final bool isManualCustom;

  const VerifiedResumeData({
    required this.fullName,
    required this.email,
    this.phone = '',
    this.location = '',
    this.portfolioUrl = '',
    this.summary = '',
    required this.university,
    required this.department,
    required this.semester,
    required this.targetCareer,
    required this.cgpa,
    required this.completedCredits,
    required this.roadmapCompleted,
    required this.roadmapTotal,
    required this.codeLabXp,
    required this.skills,
    required this.topCourses,
    this.experience = const [],
    this.certifications = const [],
    required this.projects,
    this.isManualCustom = false,
  });

  String get qrVerificationPayload {
    if (portfolioUrl.trim().isNotEmpty) return portfolioUrl.trim();
    final safeName = Uri.encodeComponent(fullName);
    final safeTrack = Uri.encodeComponent(targetCareer);
    return 'https://learnova.app/verify?name=$safeName&cgpa=$cgpa&track=$safeTrack&xp=$codeLabXp&roadmap=$roadmapCompleted/$roadmapTotal';
  }
}

class VerifiedResumePdfService {
  static Future<Uint8List> buildResumePdf(VerifiedResumeData data) async {
    final doc = pw.Document(
      title: '${data.fullName} - Learnova CV',
      author: 'Learnova Career Ecosystem',
    );

    const obsidian = PdfColor.fromInt(0xFF0B0F19);
    const indigo = PdfColor.fromInt(0xFF4F46E5);
    const emerald = PdfColor.fromInt(0xFF059669);
    const slate = PdfColor.fromInt(0xFF475569);
    const lightBg = PdfColor.fromInt(0xFFF4F6FA);
    const borderCol = PdfColor.fromInt(0xFFE2E8F0);

    final contactParts = <String>[
      if (data.email.trim().isNotEmpty) data.email.trim(),
      if (data.phone.trim().isNotEmpty) data.phone.trim(),
      if (data.location.trim().isNotEmpty) data.location.trim(),
      if (data.portfolioUrl.trim().isNotEmpty) data.portfolioUrl.trim(),
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return [
            // Executive Dark Header with Scannable QR Badge
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: obsidian,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          data.fullName.toUpperCase(),
                          style: pw.TextStyle(
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${data.targetCareer}  •  ${data.department}',
                          style: pw.TextStyle(
                            fontSize: 11,
                            color: const PdfColor.fromInt(0xFF10B981),
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          contactParts.join('  |  '),
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey300,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(6),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      children: [
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.qrCode(),
                          data: data.qrVerificationPayload,
                          width: 56,
                          height: 56,
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          data.isManualCustom
                              ? 'PORTFOLIO QR'
                              : 'LEARNOVA VERIFIED',
                          style: pw.TextStyle(
                            fontSize: 5.5,
                            fontWeight: pw.FontWeight.bold,
                            color: obsidian,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            if (data.summary.trim().isNotEmpty) ...[
              _sectionTitle('PROFESSIONAL SUMMARY', indigo),
              pw.SizedBox(height: 5),
              pw.Text(
                data.summary.trim(),
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  color: slate,
                  lineSpacing: 2,
                ),
              ),
              pw.SizedBox(height: 14),
            ],

            if (!data.isManualCustom) ...[
              pw.Row(
                children: [
                  _metricBox(
                    'OCR-Verified CGPA',
                    data.cgpa,
                    '${data.completedCredits} Credits',
                    indigo,
                    lightBg,
                    borderCol,
                  ),
                  pw.SizedBox(width: 10),
                  _metricBox(
                    'Roadmap Mastery',
                    '${data.roadmapCompleted}/${data.roadmapTotal}',
                    'Sequential Modules',
                    emerald,
                    lightBg,
                    borderCol,
                  ),
                  pw.SizedBox(width: 10),
                  _metricBox(
                    'Code Lab XP',
                    '${data.codeLabXp} XP',
                    'Verified Coding',
                    obsidian,
                    lightBg,
                    borderCol,
                  ),
                ],
              ),
              pw.SizedBox(height: 14),
            ],

            // Education
            _sectionTitle('EDUCATION', indigo),
            pw.SizedBox(height: 5),
            pw.Text(
              '${data.university} — ${data.department}',
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: obsidian,
              ),
            ),
            pw.Text(
              '${data.semester}  |  CGPA: ${data.cgpa} / 4.00',
              style: const pw.TextStyle(fontSize: 9.2, color: slate),
            ),
            if (data.topCourses.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                'Key Coursework: ${data.topCourses.take(6).join(' • ')}',
                style: const pw.TextStyle(fontSize: 9, color: slate),
              ),
            ],
            pw.SizedBox(height: 14),

            // Technical Skills
            _sectionTitle('TECHNICAL SKILLS', indigo),
            pw.SizedBox(height: 7),
            pw.Wrap(
              spacing: 6,
              runSpacing: 6,
              children: (data.skills.isEmpty
                      ? [data.targetCareer, 'Git', 'Problem Solving']
                      : data.skills)
                  .map(
                    (s) => pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: lightBg,
                        borderRadius: pw.BorderRadius.circular(6),
                        border: pw.Border.all(color: borderCol),
                      ),
                      child: pw.Text(
                        s,
                        style: pw.TextStyle(
                          fontSize: 8.8,
                          fontWeight: pw.FontWeight.bold,
                          color: obsidian,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 14),

            // Experience (if provided)
            if (data.experience.isNotEmpty) ...[
              _sectionTitle('EXPERIENCE & INTERNSHIPS', indigo),
              pw.SizedBox(height: 5),
              ...data.experience.map(
                (exp) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 5),
                  child: pw.Text(
                    '• $exp',
                    style: const pw.TextStyle(fontSize: 9.2, color: slate),
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
            ],

            // Projects
            _sectionTitle('PROJECTS & PORTFOLIO', indigo),
            pw.SizedBox(height: 6),
            if (data.projects.isEmpty)
              pw.Text(
                'Building production projects along the Learnova ${data.targetCareer} roadmap.',
                style: const pw.TextStyle(fontSize: 9.2, color: slate),
              )
            else
              ...data.projects.map(
                (p) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 7),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '• ${p.title}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: obsidian,
                        ),
                      ),
                      if (p.description.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          p.description.trim(),
                          style: const pw.TextStyle(fontSize: 9, color: slate),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            if (data.certifications.isNotEmpty) ...[
              pw.SizedBox(height: 10),
              _sectionTitle('CERTIFICATIONS & AWARDS', indigo),
              pw.SizedBox(height: 5),
              ...data.certifications.map(
                (cert) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Text(
                    '• $cert',
                    style: const pw.TextStyle(fontSize: 9.2, color: slate),
                  ),
                ),
              ),
            ],

            pw.SizedBox(height: 16),
            pw.Divider(color: borderCol),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated by Learnova CV Studio',
                  style: const pw.TextStyle(fontSize: 8, color: slate),
                ),
                pw.Text(
                  'Scan QR code to verify portfolio',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: indigo,
                  ),
                ),
              ],
            ),
          ];
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _sectionTitle(String title, PdfColor accent) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: accent,
            letterSpacing: 0.8,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Container(height: 1.5, width: 38, color: accent),
      ],
    );
  }

  static pw.Widget _metricBox(
    String label,
    String value,
    String sub,
    PdfColor accent,
    PdfColor bg,
    PdfColor border,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: border),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColor.fromInt(0xFF64748B),
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: accent,
              ),
            ),
            pw.Text(
              sub,
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColor.fromInt(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
