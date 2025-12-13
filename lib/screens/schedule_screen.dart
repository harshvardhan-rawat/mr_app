import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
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
      floatingActionButton: GlassActionButton(
        icon: Icons.add_alarm_rounded,
        label: "Schedule Visit",
        color: Colors.indigo,
        onPressed: () => _showAddApptDialog(context, state, _selectedDate),
      ),
      body: Row(
        children: [
          StaggeredItem(
            index: 0,
            child: Container(
              width: 340,
              margin: const EdgeInsets.fromLTRB(16, 10, 0, 32),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.blue.withOpacity(0.1),
                        blurRadius: 30,
                        offset: const Offset(0, 10))
                  ]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: Colors.white.withOpacity(0.8)),
                    ),
                    child: Column(
                      children: [
                        // Month Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left,
                                  color: Color(0xFF1A1F36)),
                              onPressed: () => setState(() => _selectedDate =
                                  DateTime(_selectedDate.year,
                                      _selectedDate.month - 1, 1)),
                            ),
                            Text(
                              DateFormat('MMMM yyyy').format(_selectedDate),
                              style: const TextStyle(
                                  color: Color(0xFF1A1F36),
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right,
                                  color: Color(0xFF1A1F36)),
                              onPressed: () => setState(() => _selectedDate =
                                  DateTime(_selectedDate.year,
                                      _selectedDate.month + 1, 1)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Days Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: ["M", "T", "W", "T", "F", "S", "S"]
                              .map((d) => Text(d,
                                  style: TextStyle(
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
                              final hasEvent = state.appointments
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
                                                .withOpacity(0.5),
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
                                          bottom: 8,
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
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 16),
                                    decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.7),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color:
                                                Colors.white.withOpacity(0.6)),
                                        boxShadow: [
                                          BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.03),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4))
                                        ]),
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
                                        const SizedBox(width: 20),
                                        Container(
                                            width: 1,
                                            height: 32,
                                            color: Colors.grey.shade200),
                                        const SizedBox(width: 20),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(appt.doctorName,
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
                                              state.deleteAppointment(appt.id);
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(const SnackBar(
                                                      content: Text(
                                                          "Visit marked as complete!")));
                                            }),
                                        const SizedBox(width: 16),
                                        IconButton(
                                            icon: Icon(
                                                Icons.delete_outline_rounded,
                                                color: Colors.grey.shade400,
                                                size: 20),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            tooltip: "Delete Visit",
                                            onPressed: () {
                                              state.deleteAppointment(appt.id);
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
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10))
                      ]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Schedule Visit",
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
                            border: Border.all(color: Colors.grey.shade200)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Doctor>(
                              hint: Text("Select Doctor",
                                  style:
                                      TextStyle(color: Colors.grey.shade500)),
                              value: selectedDoc,
                              isExpanded: true,
                              icon: Icon(Icons.keyboard_arrow_down_rounded,
                                  color: Colors.indigo.shade300),
                              items: allDocs
                                  .map((d) => DropdownMenuItem(
                                      value: d,
                                      child: Text(d.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600))))
                                  .toList(),
                              onChanged: (d) => setSt(() => selectedDoc = d)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Date & Time Row
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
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
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14, horizontal: 16),
                                decoration: BoxDecoration(
                                    color:
                                        Colors.indigo.shade50.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: Colors.indigo.withOpacity(0.1))),
                                child: Row(children: [
                                  Icon(Icons.calendar_today_rounded,
                                      size: 18, color: Colors.indigo.shade400),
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
                            child: GestureDetector(
                              onTap: () async {
                                final t = await showDialog<TimeOfDay>(
                                    context: context,
                                    builder: (ctx) {
                                      TimeOfDay tempTime = selectedTime;
                                      return Dialog(
                                          backgroundColor: Colors.white,
                                          surfaceTintColor: Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(28)),
                                          child: Container(
                                            height: 480, // Taller
                                            width: 360, // Wider
                                            padding: const EdgeInsets.fromLTRB(
                                                28, 32, 28, 28),
                                            child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Text("Set Visit Time",
                                                      style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 22,
                                                          color:
                                                              Color(0xFF1A1F36),
                                                          letterSpacing: -0.5)),
                                                  const SizedBox(height: 32),
                                                  Expanded(
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                          color: const Color(
                                                              0xFFF8F9FA),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(24),
                                                          border: Border.all(
                                                              color: const Color(
                                                                  0xFFEDF2F7))),
                                                      child: ClipRRect(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(24),
                                                        child: CupertinoTheme(
                                                          data: const CupertinoThemeData(
                                                              textTheme: CupertinoTextThemeData(
                                                                  dateTimePickerTextStyle: TextStyle(
                                                                      fontSize:
                                                                          26,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w500,
                                                                      color: Color(
                                                                          0xFF1A1F36),
                                                                      fontFamily:
                                                                          'Roboto'))),
                                                          child:
                                                              CupertinoDatePicker(
                                                            mode:
                                                                CupertinoDatePickerMode
                                                                    .time,
                                                            initialDateTime:
                                                                DateTime(
                                                                    2022,
                                                                    1,
                                                                    1,
                                                                    selectedTime
                                                                        .hour,
                                                                    selectedTime
                                                                        .minute),
                                                            onDateTimeChanged:
                                                                (dt) {
                                                              tempTime = TimeOfDay(
                                                                  hour: dt.hour,
                                                                  minute: dt
                                                                      .minute);
                                                            },
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 32),
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx),
                                                          style: TextButton.styleFrom(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      vertical:
                                                                          20),
                                                              foregroundColor:
                                                                  Colors.grey
                                                                      .shade600,
                                                              shape: RoundedRectangleBorder(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              16))),
                                                          child: const Text(
                                                              "Cancel",
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  fontSize:
                                                                      16)),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 16),
                                                      Expanded(
                                                        child: ElevatedButton(
                                                          onPressed: () =>
                                                              Navigator.pop(ctx,
                                                                  tempTime),
                                                          style: ElevatedButton.styleFrom(
                                                              backgroundColor:
                                                                  const Color(
                                                                      0xFF4E5AE8),
                                                              foregroundColor:
                                                                  Colors.white,
                                                              elevation: 0,
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      vertical:
                                                                          20),
                                                              shape: RoundedRectangleBorder(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              16))),
                                                          child: const Text(
                                                              "Set Time",
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                  fontSize:
                                                                      16)),
                                                        ),
                                                      )
                                                    ],
                                                  )
                                                ]),
                                          ));
                                    });
                                if (t != null) setSt(() => selectedTime = t);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14, horizontal: 16),
                                decoration: BoxDecoration(
                                    color:
                                        Colors.orange.shade50.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: Colors.orange.withOpacity(0.1))),
                                child: Row(children: [
                                  Icon(Icons.access_time_rounded,
                                      size: 18, color: Colors.orange.shade400),
                                  const SizedBox(width: 10),
                                  Text(
                                    DateFormat('h:mm a').format(DateTime(
                                        2022,
                                        1,
                                        1,
                                        selectedTime.hour,
                                        selectedTime.minute)),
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
                                  color: Colors.grey.shade400, fontSize: 13),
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
                                  state.addAppointment(
                                      selectedDoc!.id,
                                      selectedDoc!.name,
                                      finalDateTime,
                                      noteCtrl.text);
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
                                      borderRadius: BorderRadius.circular(12))),
                              child: const Text("Confirm Schedule"))
                        ],
                      )
                    ],
                  ),
                ),
              );
            }));
  }
}
