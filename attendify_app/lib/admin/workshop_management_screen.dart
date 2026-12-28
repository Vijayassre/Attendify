import 'package:flutter/material.dart';
import '../models/workshop.dart';
import '../services/api_service.dart';

class WorkshopManagementScreen extends StatefulWidget {
  const WorkshopManagementScreen({super.key});

  @override
  State<WorkshopManagementScreen> createState() =>
      _WorkshopManagementScreenState();
}

class _WorkshopManagementScreenState
    extends State<WorkshopManagementScreen> {
  static const Color purple = Color(0xFF603BC0);
  static const Color darkPurple = Color(0xFF382078);
  static const Color background = Color(0xFFF8F6FF);
  static const Color lavender = Color(0xFFEAE5FF);

  List<Workshop> workshops = [];
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final venueController = TextEditingController();
  final capacityController = TextEditingController();

  final TextEditingController searchController =
  TextEditingController();

  String selectedFilter = 'All';

  final List<String> filters = [
    'All',
    'Active',
    'Cancelled',
  ];

  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  TimeOfDay? selectedEndTime;

  @override
  void initState() {
    super.initState();
    loadWorkshops();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    capacityController.dispose();
    searchController.dispose();
    super.dispose();
  }

  // Load workshops
  Future<void> loadWorkshops() async {
    try {
      final response =
      await ApiService.get('workshops/list.php');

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
              workshop.description.toLowerCase().contains(query) ||
              workshop.venue.toLowerCase().contains(query);

      final status = workshop.status.toLowerCase();

      bool matchesFilter;

      switch (selectedFilter) {
        case 'Active':
          matchesFilter = status == 'active';
          break;

        case 'Cancelled':
          matchesFilter = status == 'cancelled';
          break;

        default:
          matchesFilter = true;
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // Count workshops for each filter
  int filterCount(String filter) {
    switch (filter) {
      case 'Active':
        return workshops
            .where((w) => w.status.toLowerCase() == 'active')
            .length;

      case 'Cancelled':
        return workshops
            .where((w) => w.status.toLowerCase() == 'cancelled')
            .length;

      default:
        return workshops.length;
    }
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
          borderSide: const BorderSide(
            color: lavender,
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

  // Date formatting
  String formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // Time formatting
  String formatTime(TimeOfDay time) {
    final hour =
    time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;

    final minute =
    time.minute.toString().padLeft(2, '0');

    final period =
    time.period == DayPeriod.am ? 'AM' : 'PM';

    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  // Parse saved time
  TimeOfDay? parseTime(String value) {
    final match = RegExp(
      r'^(0?[1-9]|1[0-2]):([0-5][0-9]) (AM|PM)$',
      caseSensitive: false,
    ).firstMatch(value.trim());

    if (match == null) return null;

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (period == 'PM' && hour != 12) {
      hour += 12;
    }

    if (period == 'AM' && hour == 12) {
      hour = 0;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  // Select date
  Future<void> selectDate(
      BuildContext dialogContext,
      StateSetter setDialogState,
      ) async {
    final date = await showDatePicker(
      context: dialogContext,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: purple,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: darkPurple,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setDialogState(() {
        selectedDate = date;
      });
    }
  }

  // Select start time
  Future<void> selectTime(
      BuildContext dialogContext,
      StateSetter setDialogState,
      ) async {
    final time = await showTimePicker(
      context: dialogContext,
      initialTime: selectedTime ??
          const TimeOfDay(hour: 10, minute: 0),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: false,
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: purple,
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: darkPurple,
              ),
            ),
            child: child!,
          ),
        );
      },
    );

    if (time != null) {
      setDialogState(() {
        selectedTime = time;
      });
    }
  }

  // Select end time
  Future<void> selectEndTime(
      BuildContext dialogContext,
      StateSetter setDialogState,
      ) async {
    final time = await showTimePicker(
      context: dialogContext,
      initialTime: selectedEndTime ??
          const TimeOfDay(hour: 12, minute: 0),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: false,
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: purple,
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: darkPurple,
              ),
            ),
            child: child!,
          ),
        );
      },
    );

    if (time != null) {
      setDialogState(() {
        selectedEndTime = time;
      });
    }
  }

  // Save or update workshop
  Future<void> saveWorkshop({
    required bool isEditing,
    int? workshopId,
  }) async {
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final venue = venueController.text.trim();
    final capacity = int.tryParse(capacityController.text);

    if (title.isEmpty ||
        description.isEmpty ||
        venue.isEmpty ||
        selectedDate == null ||
        selectedTime == null ||
        selectedEndTime == null ||
        capacity == null ||
        capacity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please complete all fields correctly.',
          ),
        ),
      );
      return;
    }

    final startMinutes = selectedTime!.hour * 60 + selectedTime!.minute;
    final endMinutes =
        selectedEndTime!.hour * 60 + selectedEndTime!.minute;

    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be later than start time.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      final data = {
        'title': title,
        'description': description,
        'venue': venue,
        'workshop_date': formatDate(selectedDate!),
        'workshop_time': formatTime(selectedTime!),
        'workshop_end_time': formatTime(selectedEndTime!),
        'capacity': capacity,
      };

      final response = isEditing
          ? await ApiService.post(
        'workshops/update.php',
        {...data, 'id': workshopId},
      )
          : await ApiService.post(
        'workshops/create.php',
        data,
      );

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ??
                (isEditing
                    ? 'Workshop updated successfully.'
                    : 'Workshop created successfully.'),
          ),
          backgroundColor: Colors.green,
        ),
      );

      await loadWorkshops();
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
        setState(() => isSaving = false);
      }
    }
  }

  // Cancel workshop
  Future<void> cancelWorkshop(Workshop workshop) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text('Cancel Workshop?'),
        content: Text(
          'Are you sure you want to cancel "${workshop.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('KEEP'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('CANCEL WORKSHOP'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await ApiService.post(
        'workshops/delete.php',
        {'id': workshop.id},
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ?? 'Workshop cancelled.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await loadWorkshops();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Add or edit workshop dialog
  void showWorkshopDialog({
    bool isEditing = false,
    Workshop? workshop,
  }) {
    titleController.text = workshop?.title ?? '';
    descriptionController.text = workshop?.description ?? '';
    venueController.text = workshop?.venue ?? '';
    capacityController.text =
        workshop?.capacity.toString() ?? '';

    selectedDate = workshop == null
        ? null
        : DateTime.tryParse(workshop.workshopDate);

    selectedTime = workshop == null
        ? null
        : parseTime(workshop.workshopTime);

    selectedEndTime = workshop == null
        ? null
        : parseTime(workshop.workshopEndTime);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: const Color(0xFFFDFBFF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: lavender,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.edit_calendar_rounded,
                          color: purple,
                          size: 32,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Center(
                      child: Text(
                        isEditing
                            ? 'Edit Workshop'
                            : 'Create Workshop',
                        style: const TextStyle(
                          color: darkPurple,
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Center(
                      child: Text(
                        'Enter the workshop information below.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    _buildInput(
                      controller: titleController,
                      label: 'Workshop Title',
                      icon: Icons.event_note_rounded,
                    ),

                    const SizedBox(height: 15),

                    _buildInput(
                      controller: descriptionController,
                      label: 'Description',
                      icon: Icons.description_outlined,
                    ),

                    const SizedBox(height: 15),

                    _buildInput(
                      controller: venueController,
                      label: 'Venue',
                      icon: Icons.location_on_outlined,
                    ),

                    const SizedBox(height: 15),

                    _buildInput(
                      controller: capacityController,
                      label: 'Capacity',
                      icon: Icons.people_outline,
                      keyboardType: TextInputType.number,
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Workshop Date',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: darkPurple,
                      ),
                    ),

                    const SizedBox(height: 9),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: purple,
                          side: const BorderSide(color: purple),
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () => selectDate(
                          dialogContext,
                          setDialogState,
                        ),
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                        ),
                        label: Text(
                          selectedDate == null
                              ? 'Select Workshop Date'
                              : formatDate(selectedDate!),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Workshop Time',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: darkPurple,
                      ),
                    ),

                    const SizedBox(height: 9),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: purple,
                          side: const BorderSide(color: purple),
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () => selectTime(
                          dialogContext,
                          setDialogState,
                        ),
                        icon: const Icon(
                          Icons.access_time_rounded,
                        ),
                        label: Text(
                          selectedTime == null
                              ? 'Select Workshop Time'
                              : formatTime(selectedTime!),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Workshop End Time',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: darkPurple,
                      ),
                    ),

                    const SizedBox(height: 9),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: purple,
                          side: const BorderSide(color: purple),
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () => selectEndTime(
                          dialogContext,
                          setDialogState,
                        ),
                        icon: const Icon(
                          Icons.access_time_filled_rounded,
                        ),
                        label: Text(
                          selectedEndTime == null
                              ? 'Select Workshop End Time'
                              : formatTime(selectedEndTime!),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () => Navigator.pop(dialogContext),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: purple,
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: const Text('CANCEL'),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () {
                              saveWorkshop(
                                isEditing: isEditing,
                                workshopId: workshop?.id,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: purple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : Text(
                              isEditing ? 'UPDATE' : 'SAVE',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Input field
  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: purple),
        filled: true,
        fillColor: lavender.withValues(alpha: 0.35),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: purple.withValues(alpha: 0.12),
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

  // Status badge
  Widget _statusBadge(String status) {
    final cancelled = status.toLowerCase() == 'cancelled';

    final color = cancelled ? Colors.red : Colors.green;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        cancelled ? 'CANCELLED' : 'ACTIVE',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Workshop information row
  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Row(
        children: [
          Icon(
            icon,
            color: purple,
            size: 19,
          ),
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

  // Workshop card
  Widget _workshopCard(Workshop workshop) {
    final cancelled =
        workshop.status.toLowerCase() == 'cancelled';

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: purple.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              _statusBadge(workshop.status),
            ],
          ),

          const SizedBox(height: 12),

          _infoRow(
            Icons.location_on_outlined,
            workshop.venue,
          ),

          _infoRow(
            Icons.calendar_month_outlined,
            workshop.workshopDate,
          ),

          if (workshop.workshopTime.isNotEmpty)
            _infoRow(
              Icons.access_time_rounded,
              workshop.workshopEndTime.isNotEmpty
                  ? '${workshop.workshopTime} – ${workshop.workshopEndTime}'
                  : workshop.workshopTime,
            ),

          _infoRow(
            Icons.people_outline,
            'Capacity: ${workshop.capacity}',
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    showWorkshopDialog(
                      isEditing: true,
                      workshop: workshop,
                    );
                  },
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                  ),
                  label: const Text('EDIT'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: purple,
                    side: const BorderSide(color: purple),
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              if (!cancelled) ...[
                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => cancelWorkshop(workshop),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                    ),
                    label: const Text('CANCEL'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFE9E9),
                      foregroundColor: Colors.red,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // Empty search/filter result
  Widget _emptyResults() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 55),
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
              style: TextStyle(color: purple),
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
            size: 29,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Workshop Management',
          style: TextStyle(
            color: darkPurple,
            fontSize: 23,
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
            const Icon(
              Icons.cloud_off_outlined,
              size: 50,
              color: purple,
            ),
            const SizedBox(height: 12),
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
            110,
          ),
          children: [
            const Text(
              'Manage your workshops',
              style: TextStyle(
                color: darkPurple,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Create, edit and manage workshop details.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 22),

            // Search
            searchBar(),

            const SizedBox(height: 16),

            // Filters
            filterChips(),

            const SizedBox(height: 23),

            // Workshop heading
            Row(
              children: [
                const Icon(
                  Icons.event_note_rounded,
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

            // Workshop results
            if (displayedWorkshops.isEmpty)
              _emptyResults()
            else
              ...displayedWorkshops.map(_workshopCard),
          ],
        ),
      ),

      floatingActionButton: Padding(
        padding: const EdgeInsets.only(
          bottom: 8,
          right: 5,
        ),
        child: FloatingActionButton.extended(
          onPressed: () => showWorkshopDialog(),
          backgroundColor: const Color(0xFFE3DEFF),
          foregroundColor: darkPurple,
          elevation: 5,
          icon: const Icon(
            Icons.add_rounded,
            size: 27,
          ),
          label: const Text(
            'Add Workshop',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}