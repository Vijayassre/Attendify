
import 'package:flutter/material.dart';
import '../models/workshop.dart';
import '../services/api_service.dart';

class WorkshopListScreen extends StatefulWidget {
  const WorkshopListScreen({super.key});

  @override
  State<WorkshopListScreen> createState() =>
      _WorkshopListScreenState();
}

class _WorkshopListScreenState extends State<WorkshopListScreen> {
  static const Color purple = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color background = Color(0xFFF8F6FF);
  static const Color lavender = Color(0xFFEAE5FF);

  static const Color green = Color(0xFF21834A);
  static const Color lightGreen = Color(0xFFE1F5E8);
  static const Color red = Color(0xFFD94B45);
  static const Color lightRed = Color(0xFFFFE8E6);

  List<Workshop> workshops = [];
  bool isLoading = true;
  String? errorMessage;

  final Set<int> enrollingIds = {};

  final TextEditingController searchController =
  TextEditingController();

  String selectedFilter = 'All';

  final List<String> filters = [
    'All',
    'Active',
    'Enrolled',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    loadWorkshops();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Load workshops
  Future<void> loadWorkshops() async {
    try {
      final response =
      await ApiService.get('workshops/participant_list.php');

      final List data = response['workshops'] ?? [];

      if (!mounted) return;

      setState(() {
        workshops = data
            .map((item) => Workshop.fromJson(item))
            .toList();

        isLoading = false;
        errorMessage = null;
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
  List<Workshop> get filteredWorkshops {
    final query = searchController.text.trim().toLowerCase();

    return workshops.where((workshop) {
      final matchesSearch =
          workshop.title.toLowerCase().contains(query) ||
              workshop.venue.toLowerCase().contains(query) ||
              workshop.description.toLowerCase().contains(query);

      final status = workshop.status.toLowerCase();

      bool matchesFilter = true;

      switch (selectedFilter) {
        case 'Active':
          matchesFilter = status == 'active';
          break;

        case 'Enrolled':
          matchesFilter = workshop.isEnrolled;
          break;

        case 'Cancelled':
          matchesFilter = status == 'cancelled';
          break;

        case 'All':
        default:
          matchesFilter = true;
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // Filter workshop count
  int filterCount(String filter) {
    switch (filter) {
      case 'Active':
        return workshops
            .where((w) => w.status.toLowerCase() == 'active')
            .length;

      case 'Enrolled':
        return workshops.where((w) => w.isEnrolled).length;

      case 'Cancelled':
        return workshops
            .where((w) => w.status.toLowerCase() == 'cancelled')
            .length;

      default:
        return workshops.length;
    }
  }

  // Confirm enrolment
  Future<void> confirmEnrolment(Workshop workshop) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text(
          'Confirm Enrolment',
          style: TextStyle(
            color: darkPurple,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to enrol in '
              '"${workshop.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text(
              'NOT NOW',
              style: TextStyle(color: purple),
            ),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: purple,
              foregroundColor: Colors.white,
            ),
            child: const Text('YES, ENROL'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await enrolWorkshop(workshop);
    }
  }

  // Enrol in workshop
  Future<void> enrolWorkshop(Workshop workshop) async {
    if (workshop.isEnrolled ||
        !workshop.hasAvailableSeats ||
        workshop.status.toLowerCase() != 'active') {
      return;
    }

    setState(() {
      enrollingIds.add(workshop.id);
    });

    try {
      final response = await ApiService.post(
        'enrol.php',
        {'workshop_id': workshop.id},
      );

      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Enrolment failed.',
        );
      }

      if (!mounted) return;

      await loadWorkshops();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ?? 'Successfully enrolled!',
          ),
          backgroundColor: Colors.green,
        ),
      );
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
        setState(() {
          enrollingIds.remove(workshop.id);
        });
      }
    }
  }

  // Workshop information row
  Widget infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(icon, color: purple, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Status badge
  Widget statusBadge(
      String text,
      Color color,
      Color bgColor,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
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
          color: purple,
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
          borderSide: BorderSide(
            color: lavender,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: purple,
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
              selectedColor: purple,
              side: BorderSide(
                color: isSelected ? purple : lavender,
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
  Widget workshopCard(Workshop workshop) {
    final isEnrolling = enrollingIds.contains(workshop.id);

    final isCancelled =
        workshop.status.toLowerCase() == 'cancelled';

    return Container(
      margin: const EdgeInsets.only(bottom: 17),
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: purple.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Workshop title and badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  workshop.title,
                  style: const TextStyle(
                    color: darkPurple,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (workshop.isEnrolled)
                    statusBadge(
                      'ENROLLED',
                      green,
                      lightGreen,
                    ),

                  if (isCancelled) ...[
                    const SizedBox(height: 6),
                    statusBadge(
                      'CANCELLED',
                      red,
                      lightRed,
                    ),
                  ],
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            workshop.description,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 8),

          infoRow(
            Icons.location_on_outlined,
            workshop.venue,
          ),

          infoRow(
            Icons.calendar_month_outlined,
            workshop.workshopDate,
          ),

          if (workshop.workshopTime.isNotEmpty)
            infoRow(
              Icons.access_time_rounded,
              workshop.workshopTime,
            ),

          infoRow(
            Icons.people_outline,
            'Seats: ${workshop.enrolledCount}/${workshop.capacity}',
          ),

          const SizedBox(height: 19),

          // Enrolled message
          if (workshop.isEnrolled)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF7EE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 19,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'You are enrolled in this workshop',
                      style: TextStyle(
                        color: green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )

          // Cancelled message
          else if (isCancelled)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: lightRed,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    color: red,
                    size: 19,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'This workshop has been cancelled',
                      style: TextStyle(
                        color: red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )

          // Enrolment button
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isEnrolling ||
                    !workshop.hasAvailableSeats
                    ? null
                    : () => confirmEnrolment(workshop),
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: lavender,
                  disabledForegroundColor: darkPurple,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: isEnrolling
                    ? const SizedBox(
                  height: 21,
                  width: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : Text(
                  workshop.hasAvailableSeats
                      ? 'ENROL NOW'
                      : 'WORKSHOP FULL',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedWorkshops = filteredWorkshops;

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: purple,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Available Workshops',
          style: TextStyle(
            color: darkPurple,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: purple,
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
              onPressed: loadWorkshops,
              child: const Text('RETRY'),
            ),
          ],
        ),
      )

          : RefreshIndicator(
        color: purple,
        onRefresh: loadWorkshops,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            20,
            18,
            20,
            25,
          ),
          children: [
            const Text(
              'Explore & Learn',
              style: TextStyle(
                color: darkPurple,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Discover workshops and reserve your seat.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 22),

            // Search
            searchBar(),

            const SizedBox(height: 17),

            // Filters
            filterChips(),

            const SizedBox(height: 23),

            // Workshop heading
            Row(
              children: [
                const Icon(
                  Icons.event_available_rounded,
                  color: purple,
                ),

                const SizedBox(width: 9),

                const Text(
                  'All Workshops',
                  style: TextStyle(
                    color: darkPurple,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const Spacer(),

                Text(
                  '${displayedWorkshops.length} found',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Filtered workshop cards
            if (displayedWorkshops.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 55,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      color: purple,
                      size: 55,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No workshops found.',
                      style: TextStyle(
                        color: darkPurple,
                        fontSize: 16,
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
                          color: purple,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...displayedWorkshops.map(workshopCard),
          ],
        ),
      ),
    );
  }
}
