import 'package:flutter/material.dart';
import 'package:flutter_contacts/models/properties/event.dart';
import 'package:flutter_contacts/models/labels/label.dart';
import 'package:flutter_contacts/models/labels/event_label.dart';

Future<Event?> showEventDialog(BuildContext context, {Event? event}) async {
  final now = DateTime.now();
  int month = event?.month ?? now.month;
  int day = event?.day ?? now.day;
  // Default to including year for new events, preserve existing state for editing
  bool hasYear = event == null ? true : (event.year != null);
  int year = event?.year ?? now.year;

  EventLabel initialLabel = event?.label.label ?? EventLabel.other;
  EventLabel label = initialLabel.isSupported
      ? initialLabel
      : EventLabel.values.firstWhere(
          (l) => l.isSupported,
          orElse: () => EventLabel.other,
        );
  String? custom = event?.label.customLabel;

  // Month names
  final monthNames = [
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
    'Dec',
  ];

  // Get days in month, handling leap years
  int daysInMonth(int m, int? y) {
    if (m == 2) {
      if (y != null && (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0))) {
        return 29; // Leap year
      }
      return 28;
    }
    if ([4, 6, 9, 11].contains(m)) return 30;
    return 31;
  }

  return showDialog<Event>(
    context: context,
    builder: (ctx) => _EventDialogContent(
      event: event,
      now: now,
      monthNames: monthNames,
      daysInMonth: daysInMonth,
      initialMonth: month,
      initialDay: day,
      initialHasYear: hasYear,
      initialYear: year,
      initialLabel: label,
      initialCustom: custom,
    ),
  );
}

class _EventDialogContent extends StatefulWidget {
  final Event? event;
  final DateTime now;
  final List<String> monthNames;
  final int Function(int, int?) daysInMonth;
  final int initialMonth;
  final int initialDay;
  final bool initialHasYear;
  final int initialYear;
  final EventLabel initialLabel;
  final String? initialCustom;

  const _EventDialogContent({
    required this.event,
    required this.now,
    required this.monthNames,
    required this.daysInMonth,
    required this.initialMonth,
    required this.initialDay,
    required this.initialHasYear,
    required this.initialYear,
    required this.initialLabel,
    this.initialCustom,
  });

  @override
  State<_EventDialogContent> createState() => _EventDialogContentState();
}

class _EventDialogContentState extends State<_EventDialogContent> {
  late int month;
  late int day;
  late bool hasYear;
  late int year;
  late EventLabel label;
  late bool isCustom;
  late TextEditingController customC;
  late FixedExtentScrollController monthController;
  late FixedExtentScrollController dayController;
  late FixedExtentScrollController yearController;

  @override
  void initState() {
    super.initState();
    month = widget.initialMonth;
    day = widget.initialDay;
    hasYear = widget.initialHasYear;
    year = widget.initialYear;
    label = widget.initialLabel;
    isCustom = label == EventLabel.custom;
    customC = TextEditingController(text: widget.initialCustom ?? '');
    monthController = FixedExtentScrollController(initialItem: month - 1);
    dayController = FixedExtentScrollController(initialItem: day - 1);
    yearController = FixedExtentScrollController(initialItem: year - 1900);
  }

  @override
  void dispose() {
    monthController.dispose();
    dayController.dispose();
    yearController.dispose();
    customC.dispose();
    super.dispose();
  }

  void _adjustDayToValid() {
    final maxDay = widget.daysInMonth(month, hasYear ? year : null);
    if (day > maxDay) {
      // Move to closest valid day (e.g., 31 -> 30, 29 -> 28)
      day = maxDay;
    }
  }

