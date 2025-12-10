import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/data_models.dart';
import '../../providers/app_state.dart';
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
    var state = context.watch<AppState>();
    final today = DateTime.now();
    final dailyAppointments = state.appointments
        .where((a) => _isSameDay(a.date, _selectedDate))
        .toList();
    dailyAppointments.sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddApptDialog(context, state, _selectedDate),
        label: const Text("Schedule Visit"),
        icon: const Icon(Icons.add_alarm_rounded),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Row(
        children: [
          Container(
            width: 90,
            margin: const EdgeInsets.fromLTRB(16, 32, 0, 32),
            decoration: BoxDecoration(
                color: const Color(0xFF1A1F36),
                borderRadius: BorderRadius.circular(45),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 4))
                ]),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Text(
                    "${[
                      'Jan',
                      'Feb',
                      'Mar',
                      'Apr',
                      'May',
                      'Jun',
                      'Jul',
                      'Aug',
                      'Sep',
                      'Oct',
                      'Nov',
                      'Dec'
                    ][_selectedDate.month - 1]}",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.white70)),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: 30,
                    itemBuilder: (context, index) {
                      final date = today.add(Duration(days: index));
                      final isSelected = _isSameDay(date, _selectedDate);
                      final hasEvent = state.appointments
                          .any((a) => _isSameDay(a.date, date));

                      return GestureDetector(
                        onTap: () => setState(() => _selectedDate = date),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 12),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF4E5AE8)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                          color: const Color(0xFF4E5AE8)
                                              .withOpacity(0.4),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4))
                                    ]
                                  : null),
                          child: Column(children: [
                            Text(
                                [
                                  "Mon",
                                  "Tue",
                                  "Wed",
                                  "Thu",
                                  "Fri",
                                  "Sat",
                                  "Sun"
                                ][date.weekday - 1],
                                style: TextStyle(
                                    fontSize: 10,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white54,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text("${date.day}",
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70)),
                            if (hasEvent && !isSelected)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 4,
                                height: 4,
                                decoration: const BoxDecoration(
                                    color: Color(0xFF4E5AE8),
                                    shape: BoxShape.circle),
                              )
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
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
                Expanded(
                  child: dailyAppointments.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.5),
                                      shape: BoxShape.circle),
                                  child: Icon(Icons.event_available_rounded,
                                      size: 64,
                                      color: Colors.indigo.withOpacity(0.2))),
                              const SizedBox(height: 16),
                              Text("No visits planned for this day",
                                  style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 16)),
                              TextButton(
                                  onPressed: () => _showAddApptDialog(
                                      context, state, _selectedDate),
                                  child: const Text("Add Visit +"))
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(32),
                          itemCount: dailyAppointments.length,
                          itemBuilder: (context, index) {
                            final appt = dailyAppointments[index];
                            final timeStr =
                                "${appt.date.hour > 12 ? appt.date.hour - 12 : (appt.date.hour == 0 ? 12 : appt.date.hour)}:${appt.date.minute.toString().padLeft(2, '0')} ${appt.date.hour >= 12 ? 'PM' : 'AM'}";

                            return StaggeredItem(
                              index: index,
                              child: HoverCard(
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.white.withOpacity(0.6)),
                                      boxShadow: [
                                        BoxShadow(
                                            color:
                                                Colors.black.withOpacity(0.02),
                                            blurRadius: 15,
                                            offset: const Offset(0, 5))
                                      ]),
                                  child: Row(
                                    children: [
                                      Column(
                                        children: [
                                          Text(timeStr,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: Color(0xFF1A1F36))),
                                          const SizedBox(height: 4),
                                          Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                  color: Colors.indigo.shade50,
                                                  borderRadius:
                                                      BorderRadius.circular(4)),
                                              child: const Text("Visit",
                                                  style: TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.indigo,
                                                      fontWeight:
                                                          FontWeight.bold)))
                                        ],
                                      ),
                                      const SizedBox(width: 24),
                                      Container(
                                          width: 2,
                                          height: 50,
                                          color: Colors.grey.shade100),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(appt.doctorName,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 18,
                                                    color: Color(0xFF1A1F36))),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(Icons.notes_rounded,
                                                    size: 14,
                                                    color:
                                                        Colors.grey.shade500),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                    child: Text(appt.notes,
                                                        style: TextStyle(
                                                            color: Colors
                                                                .grey.shade600,
                                                            fontSize: 13),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis)),
                                              ],
                                            )
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                          icon: const Icon(
                                              Icons
                                                  .check_circle_outline_rounded,
                                              color: Colors.green,
                                              size: 28),
                                          tooltip: "Complete Visit",
                                          onPressed: () {
                                            state.deleteAppointment(appt.id);
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(const SnackBar(
                                                    content: Text(
                                                        "Visit marked as complete!"),
                                                    duration:
                                                        Duration(seconds: 1)));
                                          }),
                                      const SizedBox(width: 8),
                                      IconButton(
                                          icon: Icon(
                                              Icons.delete_outline_rounded,
                                              color: Colors.grey.shade400),
                                          onPressed: () =>
                                              state.deleteAppointment(appt.id)),
                                    ],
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

  void _showAddApptDialog(
      BuildContext context, AppState state, DateTime initialDate) {
    final noteCtrl = TextEditingController();
    DateTime selectedDate = initialDate;
    TimeOfDay selectedTime = TimeOfDay.now();
    Doctor? selectedDoc;
    List<Doctor> allDocs = state.categories.expand((c) => c.doctors).toList();

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(builder: (context, setSt) {
              return AlertDialog(
                title: const Text("Schedule New Visit"),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButton<Doctor>(
                          hint: const Text("Select Doctor"),
                          value: selectedDoc,
                          isExpanded: true,
                          items: allDocs
                              .map((d) => DropdownMenuItem(
                                  value: d, child: Text(d.name)))
                              .toList(),
                          onChanged: (d) => setSt(() => selectedDoc = d)),
                      const SizedBox(height: 20),
                      const Text("Date & Time",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: Colors.grey)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final d = await showDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime.now()
                                        .subtract(const Duration(days: 365)),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365)));
                                if (d != null) setSt(() => selectedDate = d);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8)),
                                child: Row(children: [
                                  const Icon(Icons.calendar_today, size: 16),
                                  const SizedBox(width: 8),
                                  Text(
                                      "${selectedDate.day}/${selectedDate.month}/${selectedDate.year}")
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
                                if (t != null) setSt(() => selectedTime = t);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    border:
                                        Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8)),
                                child: Row(children: [
                                  const Icon(Icons.access_time, size: 16),
                                  const SizedBox(width: 8),
                                  Text(selectedTime.format(context))
                                ]),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                          controller: noteCtrl,
                          decoration: const InputDecoration(
                              labelText: "Visit Purpose / Notes",
                              border: OutlineInputBorder(),
                              hintText: "e.g., Deliver samples,Discuss Cardio"))
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Cancel")),
                  ElevatedButton(
                      onPressed: () {
                        if (selectedDoc != null) {
                          final finalDateTime = DateTime(
                              selectedDate.year,
                              selectedDate.month,
                              selectedDate.day,
                              selectedTime.hour,
                              selectedTime.minute);
                          state.addAppointment(selectedDoc!.id,
                              selectedDoc!.name, finalDateTime, noteCtrl.text);
                          Navigator.pop(ctx);
                        }
                      },
                      child: const Text("Schedule"))
                ],
              );
            }));
  }
}
