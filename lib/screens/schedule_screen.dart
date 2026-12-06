import 'dart:ui';
import 'package:flutter/material.dart';

import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
import '../../providers/doctors_provider.dart';
import '../../providers/appointments_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../widgets/common_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDate = DateTime.now();

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final doctorsProvider = context.watch<DoctorsProvider>();
    final appointmentsProvider = context.watch<AppointmentsProvider>();
    final navProvider = context.watch<NavigationProvider>();

    final today = DateTime.now();
    final dailyAppointments = appointmentsProvider.appointments.where((a) {
      final isSameDay = _isSameDay(a.date, _selectedDate);
      final matchesSearch = a.doctorName
          .toLowerCase()
          .contains(navProvider.searchQuery.toLowerCase());
      return isSameDay && matchesSearch;
    }).toList();
    dailyAppointments.sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: View.of(context).viewInsets.bottom == 0
          ? GradientFloatingActionButton(
              icon: Icons.add_alarm_rounded,
              label: "Schedule Visit",
              onPressed: () => _showAddApptDialog(context, doctorsProvider,
                  appointmentsProvider, _selectedDate),
            )
          : null,
      body: Row(
        children: [
          StaggeredItem(
            index: 0,
            child: Container(
              width: 240,
              margin: const EdgeInsets.fromLTRB(12, 10, 0, 32),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF1A237E).withValues(alpha: 0.10),
                        blurRadius: 24,
                        offset: const Offset(0, 12)),
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4)),
                  ]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.95),
                          Colors.white.withValues(alpha: 0.85),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9)),
                    ),
                    child: Column(
                      children: [
                        // Month Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left,
                                  size: 20, color: Color(0xFF1A1F36)),
                              onPressed: () => setState(() => _selectedDate =
                                  DateTime(_selectedDate.year,
                                      _selectedDate.month - 1, 1)),
                            ),
                            Text(
                              DateFormat('MMMM yyyy').format(_selectedDate),
                              style: const TextStyle(
                                  color: Color(0xFF1A1F36),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right,
                                  size: 20, color: Color(0xFF1A1F36)),
                              onPressed: () => setState(() => _selectedDate =
                                  DateTime(_selectedDate.year,
                                      _selectedDate.month + 1, 1)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Days Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: ["M", "T", "W", "T", "F", "S", "S"]
                              .map((d) => Text(d,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.bold)))
                              .toList(),
                        ),
                        const SizedBox(height: 12),
                        // Calendar Grid
                        Expanded(
                          child: GridView.builder(
                            padding: EdgeInsets.zero,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                            ),
                            itemCount: 42, // 6 weeks
                            itemBuilder: (context, index) {
                              // Calculate date
                              final firstDayOfMonth = DateTime(
                                  _selectedDate.year, _selectedDate.month, 1);
                              final dayOffset = firstDayOfMonth.weekday - 1;
                              final cellDate = firstDayOfMonth
                                  .add(Duration(days: index - dayOffset));

                              final isSelected =
                                  _isSameDay(cellDate, _selectedDate);
                              final isSameMonth =
                                  cellDate.month == _selectedDate.month;
                              final hasEvent = appointmentsProvider.appointments
                                  .any((a) => _isSameDay(a.date, cellDate));
                              final isToday = _isSameDay(cellDate, today);

                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedDate = cellDate),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? const LinearGradient(colors: [
                                            Color(0xFF4facfe),
                                            Color(0xFF00f2fe)
                                          ])
                                        : null,
                                    color: isSelected
                                        ? null
                                        : Colors.transparent, // Transparent
                                    borderRadius: BorderRadius.circular(10),
                                    border: isToday && !isSelected
                                        ? Border.all(
                                            color: const Color(0xFF4facfe)
                                                .withValues(alpha: 0.5),
                                            width: 1.5)
                                        : null,
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Text(
                                        "${cellDate.day}",
                                        style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : (isSameMonth
                                                    ? const Color(0xFF1A1F36)
                                                    : Colors.grey.shade400),
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: 13),
                                      ),
                                      if (hasEvent)
                                        Positioned(
                                          bottom: 4,
                                          child: Container(
                                            width: 4,
                                            height: 4,
                                            decoration: BoxDecoration(
                                                color: isSelected
                                                    ? Colors.white
                                                    : const Color(0xFF00C6FF),
                                                shape: BoxShape.circle),
                                          ),
                                        )
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StaggeredItem(
                  index: 1,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                _isSameDay(_selectedDate, today)
                                    ? "Today's Schedule"
                                    : "Planned Visits",
                                style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A1F36))),
                            Text(
                                "${dailyAppointments.length} visits • ${_selectedDate.day} ${_selectedDate.month}/${_selectedDate.year}",
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: dailyAppointments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.5),
                                      shape: BoxShape.circle),
                                  child: Icon(Icons.event_available_rounded,
                                      size: 64,
                                      color: Colors.indigo
                                          .withValues(alpha: 0.2))),
                              const SizedBox(height: 16),
                              Text("No visits planned for this day",
                                  style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 16)),
                              const SizedBox(
                                  height: 100), // Push layout upwards
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 32),
                          itemCount: dailyAppointments.length,
                          addAutomaticKeepAlives: false, // Less memory
                          addRepaintBoundaries: true, // Isolate repaints
                          itemBuilder: (context, index) {
                            final appt = dailyAppointments[index];
                            final timeStr =
                                "${appt.date.hour > 12 ? appt.date.hour - 12 : (appt.date.hour == 0 ? 12 : appt.date.hour)}:${appt.date.minute.toString().padLeft(2, '0')} ${appt.date.hour >= 12 ? 'PM' : 'AM'}";

                            return RepaintBoundary(
                              child: StaggeredItem(
                                index: index,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                          color: const Color(0xFF1A237E)
                                              .withValues(alpha: 0.06),
                                          blurRadius: 12,
                                          offset: const Offset(0, 6)),
                                      BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.03),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2)),
                                    ],
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 16),
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Colors.white
                                                .withValues(alpha: 0.98),
                                            Colors.white
                                                .withValues(alpha: 0.92),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.9))),
                                    child: Row(
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(timeStr,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14,
                                                    color: Color(0xFF1A1F36))),
                                            const SizedBox(height: 4),
                                            Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFE0E7FF),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4)),
                                                child: const Text("Visit",
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        color:
                                                            Color(0xFF4338CA),
                                                        fontWeight:
                                                            FontWeight.w600)))
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                            width: 1,
                                            height: 32,
                                            color: Colors.grey.shade200),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(appt.doctorName,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 15,
                                                      color:
                                                          Color(0xFF1A1F36))),
                                              const SizedBox(height: 2),
                                              Icon(Icons.notes_rounded,
                                                  size: 14,
                                                  color: Colors.grey.shade400),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                            icon: const Icon(
                                                Icons
                                                    .check_circle_outline_rounded,
                                                color: Color(0xFF10B981),
                                                size: 24),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            tooltip: "Complete Visit",
                                            onPressed: () {
                                              appointmentsProvider
                                                  .deleteAppointment(appt.id);
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(
                                                      content: Text(
                                                          "Visit marked as complete!")));
                                            }),
                                        IconButton(
                                            icon: Icon(
                                                Icons.delete_outline_rounded,
                                                color: Colors.grey.shade400,
                                                size: 20),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            tooltip: "Delete Visit",
                                            onPressed: () {
                                              appointmentsProvider
                                                  .deleteAppointment(appt.id);
                                            }),
                                        IconButton(
                                            icon: Icon(Icons.edit_rounded,
                                                color: Colors.blue.shade400,
                                                size: 20),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            tooltip: "Edit Visit",
                                            onPressed: () {
                                              _showAddApptDialog(
                                                  context,
                                                  doctorsProvider,
                                                  appointmentsProvider,
                                                  _selectedDate,
                                                  existingAppt: appt);
                                            }),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  void _showAddApptDialog(BuildContext context, DoctorsProvider doctorsProvider,
      AppointmentsProvider appointmentsProvider, DateTime initialDate,
      {Appointment? existingAppt}) {
    final isEdit = existingAppt != null;
    final noteCtrl =
        TextEditingController(text: isEdit ? existingAppt.notes : "");
    DateTime selectedDate = isEdit ? existingAppt.date : initialDate;
    TimeOfDay selectedTime = isEdit
        ? TimeOfDay(
            hour: existingAppt.date.hour, minute: existingAppt.date.minute)
        : TimeOfDay.now();

    List<Doctor> allDocs =
        doctorsProvider.categories.expand((c) => c.doctors).toList();

    Doctor? selectedDoc;
    if (isEdit) {
      try {
        selectedDoc = allDocs.firstWhere((d) => d.id == existingAppt.doctorId);
      } catch (e) {
        // Doc might be deleted, handle gracefully if needed or just leave null
      }
    } else {
      selectedDoc = allDocs.isNotEmpty ? allDocs.first : null;
    }

    showDialog(
        context: context,
        builder: (ctx) => Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(
              child: SingleChildScrollView(
                child: StatefulBuilder(builder: (context, setSt) {
                  return Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      width: 400,
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10))
                          ]),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isEdit ? "Edit Visit" : "Schedule Visit",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo.shade900,
                                letterSpacing: -0.5,
                              )),
                          const SizedBox(height: 24),

                          // Doctor Selector
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: Colors.grey.shade200)),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Doctor>(
                                  hint: Text("Select Doctor",
                                      style: TextStyle(
                                          color: Colors.grey.shade500)),
                                  value: selectedDoc,
                                  isExpanded: true,
                                  icon: Icon(Icons.keyboard_arrow_down_rounded,
                                      color: Colors.indigo.shade300),
                                  items: allDocs.map((d) {
                                    return DropdownMenuItem(
                                      value: d,
                                      child: Text(d.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                    );
                                  }).toList(),
                                  onChanged: (d) =>
                                      setSt(() => selectedDoc = d)),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Date & Time Row
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    // The picker asserts that initialDate is
                                    // within [firstDate, lastDate], so widen the
                                    // range to include dates far in the past or
                                    // future (e.g. old appointments)
                                    final now = DateTime.now();
                                    var first = DateTime(
                                        now.year - 1, now.month, now.day);
                                    var last = DateTime(
                                        now.year + 1, now.month, now.day);
                                    final initial = DateTime(selectedDate.year,
                                        selectedDate.month, selectedDate.day);
                                    if (initial.isBefore(first)) first = initial;
                                    if (initial.isAfter(last)) last = initial;
                                    final d = await showDatePicker(
                                        context: context,
                                        initialDate: initial,
                                        firstDate: first,
                                        lastDate: last);
                                    if (d != null)
                                      setSt(() => selectedDate = d);
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                        color: Colors.indigo.shade50
                                            .withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.indigo
                                                .withValues(alpha: 0.1))),
                                    child: Row(children: [
                                      Icon(Icons.calendar_today_rounded,
                                          size: 18,
                                          color: Colors.indigo.shade400),
                                      const SizedBox(width: 10),
                                      Text(
                                        "${selectedDate.day}/${selectedDate.month}",
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.indigo.shade900),
                                      )
                                    ]),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final t = await showTimePicker(
                                        context: context,
                                        initialTime: selectedTime);
                                    if (t != null)
                                      setSt(() => selectedTime = t);
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                        color: Colors.orange.shade50
                                            .withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.orange
                                                .withValues(alpha: 0.1))),
                                    child: Row(children: [
                                      Icon(Icons.access_time_rounded,
                                          size: 18,
                                          color: Colors.orange.shade400),
                                      const SizedBox(width: 10),
                                      Text(
                                        selectedTime.format(context),
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.indigo.shade900),
                                      )
                                    ]),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Notes Area
                          TextField(
                              controller: noteCtrl,
                              maxLines: 3,
                              decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.grey.shade50,
                                  hintText: "Purpose / Notes...",
                                  hintStyle: TextStyle(
                                      color: Colors.grey.shade400,
                                      fontSize: 13),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none),
                                  contentPadding: const EdgeInsets.all(16))),

                          const SizedBox(height: 24),

                          // Actions
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  style: TextButton.styleFrom(
                                      foregroundColor: Colors.grey.shade600,
                                      textStyle: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  child: const Text("Cancel")),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                  onPressed: () {
                                    if (selectedDoc != null) {
                                      final finalDateTime = DateTime(
                                          selectedDate.year,
                                          selectedDate.month,
                                          selectedDate.day,
                                          selectedTime.hour,
                                          selectedTime.minute);

                                      if (isEdit) {
                                        appointmentsProvider.updateAppointment(
                                            existingAppt.id,
                                            doctorId: selectedDoc!.id,
                                            doctorName: selectedDoc!.name,
                                            date: finalDateTime,
                                            notes: noteCtrl.text);
                                      } else {
                                        appointmentsProvider.addAppointment(
                                            selectedDoc!.id,
                                            selectedDoc!.name,
                                            finalDateTime,
                                            noteCtrl.text);
                                      }
                                      Navigator.pop(ctx);
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF4E5AE8),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12))),
                                  child: Text(isEdit
                                      ? "Update Visit"
                                      : "Confirm Schedule"))
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                }),
              ),
            )));
  }
}