  @override
  Widget build(BuildContext context) {
    _adjustDayToValid();
    final maxDay = widget.daysInMonth(month, hasYear ? year : null);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Ensure day controller position matches the adjusted day value
    // This is needed when maxDay changes and day was adjusted
    if (dayController.hasClients) {
      final currentIndex = dayController.selectedItem;
      if (currentIndex != day - 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && dayController.hasClients) {
            dayController.jumpToItem(day - 1);
          }
        });
      }
    }

    return AlertDialog(
      title: Text(widget.event == null ? 'Add Event' : 'Edit Event'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Year toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Include Year',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  Switch(
                    value: hasYear,
                    onChanged: (value) {
                      setState(() {
                        hasYear = value;
                        if (!value) {
                          year = widget.now.year;
                        }
                        _adjustDayToValid();
                      });
                      // Update day controller after rebuild to reflect the adjusted day
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && dayController.hasClients) {
                          dayController.jumpToItem(day - 1);
                        }
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Wheel pickers
              SizedBox(
                height: 200,
                child: Row(
                  children: [
                    // Month wheel
                    Expanded(
                      child: _WheelPicker(
                        controller: monthController,
                        itemCount: 12,
                        builder: (context, index) {
                          if (index < 0 || index >= 12) return null;
                          final isSelected = index == month - 1;
                          return Center(
                            child: Text(
                              widget.monthNames[index],
                              style: TextStyle(
                                fontSize: isSelected ? 20 : 16,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected ? colorScheme.primary : null,
                              ),
                            ),
                          );
                        },
                        onChanged: (index) {
                          setState(() {
                            month = index + 1;
                            _adjustDayToValid();
                          });
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && dayController.hasClients) {
                              dayController.jumpToItem(day - 1);
                            }
                          });
                        },
                      ),
                    ),
                    // Day wheel
                    Expanded(
                      key: ValueKey('day_$maxDay'),
                      child: _DayWheel(
                        controller: dayController,
                        maxDay: maxDay,
                        selectedDay: day,
                        onDayChanged: (newDay) {
                          setState(() {
                            day = newDay;
                          });
                        },
                        theme: theme,
                      ),
                    ),
                    // Year wheel (only if hasYear is true)
                    if (hasYear)
                      Expanded(
                        child: _WheelPicker(
                          controller: yearController,
                          itemCount: 201,
                          builder: (context, index) {
                            if (index < 0 || index > 200) return null;
                            final yearValue = index + 1900;
                            final isSelected = yearValue == year;
                            return Center(
                              child: Text(
                                '$yearValue',
                                style: TextStyle(
                                  fontSize: isSelected ? 20 : 16,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? colorScheme.primary
                                      : null,
                                ),
                              ),
                            );
                          },
                          onChanged: (index) {
                            setState(() {
                              year = index + 1900;
                              _adjustDayToValid();
                            });
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && dayController.hasClients) {
                                dayController.jumpToItem(day - 1);
                              }
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Label dropdown
              DropdownButtonFormField<EventLabel>(
                initialValue: label,
                decoration: const InputDecoration(labelText: 'Label'),
                items: EventLabel.values
                    .where((l) => l.isSupported)
                    .map((l) => DropdownMenuItem(value: l, child: Text(l.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      label = v;
                      isCustom = v == EventLabel.custom;
                    });
                  }
                },
              ),
              if (isCustom) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: customC,
                  decoration: const InputDecoration(
                    labelText: 'Custom Label',
                    hintText: 'Enter custom label',
                  ),
                  textCapitalization: TextCapitalization.words,
                  autocorrect: false,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final lbl = isCustom && customC.text.isNotEmpty
                ? Label(EventLabel.custom, customC.text)
                : Label(label);
            Navigator.pop(
              context,
              Event(
                year: hasYear ? year : null,
                month: month,
                day: day,
                label: lbl,
                metadata: widget.event?.metadata,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// Reusable wheel picker widget
class _WheelPicker extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int itemCount;
  final Widget? Function(BuildContext, int) builder;
  final ValueChanged<int> onChanged;

  const _WheelPicker({
    required this.controller,
    required this.itemCount,
    required this.builder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListWheelScrollView.useDelegate(
      itemExtent: 50,
      physics: const FixedExtentScrollPhysics(),
      controller: controller,
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        builder: builder,
        childCount: itemCount,
      ),
    );
  }
}

// Separate widget for day wheel to ensure proper controller synchronization
class _DayWheel extends StatefulWidget {
  final FixedExtentScrollController controller;
  final int maxDay;
  final int selectedDay;
  final ValueChanged<int> onDayChanged;
  final ThemeData theme;

  const _DayWheel({
    required this.controller,
    required this.maxDay,
    required this.selectedDay,
    required this.onDayChanged,
    required this.theme,
  });

  @override
  State<_DayWheel> createState() => _DayWheelState();
}

class _DayWheelState extends State<_DayWheel> {
  @override
  void initState() {
    super.initState();
    // Ensure controller is positioned correctly when widget is created
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.hasClients) {
        final targetIndex = (widget.selectedDay - 1).clamp(
          0,
          widget.maxDay - 1,
        );
        if (widget.controller.selectedItem != targetIndex) {
          widget.controller.jumpToItem(targetIndex);
        }
      }
    });
  }

  @override
  void didUpdateWidget(_DayWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update controller position when maxDay or selectedDay changes
    if (oldWidget.maxDay != widget.maxDay ||
        oldWidget.selectedDay != widget.selectedDay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.controller.hasClients) {
          final targetIndex = (widget.selectedDay - 1).clamp(
            0,
            widget.maxDay - 1,
          );
          if (widget.controller.selectedItem != targetIndex) {
            widget.controller.jumpToItem(targetIndex);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = widget.theme.colorScheme;
    return ListWheelScrollView.useDelegate(
      itemExtent: 50,
      physics: const FixedExtentScrollPhysics(),
      controller: widget.controller,
      onSelectedItemChanged: (index) {
        if (index >= 0 && index < widget.maxDay) {
          widget.onDayChanged(index + 1);
        }
      },
      childDelegate: ListWheelChildBuilderDelegate(
        builder: (context, index) {
          if (index < 0 || index >= widget.maxDay) return null;
          final isSelected = index == widget.selectedDay - 1;
          return Center(
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: isSelected ? 20 : 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? colorScheme.primary : null,
              ),
            ),
          );
        },
        childCount: widget.maxDay,
      ),
    );
  }
}
