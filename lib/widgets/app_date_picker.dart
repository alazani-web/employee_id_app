
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hijri_core/hijri_core.dart' as hijri;

class AppDatePicker {
  static const Color primaryBlue = Color(0xff1565C0);

  static Future<String?> show(
    BuildContext context, {
    DateTime? initialDate,
  }) {
    final date = initialDate ?? DateTime.now();

    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _UnifiedDatePickerDialog(
        initialDate: DateTime(date.year, date.month, date.day),
      ),
    );
  }
}

class _MonthYearChoice {
  const _MonthYearChoice(this.month, this.year);

  final int month;
  final int year;
}

class _UnifiedDatePickerDialog extends StatefulWidget {
  const _UnifiedDatePickerDialog({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_UnifiedDatePickerDialog> createState() =>
      _UnifiedDatePickerDialogState();
}

class _UnifiedDatePickerDialogState
    extends State<_UnifiedDatePickerDialog> {
  static const List<String> _gregorianMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل',
    'مايو', 'يونيو', 'يوليو', 'أغسطس',
    'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  static const List<String> _hijriMonths = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر',
    'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان',
    'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];

  static const List<String> _weekDays = [
    'أحد', 'اثنين', 'ثلاثاء', 'أربعاء',
    'خميس', 'جمعة', 'سبت',
  ];

  late int _day;
  late int _month;
  late int _year;

  bool _isHijri = false;

  @override
  void initState() {
    super.initState();
    _setFromGregorian(widget.initialDate);
  }

  int get _currentYear {
    return _isHijri
        ? _HijriDate.fromGregorian(DateTime.now()).year
        : DateTime.now().year;
  }

  int get _daysInMonth {
    return _isHijri
        ? _HijriDate.daysInMonth(_year, _month)
        : DateUtils.getDaysInMonth(_year, _month);
  }

  List<String> get _months =>
      _isHijri ? _hijriMonths : _gregorianMonths;

  String get _calendarName => _isHijri ? 'هجري' : 'ميلادي';

  String get _conversionLabel =>
      _isHijri ? 'التحويل إلى الميلادي' : 'التحويل إلى الهجري';

  IconData get _conversionIcon =>
      _isHijri ? Icons.calendar_month_rounded : Icons.nights_stay_rounded;

  void _setFromGregorian(DateTime date) {
    if (_isHijri) {
      final result = _HijriDate.fromGregorian(date);
      _day = result.day;
      _month = result.month;
      _year = result.year;
    } else {
      _day = date.day;
      _month = date.month;
      _year = date.year;
    }
  }

  DateTime _selectedGregorian() {
    if (_isHijri) {
      return _HijriDate(_year, _month, _day).toGregorian();
    }

    return DateTime(_year, _month, _day);
  }

  String _digits(Object value) => value.toString();

  String _formatGregorian(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  int get _firstWeekdayOffset {
    final firstDate = _isHijri
        ? _HijriDate(_year, _month, 1).toGregorian()
        : DateTime(_year, _month, 1);

    return firstDate.weekday % 7;
  }

  String get _monthYearTitle =>
      '${_months[_month - 1]} ${_digits(_year)}';

  String get _selectedTitle =>
      '${_digits(_day)} ${_months[_month - 1]} ${_digits(_year)}';

  String get _weekdayLabel =>
      _weekDays[_selectedGregorian().weekday % 7];

  void _toggleCalendar() {
    final currentDate = _selectedGregorian();

    setState(() {
      _isHijri = !_isHijri;
      _setFromGregorian(currentDate);
    });

    HapticFeedback.selectionClick();
  }

  void _selectDay(int day) {
    if (day < 1 || day > _daysInMonth) return;

    setState(() {
      _day = day;
    });

    HapticFeedback.selectionClick();
  }

  void _moveMonth(int amount) {
    setState(() {
      _month += amount;

      if (_month > 12) {
        _month = 1;
        _year++;
      } else if (_month < 1) {
        _month = 12;
        _year--;
      }

      if (_day > _daysInMonth) {
        _day = _daysInMonth;
      }
    });

    HapticFeedback.selectionClick();
  }

  Future<void> _showMonthYearPicker() async {
    int tempMonth = _month;
    int tempYear = _year;

    final minYear = _currentYear - 50;
    final maxYear = _currentYear + 50;
    final months = _months;

    final result = await showDialog<_MonthYearChoice>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Dialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 330),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'اختيار الشهر والسنة',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'الشهر',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int>(
                          value: tempMonth,
                          isExpanded: true,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xffF5F8FE),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: List.generate(12, (index) {
                            return DropdownMenuItem<int>(
                              value: index + 1,
                              child: Text(months[index]),
                            );
                          }),
                          onChanged: (value) {
                            if (value == null) return;
                            setDialogState(() {
                              tempMonth = value;
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'السنة',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<int>(
                          value: tempYear,
                          isExpanded: true,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xffF5F8FE),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: List.generate(
                            maxYear - minYear + 1,
                            (index) {
                              final year = minYear + index;
                              return DropdownMenuItem<int>(
                                value: year,
                                child: Text(_digits(year)),
                              );
                            },
                          ),
                          onChanged: (value) {
                            if (value == null) return;
                            setDialogState(() {
                              tempYear = value;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext),
                                child: const Text('إلغاء'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      AppDatePicker.primaryBlue,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  Navigator.pop(
                                    dialogContext,
                                    _MonthYearChoice(
                                      tempMonth,
                                      tempYear,
                                    ),
                                  );
                                },
                                child: const Text('تطبيق'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      _month = result.month;
      _year = result.year;

      if (_day > _daysInMonth) {
        _day = _daysInMonth;
      }
    });

    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final date = _selectedGregorian();

    final offset = _firstWeekdayOffset;
    final days = _daysInMonth;
    final rows = (offset + days + 6) ~/ 7;
    final totalCells = rows * 7;

    final availableHeight = screenHeight * 0.88;
    final compact = availableHeight < 560;
    final cellHeight = compact ? 34.0 : 39.0;
    final gridHeight = rows * cellHeight + (rows - 1) * 4;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        backgroundColor: Colors.white,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 390,
            maxHeight: availableHeight,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(compact),
                _buildMonthNavigation(compact),
                _buildWeekDays(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: SizedBox(
                    height: gridHeight,
                    child: GridView.builder(
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalCells,
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        crossAxisSpacing: 4,
                        mainAxisSpacing: 4,
                        mainAxisExtent: cellHeight,
                      ),
                      itemBuilder: (context, index) {
                        final day = index - offset + 1;

                        if (day < 1 || day > days) {
                          return const SizedBox.shrink();
                        }

                        return _buildDayCell(day);
                      },
                    ),
                  ),
                ),
                _buildGregorianHint(date),
                _buildActions(date, compact),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool compact) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        17,
        compact ? 11 : 14,
        17,
        compact ? 10 : 13,
      ),
      color: const Color(0xffF7FAFF),
      child: Row(
        children: [
          Container(
            width: compact ? 38 : 43,
            height: compact ? 38 : 43,
            decoration: BoxDecoration(
              color: AppDatePicker.primaryBlue.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: AppDatePicker.primaryBlue,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'اختيار التاريخ',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _selectedTitle,
                  style: TextStyle(
                    fontSize: compact ? 16 : 18,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xff172554),
                  ),
                ),
                Text(
                  '$_weekdayLabel · $_calendarName',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'إغلاق',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthNavigation(bool compact) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 10, 15, 0),
      height: compact ? 41 : 46,
      decoration: BoxDecoration(
        color: const Color(0xffEAF1FC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _moveMonth(-1),
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: AppDatePicker.primaryBlue,
              size: 27,
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _showMonthYearPicker,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      _monthYearTitle,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xff263859),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.arrow_drop_down_rounded,
                    color: AppDatePicker.primaryBlue,
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _moveMonth(1),
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: AppDatePicker.primaryBlue,
              size: 27,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekDays() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 9, 15, 5),
      child: Row(
        children: _weekDays.map((day) {
          return Expanded(
            child: Center(
              child: Text(
                day,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Color(0xff475569),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDayCell(int day) {
    final selected = day == _day;
    final today = _isToday(day);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => _selectDay(day),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppDatePicker.primaryBlue
                : today
                    ? const Color(0xffEAF2FF)
                    : Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? AppDatePicker.primaryBlue
                  : today
                      ? AppDatePicker.primaryBlue.withValues(alpha: .4)
                      : const Color(0xffE2E8F0),
            ),
          ),
          child: Text(
            _digits(day),
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected || today
                  ? FontWeight.w800
                  : FontWeight.w600,
              color: selected ? Colors.white : const Color(0xff172033),
            ),
          ),
        ),
      ),
    );
  }

  bool _isToday(int day) {
    final today = DateTime.now();

    if (_isHijri) {
      final h = _HijriDate.fromGregorian(today);
      return h.year == _year && h.month == _month && h.day == day;
    }

    return today.year == _year &&
        today.month == _month &&
        today.day == day;
  }

  Widget _buildGregorianHint(DateTime date) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 10, 15, 1),
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xffEEF4FF),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppDatePicker.primaryBlue,
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'التاريخ الميلادي: '
              '${_digits(date.day)} ${_gregorianMonths[date.month - 1]} '
              '${_digits(date.year)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xff263859),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(DateTime date, bool compact) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        15,
        compact ? 9 : 11,
        15,
        compact ? 12 : 14,
      ),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: compact ? 40 : 44,
            child: OutlinedButton.icon(
              onPressed: _toggleCalendar,
              icon: Icon(_conversionIcon, size: 18),
              label: Text(
                _conversionLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppDatePicker.primaryBlue,
                side: BorderSide(
                  color: AppDatePicker.primaryBlue.withValues(alpha: .35),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: compact ? 40 : 44,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black54,
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'إلغاء',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: compact ? 40 : 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, _formatGregorian(date));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppDatePicker.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'تأكيد',
                      style: TextStyle(fontWeight: FontWeight.bold),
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
}

class _HijriDate {
  const _HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static _HijriDate fromGregorian(DateTime date) {
    final result = hijri.toHijri(
      DateTime.utc(date.year, date.month, date.day),
    );

    if (result == null) {
      throw StateError('تعذر تحويل التاريخ الميلادي إلى الهجري.');
    }

    return _HijriDate(result.hy, result.hm, result.hd);
  }

  DateTime toGregorian() {
    final result = hijri.toGregorian(year, month, day);

    if (result == null) {
      throw StateError('تعذر تحويل التاريخ الهجري إلى الميلادي.');
    }

    return DateTime(result.year, result.month, result.day);
  }

  static int daysInMonth(int year, int month) {
    return hijri.daysInHijriMonth(year, month);
  }
}
