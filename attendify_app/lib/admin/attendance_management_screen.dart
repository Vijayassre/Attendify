
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AttendanceManagementScreen extends StatefulWidget {
  const AttendanceManagementScreen({super.key});

  @override
  State<AttendanceManagementScreen> createState() =>
      _AttendanceManagementScreenState();
}

class _AttendanceManagementScreenState
    extends State<AttendanceManagementScreen> {
  static const Color purple = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color background = Color(0xFFF8F6FF);

  List workshops = [];
  List participants = [];

  int? selectedWorkshopId;
  bool isLoading = true;
  bool isUpdating = false;
  String? errorMessage;

  String searchQuery = '';
  String selectedFilter = 'all';

  List get sortedWorkshops {
    final result = List.from(workshops);
    result.sort((a, b) => a['title']
        .toString()
        .toLowerCase()
        .compareTo(b['title'].toString().toLowerCase()));
    return result;
  }

  String get selectedWorkshopTitle {
    final selected = sortedWorkshops.where(
          (workshop) =>
      int.tryParse(workshop['id'].toString()) == selectedWorkshopId,
    );

    if (selected.isEmpty) return '';
    return selected.first['title'].toString();
  }

  List get filteredParticipants {
    return participants.where((participant) {
      final status = (participant['attendance_status'] ?? 'pending')
          .toString()
          .toLowerCase();
      final name = (participant['name'] ?? '').toString().toLowerCase();
      final email = (participant['email'] ?? '').toString().toLowerCase();
      final matchesSearch = name.contains(searchQuery) ||
          email.contains(searchQuery);
      final matchesFilter =
          selectedFilter == 'all' || status == selectedFilter;
      return matchesSearch && matchesFilter;
    }).toList();
  }

  int countForStatus(String status) {
    return participants.where((participant) =>
    (participant['attendance_status'] ?? 'pending')
        .toString()
        .toLowerCase() == status).length;
  }

  @override
  void initState() {
    super.initState();
    loadWorkshops();
  }

  Future<void> loadWorkshops() async {
    try {
      final response = await ApiService.get('workshops/list.php');

      if (!mounted) return;

      setState(() {
        workshops = response['workshops'] ?? [];
        isLoading = false;
        errorMessage = null;
      });

      if (workshops.isNotEmpty) {
        selectedWorkshopId =
            int.parse(workshops.first['id'].toString());
        await loadParticipants();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> loadParticipants() async {
    if (selectedWorkshopId == null) return;

    setState(() {
      isLoading = true;
      participants = [];
      errorMessage = null;
    });

    try {
      final response = await ApiService.get(
        'participants.php?workshop_id=$selectedWorkshopId',
      );

      if (!mounted) return;

      setState(() {
        participants = response['participants'] ?? [];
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

  Future<void> updateAttendance(
      int enrollmentId,
      String status,
      ) async {
    setState(() => isUpdating = true);

    try {
      final response = await ApiService.post(
        'attendance.php',
        {
          'enrollment_id': enrollmentId,
          'attendance_status': status,
        },
      );

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Update failed.');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Attendance updated.'),
          backgroundColor: Colors.green,
        ),
      );

      await loadParticipants();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isUpdating = false);
      }
    }
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'verified':
        return const Color(0xFF299D55);
      case 'absent':
        return const Color(0xFFE45454);
      default:
        return const Color(0xFFE99A26);
    }
  }

  Widget statusBadge(String status) {
    final color = statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _attendanceFilterChip(String label, String value, int count) {
    final selected = selectedFilter == value;

    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: selected,
      onSelected: isUpdating
          ? null
          : (_) {
        setState(() {
          selectedFilter = value;
        });
      },
      selectedColor: purple,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : darkPurple,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      side: BorderSide(
        color: selected ? purple : const Color(0xFFE6DFFF),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      showCheckmark: false,
    );
  }

  Widget buildParticipantCard(dynamic participant, int index) {
    final status =
    (participant['attendance_status'] ?? 'pending')
        .toString()
        .toLowerCase();

    final enrollmentId =
    int.parse(participant['enrollment_id'].toString());

    final name = participant['name'].toString();
    final email = participant['email'].toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: purple.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Display the workshop associated with this participant card.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF1EDFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_note_rounded,
                  color: purple,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedWorkshopTitle.isEmpty
                        ? 'Workshop'
                        : selectedWorkshopTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: darkPurple,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE7FF),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: purple,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              statusBadge(status),
            ],
          ),

          const SizedBox(height: 18),

          const Divider(color: Color(0xFFECE8F5)),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.fact_check_outlined,
                color: purple,
                size: 21,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Attendance Status',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: statusColor(status),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isUpdating
                      ? null
                      : () => updateAttendance(
                    enrollmentId,
                    'verified',
                  ),
                  icon: const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                  ),
                  label: const Text('VERIFY'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                    purple.withValues(alpha: 0.35),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isUpdating
                      ? null
                      : () => updateAttendance(
                    enrollmentId,
                    'absent',
                  ),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                  ),
                  label: const Text('ABSENT'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE45454),
                    side: const BorderSide(
                      color: Color(0xFFE45454),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: purple),
        title: const Text(
          'Attendance Management',
          style: TextStyle(
            color: darkPurple,
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
      ),

      body: isLoading && workshops.isEmpty
          ? const Center(
        child: CircularProgressIndicator(color: purple),
      )
          : errorMessage != null && workshops.isEmpty
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(errorMessage!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: loadWorkshops,
              child: const Text('RETRY'),
            ),
          ],
        ),
      )
          : workshops.isEmpty
          ? const Center(
        child: Text('No workshops available.'),
      )
          : Padding(
        padding: const EdgeInsets.fromLTRB(
          18, 12, 18, 10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage Attendance',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: darkPurple,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              'Review and verify workshop participants.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'SELECT WORKSHOP',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: darkPurple,
                letterSpacing: 0.8,
              ),
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFE6DFFF),
                ),
              ),
              child: DropdownButtonFormField<int>(
                initialValue: selectedWorkshopId,
                isExpanded: true,
                itemHeight: 76,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  prefixIcon: Icon(
                    Icons.event_note_rounded,
                    color: purple,
                  ),
                ),

                // Keep the selected field to one line.
                // The alphabetical letter appears only in the opened menu.
                selectedItemBuilder: (context) {
                  return sortedWorkshops.map<Widget>((workshop) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        workshop['title'].toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          color: darkPurple,
                        ),
                      ),
                    );
                  }).toList();
                },

                // Alphabetical workshop list with a letter above each title.
                items: sortedWorkshops.map<DropdownMenuItem<int>>(
                      (workshop) {
                    final title = workshop['title'].toString();
                    final firstLetter =
                    title.isNotEmpty ? title[0].toUpperCase() : '#';

                    return DropdownMenuItem<int>(
                      value: int.parse(workshop['id'].toString()),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              firstLetter,
                              style: const TextStyle(
                                color: purple,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ).toList(),

                onChanged: isUpdating
                    ? null
                    : (value) async {
                  if (value == null) return;

                  setState(() {
                    selectedWorkshopId = value;
                  });

                  await loadParticipants();
                },
              ),
            ),

            const SizedBox(height: 25),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Enrolled Participants',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: darkPurple,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE7FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${filteredParticipants.length} / ${participants.length} Participants',
                    style: const TextStyle(
                      color: purple,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            TextField(
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search participant name or email...',
                prefixIcon: const Icon(Icons.search, color: purple),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Color(0xFFE6DFFF)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Color(0xFFE6DFFF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: purple, width: 1.5),
                ),
              ),
            ),

            const SizedBox(height: 12),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _attendanceFilterChip('All', 'all', participants.length),
                  const SizedBox(width: 8),
                  _attendanceFilterChip(
                      'Pending', 'pending', countForStatus('pending')),
                  const SizedBox(width: 8),
                  _attendanceFilterChip(
                      'Verified', 'verified', countForStatus('verified')),
                  const SizedBox(width: 8),
                  _attendanceFilterChip(
                      'Absent', 'absent', countForStatus('absent')),
                ],
              ),
            ),

            const SizedBox(height: 15),

            if (isLoading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(
                    color: purple,
                  ),
                ),
              )
            else if (errorMessage != null)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(errorMessage!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: loadParticipants,
                        child: const Text('RETRY'),
                      ),
                    ],
                  ),
                ),
              )
            else if (filteredParticipants.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.groups_outlined,
                          size: 60,
                          color: purple.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No participants match this filter.',
                          style: TextStyle(
                            color: darkPurple,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: RefreshIndicator(
                    color: purple,
                    onRefresh: loadParticipants,
                    child: ListView.builder(
                      physics:
                      const AlwaysScrollableScrollPhysics(),
                      itemCount: filteredParticipants.length,
                      itemBuilder: (context, index) {
                        return buildParticipantCard(
                          filteredParticipants[index],
                          index,
                        );
                      },
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
