import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../services/api_service.dart';

class MyWorkshopsScreen extends StatefulWidget {
  const MyWorkshopsScreen({super.key});

  @override
  State<MyWorkshopsScreen> createState() =>
      _MyWorkshopsScreenState();
}

class _MyWorkshopsScreenState extends State<MyWorkshopsScreen> {
  List workshops = [];

  bool isLoading = true;
  bool isGenerating = false;
  int? generatingWorkshopId;

  String? errorMessage;
  String participantName = 'Participant';

  final TextEditingController searchController =
  TextEditingController();

  String selectedFilter = 'All';

  final List<String> filters = [
    'All',
    'Active',
    'Cancelled',
    'Pending',
    'Verified',
    'Certificate Eligible',
  ];

  static const Color primaryColor = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color backgroundColor = Color(0xFFF8F6FF);
  static const Color lavender = Color(0xFFEAE5FF);

  @override
  void initState() {
    super.initState();
    loadMyWorkshops();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Load workshops and participant profile
  Future<void> loadMyWorkshops() async {
    try {
      final results = await Future.wait([
        ApiService.get('my_workshops.php'),
        ApiService.get('profile.php'),
      ]);

      if (!mounted) return;

      final workshopResponse = results[0];
      final profileResponse = results[1];

      setState(() {
        workshops = workshopResponse['workshops'] ?? [];

        final user = profileResponse['user'];

        if (user != null && user['name'] != null) {
          participantName = user['name'].toString();
        }

        errorMessage = null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // Search and filter workshops
  List get filteredWorkshops {
    final query = searchController.text.trim().toLowerCase();

    return workshops.where((workshop) {
      final title =
      (workshop['title'] ?? '').toString().toLowerCase();

      final venue =
      (workshop['venue'] ?? '').toString().toLowerCase();

      final matchesSearch =
          title.contains(query) || venue.contains(query);

      final attendance =
      (workshop['attendance_status'] ?? 'pending')
          .toString()
          .toLowerCase();

      final status =
      (workshop['status'] ?? 'active')
          .toString()
          .toLowerCase();

      final certificate =
      (workshop['certificate_status'] ?? 'Not eligible')
          .toString();

      final isEligible =
          attendance == 'verified' &&
              certificate == 'Eligible';

      bool matchesFilter = true;

      switch (selectedFilter) {
        case 'Active':
          matchesFilter = status == 'active';
          break;

        case 'Cancelled':
          matchesFilter = status == 'cancelled';
          break;

        case 'Pending':
          matchesFilter = attendance == 'pending';
          break;

        case 'Verified':
          matchesFilter = attendance == 'verified';
          break;

        case 'Certificate Eligible':
          matchesFilter = isEligible;
          break;

        case 'All':
        default:
          matchesFilter = true;
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // Count filter results
  int filterCount(String filter) {
    return workshops.where((workshop) {
      final attendance =
      (workshop['attendance_status'] ?? 'pending')
          .toString()
          .toLowerCase();

      final status =
      (workshop['status'] ?? 'active')
          .toString()
          .toLowerCase();

      final certificate =
      (workshop['certificate_status'] ?? 'Not eligible')
          .toString();

      final isEligible =
          attendance == 'verified' &&
              certificate == 'Eligible';

      switch (filter) {
        case 'Active':
          return status == 'active';

        case 'Cancelled':
          return status == 'cancelled';

        case 'Pending':
          return attendance == 'pending';

        case 'Verified':
          return attendance == 'verified';

        case 'Certificate Eligible':
          return isEligible;

        case 'All':
        default:
          return true;
      }
    }).length;
  }

  // Clean certificate filename
  String cleanFileName(String value) {
    return value
        .trim()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
  }


  // Generate PDF certificate

  Future<void> generateCertificate(Map workshop) async {
    // Prevent repeated taps while a certificate is being saved.
    if (isGenerating) return;

    final attendance =
    (workshop['attendance_status'] ?? 'pending')
        .toString()
        .toLowerCase();

    final certificate =
    (workshop['certificate_status'] ?? 'Not eligible')
        .toString();

    // Only verified participants may generate certificates.
    if (attendance != 'verified' || certificate != 'Eligible') {
      return;
    }

    final workshopId = int.tryParse(workshop['id'].toString());
    if (workshopId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid workshop ID. Please refresh and try again.'),
        ),
      );
      return;
    }

    setState(() {
      isGenerating = true;
      generatingWorkshopId = workshopId;
    });

    try {
      final workshopTitle =
          workshop['title']?.toString() ?? 'Workshop';

      final venue = workshop['venue']?.toString() ?? '-';
      final workshopDate =
          workshop['workshop_date']?.toString() ?? '-';

      final now = DateTime.now();

      final issueDate =
          '${now.day.toString().padLeft(2, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.year}';

      final certificateRef =
          'ATT-${workshop['id']}-${cleanFileName(participantName)}';

      final fileName =
          '${cleanFileName(participantName)}_'
          '${cleanFileName(workshopTitle)}_Certificate.pdf';

      final pdf = pw.Document();

      final purple = PdfColor.fromHex('#603BC0');
      final darkPurple = PdfColor.fromHex('#382078');
      final lightPurple = PdfColor.fromHex('#D9C9F5');
      final grey = PdfColor.fromHex('#666666');

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(22),
          build: (context) {
            return pw.Container(
              width: double.infinity,
              height: double.infinity,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: purple,
                  width: 4,
                ),
              ),
              padding: const pw.EdgeInsets.all(12),
              child: pw.Container(
                width: double.infinity,
                height: double.infinity,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: lightPurple,
                    width: 1.5,
                  ),
                ),
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 35,
                  vertical: 20,
                ),
                child: pw.Column(
                  mainAxisAlignment:
                  pw.MainAxisAlignment.spaceBetween,
                  children: [
                    // Certificate heading
                    pw.Column(
                      children: [
                        pw.Text(
                          'A T T E N D I F Y',
                          style: pw.TextStyle(
                            fontSize: 19,
                            fontWeight: pw.FontWeight.bold,
                            color: purple,
                            letterSpacing: 3,
                          ),
                        ),

                        pw.SizedBox(height: 12),

                        pw.Text(
                          'CERTIFICATE OF PARTICIPATION',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 30,
                            fontWeight: pw.FontWeight.bold,
                            color: darkPurple,
                          ),
                        ),
                      ],
                    ),

                    // Main certificate content
                    pw.Column(
                      children: [
                        pw.Text(
                          'This certificate is proudly presented to',
                          style: pw.TextStyle(
                            fontSize: 16,
                            color: grey,
                          ),
                        ),

                        pw.SizedBox(height: 12),

                        pw.Text(
                          participantName,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 36,
                            fontWeight: pw.FontWeight.bold,
                            color: purple,
                          ),
                        ),

                        pw.SizedBox(height: 12),

                        pw.Text(
                          'For successfully participating in',
                          style: pw.TextStyle(
                            fontSize: 16,
                            color: grey,
                          ),
                        ),

                        pw.SizedBox(height: 10),

                        pw.Text(
                          workshopTitle,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 27,
                            fontWeight: pw.FontWeight.bold,
                            color: darkPurple,
                          ),
                        ),

                        pw.SizedBox(height: 12),

                        pw.Text(
                          'Venue: $venue',
                          style: pw.TextStyle(
                            fontSize: 14,
                            color: grey,
                          ),
                        ),

                        pw.SizedBox(height: 6),

                        pw.Text(
                          'Date: $workshopDate',
                          style: pw.TextStyle(
                            fontSize: 14,
                            color: grey,
                          ),
                        ),
                      ],
                    ),

                    // Bottom details: two aligned sections
                    pw.Row(
                      crossAxisAlignment:
                      pw.CrossAxisAlignment.center,
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            mainAxisSize: pw.MainAxisSize.min,
                            children: [
                              pw.Text(
                                'DATE OF ISSUE',
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  fontSize: 11,
                                  fontWeight: pw.FontWeight.bold,
                                  color: purple,
                                ),
                              ),

                              pw.SizedBox(height: 7),

                              pw.Text(
                                issueDate,
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  fontSize: 13,
                                  color: darkPurple,
                                ),
                              ),
                            ],
                          ),
                        ),

                        pw.Expanded(
                          child: pw.Column(
                            mainAxisSize: pw.MainAxisSize.min,
                            children: [
                              pw.Text(
                                'CERTIFICATE REFERENCE',
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  fontSize: 11,
                                  fontWeight: pw.FontWeight.bold,
                                  color: purple,
                                ),
                              ),

                              pw.SizedBox(height: 7),

                              pw.Text(
                                certificateRef,
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(
                                  fontSize: 13,
                                  color: darkPurple,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Footer branding
                    pw.Column(
                      children: [
                        pw.Container(
                          width: double.infinity,
                          height: 1,
                          color: lightPurple,
                        ),

                        pw.SizedBox(height: 9),

                        pw.Text(
                          'ATTENDIFY WORKSHOP MANAGEMENT SYSTEM',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: purple,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

      final pdfBytes = await pdf.save();

      await FileSaver.instance.saveToDownloads(
        name: fileName.replaceAll(
          RegExp(r'\.pdf$', caseSensitive: false),
          '',
        ),
        bytes: pdfBytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        subfolder: 'Attendify',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Certificate saved to Downloads/Attendify!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to generate certificate: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isGenerating = false;
          generatingWorkshopId = null;
        });
      }
    }
  }

  // Status chip
  Widget buildStatusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Search bar
  Widget searchBar() {
    return TextField(
      controller: searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search workshops or venues...',
        hintStyle: const TextStyle(
          color: Colors.grey,
          fontSize: 14,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: primaryColor,
        ),
        suffixIcon: searchController.text.isNotEmpty
            ? IconButton(
          icon: const Icon(
            Icons.close,
            color: Colors.grey,
          ),
          onPressed: () {
            searchController.clear();
            setState(() {});
          },
        )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: lavender,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: primaryColor,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // Filter chips
  Widget filterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: ChoiceChip(
              label: Text(
                '$filter (${filterCount(filter)})',
              ),
              selected: isSelected,
              showCheckmark: false,
              onSelected: (_) {
                setState(() {
                  selectedFilter = filter;
                });
              },
              backgroundColor: Colors.white,
              selectedColor: primaryColor,
              side: BorderSide(
                color: isSelected ? primaryColor : lavender,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : darkPurple,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // Workshop card
  Widget buildWorkshopCard(Map workshop) {
    final attendance =
    (workshop['attendance_status'] ?? 'pending')
        .toString();

    final certificate =
    (workshop['certificate_status'] ?? 'Not eligible')
        .toString();

    final status =
    (workshop['status'] ?? 'active').toString();

    final isCancelled =
        status.toLowerCase() == 'cancelled';

    final isEligible =
        attendance.toLowerCase() == 'verified' &&
            certificate == 'Eligible';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: darkPurple.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (workshop['title'] ?? '').toString(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: darkPurple,
                  ),
                ),
              ),
              buildStatusChip(
                isCancelled ? 'Cancelled' : 'Active',
                isCancelled ? Colors.red : Colors.green,
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text('Venue: ${workshop['venue'] ?? '-'}'),
          const SizedBox(height: 5),
          Text('Date: ${workshop['workshop_date'] ?? '-'}'),

          if ((workshop['workshop_time'] ?? '')
              .toString()
              .isNotEmpty) ...[
            const SizedBox(height: 5),
            Text('Time: ${workshop['workshop_time']}'),
          ],

          const Divider(height: 25),

          // Attendance row
          Row(
            children: [
              const Icon(
                Icons.fact_check_outlined,
                color: primaryColor,
                size: 20,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Attendance:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(
                width: 105,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: buildStatusChip(
                    attendance,
                    attendance.toLowerCase() == 'verified'
                        ? Colors.green
                        : attendance.toLowerCase() == 'absent'
                        ? Colors.red
                        : Colors.orange,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Certificate row
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                color: primaryColor,
                size: 20,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Certificate:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(
                width: 105,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    certificate,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isEligible ? Colors.green : Colors.orange,
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (isEligible) ...[
            const SizedBox(height: 17),
            Builder(
              builder: (context) {
                final workshopId =
                int.tryParse(workshop['id'].toString());
                final isThisGenerating =
                    generatingWorkshopId == workshopId;

                return SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: ElevatedButton.icon(
                    onPressed: isGenerating
                        ? null
                        : () => generateCertificate(workshop),
                    icon: isThisGenerating
                        ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Icon(Icons.picture_as_pdf_rounded),
                    label: Text(
                      isThisGenerating
                          ? 'Saving Certificate...'
                          : 'Download Certificate',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: primaryColor,
                      disabledForegroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 12),
            const Text(
              'Certificate will be available after attendance is verified.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedWorkshops = filteredWorkshops;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: const Text(
          'My Workshops',
          style: TextStyle(
            color: darkPurple,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: backgroundColor,
        foregroundColor: primaryColor,
        elevation: 0,
      ),

      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      )

          : errorMessage != null
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(errorMessage!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  errorMessage = null;
                });
                loadMyWorkshops();
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      )

          : RefreshIndicator(
        onRefresh: loadMyWorkshops,
        color: primaryColor,
        child: workshops.isEmpty
            ? ListView(
          children: [
            SizedBox(height: 150),
            Icon(
              Icons.event_busy_outlined,
              size: 55,
              color: primaryColor,
            ),
            SizedBox(height: 15),
            Center(
              child: Text(
                'You have not enrolled in any workshops.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: darkPurple,
                ),
              ),
            ),
          ],
        )

            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Your Learning Journey',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: darkPurple,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Track your workshops, attendance and certificates.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 20),

            searchBar(),

            const SizedBox(height: 16),

            filterChips(),

            const SizedBox(height: 22),

            Row(
              children: [
                const Icon(
                  Icons.library_books_outlined,
                  color: primaryColor,
                ),
                const SizedBox(width: 9),
                const Text(
                  'My Enrolments',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: darkPurple,
                  ),
                ),
                const Spacer(),
                Text(
                  '${displayedWorkshops.length} found',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            if (displayedWorkshops.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 50,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      color: primaryColor,
                      size: 50,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No workshops found.',
                      style: TextStyle(
                        color: darkPurple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Try another search or filter.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          selectedFilter = 'All';
                        });
                      },
                      child: const Text(
                        'CLEAR FILTERS',
                        style: TextStyle(
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...displayedWorkshops.map(
                    (workshop) => buildWorkshopCard(
                  Map<String, dynamic>.from(workshop),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
