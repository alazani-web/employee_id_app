
import 'dart:convert';
import 'package:flutter/material.dart';
import '../widgets/action_sheet.dart';
import 'package:provider/provider.dart';
import '../providers/employee_provider.dart';
import '../models/employee.dart';
import '../utils/renewal_calculator.dart';
import '../widgets/action_result_dialog.dart';
import '../widgets/renewal_dialog.dart';
import '../widgets/app_date_picker.dart';
import '../widgets/confirm_delete_dialog.dart';
import 'import_screen.dart';
import '../widgets/empty_state.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  int selectedFilter = 0;
  final TextEditingController searchController = TextEditingController();

  final List<String> filters = [
    "الكل",
    "نشط",
    "تنتهي قريباً",
    "منتهي",
  ];

  DateTime? _parseEmployeeDate(String value) {
    return RenewalCalculator.parseDate(value);
  }

  Map<String, dynamic> _getCalculatedStatus(String expiryDateStr) {
    final expiryDate = _parseEmployeeDate(expiryDateStr);
    if (expiryDate == null) {
      return {'status': 'سارية', 'daysLeft': null};
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final difference = expiryDate.difference(today).inDays;

    if (difference < 0) {
      return {'status': 'منتهية', 'daysLeft': difference};
    }
    if (difference <= 30) {
      return {'status': 'تحتاج متابعة', 'daysLeft': difference};
    }
    return {'status': 'سارية', 'daysLeft': difference};
  }

  DateTime calculateSaudiRenewalDate(DateTime startDate, int monthsToAdd) {
    return RenewalCalculator.calculateRenewalDate(
      expiryDate: startDate,
      renewalMonths: monthsToAdd,
    );
  }

  Future<String?> _showCustomDatePicker(
    BuildContext context, {
    DateTime? initialDate,
  }) async {
    return AppDatePicker.show(
      context,
      initialDate: initialDate ?? DateTime.now(),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final employeeProvider = Provider.of<EmployeeProvider>(context);
    final allEmployees = employeeProvider.employees;

    final filteredEmployees = allEmployees.where((emp) {
      final matchesSearch = emp.name.contains(searchController.text) ||
          emp.idNumber.contains(searchController.text);
      if (!matchesSearch) return false;

      final statusData = _getCalculatedStatus(emp.expiryDate);
      final currentStatus = statusData['status'];

      if (selectedFilter == 0) return true;
      if (selectedFilter == 1) {
        return currentStatus == "سارية" || currentStatus == "نشط";
      }
      if (selectedFilter == 2) {
        return currentStatus == "تحتاج متابعة" ||
            currentStatus == "تنتهي قريباً";
      }
      if (selectedFilter == 3) {
        return currentStatus == "منتهية" || currentStatus == "منتهي";
      }

      return true;
    }).toList();

    filteredEmployees.sort((a, b) {
      final aStatus = _getCalculatedStatus(a.expiryDate);
      final bStatus = _getCalculatedStatus(b.expiryDate);

      final aDays = aStatus['daysLeft'] as int?;
      final bDays = bStatus['daysLeft'] as int?;

      if (aDays == null && bDays == null) {
        return a.name.compareTo(b.name);
      }
      if (aDays == null) return 1;
      if (bDays == null) return -1;

      final byDays = aDays.compareTo(bDays);
      if (byDays != 0) return byDays;

      return a.name.compareTo(b.name);
    });

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            const SizedBox(height: 15),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TextField(
                controller: searchController,
                textAlign: TextAlign.right,
                onChanged: (val) => setState(() {}),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: "البحث بالاسم أو رقم الهوية...",
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: List.generate(filters.length, (index) {
                  bool active = selectedFilter == index;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: index == filters.length - 1 ? 0 : 6.0,
                      ),
                      child: GestureDetector(
                        onTap: () => setState(() => selectedFilter = index),
                        child: Container(
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xff1D4ED8)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: active
                                  ? const Color(0xff1D4ED8)
                                  : Colors.grey.shade200,
                            ),
                          ),
                          child: Text(
                            filters[index],
                            style: TextStyle(
                              color: active ? Colors.white : Colors.black87,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              color: const Color(0xFFF7F8FC),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    const Expanded(
                      flex: 1,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'الحالة',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const Expanded(
                      flex: 1,
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          'رقم الهوية',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'اسم الموظف',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: filteredEmployees.isEmpty
                  ? EmptyState(
                      icon: Icons.people_outline,
                      title: allEmployees.isEmpty
                          ? 'لا يوجد موظفون مسجلون'
                          : 'لم يتم العثور على موظفين',
                      subtitle: allEmployees.isEmpty
                          ? 'اضغط + لإضافة موظف جديد أو استيراد ملف'
                          : 'جرّب تغيير كلمات البحث أو الفلتر',
                    )
                  : ListView.separated(
                      itemCount: filteredEmployees.length,
                      separatorBuilder: (context, index) =>
                          Divider(height: 1, color: Colors.grey.shade100),
                      itemBuilder: (context, index) {
                        final emp = filteredEmployees[index];
                        final statusData =
                            _getCalculatedStatus(emp.expiryDate);

                        return GestureDetector(
                          onSecondaryTap: () {
  _showEmployeeActionsModal(context, emp);
},
                          onLongPress: () =>
                              _showEmployeeActionsModal(context, emp),
                          child: InkWell(
                            onTap: null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 20,
                              ),
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 1,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: _buildStatusBadge(
                                              statusData['status'],
                                            ),
                                          ),
                                          if (statusData['daysLeft'] !=
                                              null) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              statusData['daysLeft'] < 0
                                                  ? "متأخرة ${statusData['daysLeft'].abs()} يوم"
                                                  : "متبقي ${statusData['daysLeft']} يوم",
                                              textAlign: TextAlign.left,
                                              style: const TextStyle(
                                                fontSize: 9.5,
                                                color: Color(0xFF111827),
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Column(
                                        children: [
                                          Text(
                                            emp.idNumber.isEmpty
                                                ? '-'
                                                : emp.idNumber,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF111827),
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          const Text(
                                            'رقم الهوية',
                                            style: TextStyle(
                                              color: Color(0xFF9CA3AF),
                                              fontSize: 9,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: Directionality(
                                          textDirection: TextDirection.rtl,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Text(
                                                  emp.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.right,
                                                  style: const TextStyle(
                                                    color: Color(0xFF111827),
                                                    fontSize: 13.5,
                                                    fontWeight:
                                                        FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Align(
                                                alignment:
                                                    Alignment.centerRight,
                                                child: Text(
                                                  emp.expiryDate,
                                                  textAlign: TextAlign.right,
                                                  style: const TextStyle(
                                                    color: Color(0xFF6B7280),
                                                    fontSize: 10.5,
                                                    fontWeight:
                                                        FontWeight.w400,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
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
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddActionChoiceDialog(context),
          backgroundColor: const Color(0xff0D2869),
          shape: const CircleBorder(),
          elevation: 3,
          child: const Icon(
            Icons.add,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }

  void _showAddActionChoiceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 24,
          ),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xffF1F5F9),
                      radius: 18,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.black54,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const Text(
                      'اختر العملية',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    showAddEmployeeDialog(context);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xffF1F5F9),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xffEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_outlined,
                            color: Color(0xff2563EB),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'إضافة موظف',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'إضافة موظف جديد إلى النظام',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    Future.microtask(() {
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ImportScreen(),
                        ),
                      );
                    });
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xffF1F5F9),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xffEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.file_upload_outlined,
                            color: Color(0xff2563EB),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'استيراد موظفين',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'استيراد موظفين من ملف بيانات',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff0F172A),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      'إغلاق',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = const Color(0xffE8F5E9);
    Color text = const Color(0xff2E7D32);

    if (status == "تحتاج متابعة" || status == "تنتهي قريباً") {
      bg = const Color(0xffFFF7ED);
      text = const Color(0xffD97706);
    } else if (status == "منتهية" || status == "منتهي") {
      bg = const Color(0xffFFEBEE);
      text = const Color(0xffC62828);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: text,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showEmployeeActionsModal(BuildContext context, Employee emp) {
    ActionSheet.show(
      context,
      title: 'إجراءات الموظف',
      subtitle: emp.name,
      headerIcon: Icons.edit_note_rounded,
      actions: [
        ActionSheetItem(
          label: 'السجل',
          icon: Icons.visibility_outlined,
          iconColor: const Color(0xff2563EB),
          backgroundColor: const Color(0xffF0F5FF),
          onTap: () => _showLogsDialog(context, emp),
        ),
        ActionSheetItem(
          label: 'تعديل',
          icon: Icons.edit_outlined,
          iconColor: const Color(0xff2563EB),
          backgroundColor: const Color(0xffF0F5FF),
          onTap: () => _showEditEmployeeDialog(context, emp),
        ),
        ActionSheetItem(
          label: 'تجديد',
          icon: Icons.autorenew_rounded,
          iconColor: const Color(0xff16A34A),
          backgroundColor: const Color(0xffF0FDF4),
          onTap: () => _showRenewDialog(context, emp),
        ),
        ActionSheetItem(
          label: 'حذف',
          icon: Icons.delete_outline_rounded,
          iconColor: const Color(0xffDC2626),
          backgroundColor: const Color(0xffFEF2F2),
          onTap: () => _confirmDelete(context, emp),
        ),
      ],
    );
  }

  void _showEditEmployeeDialog(BuildContext context, Employee emp) {
    final nameController = TextEditingController(text: emp.name);
    final idController = TextEditingController(text: emp.idNumber);
    final dateController = TextEditingController(text: emp.expiryDate);

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 24,
          ),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xffF3F4F6),
                      radius: 16,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.grey,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const Text(
                      'تعديل بيانات الموظف',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'اسم الموظف',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  decoration: _inputStyle('أدخل اسم الموظف...'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'رقم الهوية / الإقامة',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: idController,
                  decoration: _inputStyle('أدخل رقم الهوية...'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'تاريخ انتهاء الإقامة',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: dateController,
                  readOnly: true,
                  onTap: () async {
                    final pickedDate = await _showCustomDatePicker(context);
                    if (pickedDate != null) {
                      dateController.text = pickedDate;
                    }
                  },
                  decoration: _inputStyle('YYYY-MM-DD').copyWith(
                    prefixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      color: Color(0xFF1D4ED8),
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () async {
                          final updated = emp.copyWith(
                            name: nameController.text,
                            idNumber: idController.text,
                            expiryDate: dateController.text,
                          );

                          Provider.of<EmployeeProvider>(
                            context,
                            listen: false,
                          ).updateEmployee(updated);

                          Navigator.pop(ctx);

                          await Future<void>.delayed(
                            const Duration(milliseconds: 180),
                          );

                          if (!mounted) return;

                          await ActionResultDialog.show(
                            context,
                            type: ActionResultType.success,
                            title: 'تم تعديل بيانات الموظف',
                            name: updated.name,
                            message: 'تم حفظ التعديلات بنجاح',
                          );
                        },
                        child: const Text(
                          'حفظ',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xffF3F4F6),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(
                          'إلغاء',
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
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
  }

 
void showAddEmployeeDialog(BuildContext context) {
  final nameController = TextEditingController();
  final idController = TextEditingController();
  final dateController = TextEditingController();

  showDialog(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 28,
          vertical: 24,
        ),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xffF3F4F6),
                    radius: 16,
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.grey,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const Text(
                    'إضافة موظف جديد',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'اسم الموظف',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: nameController,
                decoration: _inputStyle('أدخل اسم الموظف...'),
              ),
              const SizedBox(height: 12),
              const Text(
                'رقم الهوية / الإقامة',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: idController,
                decoration: _inputStyle('أدخل رقم الهوية...'),
              ),
              const SizedBox(height: 12),
              const Text(
                'تاريخ انتهاء الإقامة',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: dateController,
                readOnly: true,
                onTap: () async {
                  final pickedDate = await _showCustomDatePicker(context);
                  if (pickedDate != null) {
                    dateController.text = pickedDate;
                  }
                },
                decoration: _inputStyle('YYYY-MM-DD').copyWith(
                  prefixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    color: Color(0xFF1D4ED8),
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () async {
                        final name = nameController.text.trim();
                        final idNumber = idController.text.trim();

                        if (name.isEmpty) return;

                        String normalizeId(String value) {
                          var result = value.trim();
                          const arabic = '٠١٢٣٤٥٦٧٨٩';
                          const western = '0123456789';

                          for (int i = 0; i < arabic.length; i++) {
                            result = result.replaceAll(
                              arabic[i],
                              western[i],
                            );
                          }

                          return result.replaceAll(
                            RegExp(r'[\s\-_/+,]+'),
                            '',
                          );
                        }

                        String normalizeName(String value) {
                          return value
                              .trim()
                              .toLowerCase()
                              .replaceAll(RegExp(r'\s+'), '')
                              .replaceAll('أ', 'ا')
                              .replaceAll('إ', 'ا')
                              .replaceAll('آ', 'ا')
                              .replaceAll('ة', 'ه');
                        }

                        final provider = Provider.of<EmployeeProvider>(
                          context,
                          listen: false,
                        );

                        final idKey = normalizeId(idNumber);
                        final nameKey = normalizeName(name);

                        final duplicate = provider.employees.any((employee) {
                          final existingId = normalizeId(employee.idNumber);
                          final existingName = normalizeName(employee.name);

                          return (idKey.isNotEmpty &&
                                  idKey == existingId) ||
                              (idKey.isEmpty &&
                                  nameKey.isNotEmpty &&
                                  nameKey == existingName &&
                                  existingId.isEmpty);
                        });

                        if (duplicate) {
                          await showDialog<void>(
                            context: context,
                            builder: (noticeContext) => Directionality(
                              textDirection: TextDirection.rtl,
                              child: AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                title: const Text(
                                  'الموظف مكرر',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                content: const Text(
                                  'هذا الشخص مسجل مسبقًا في قائمة الموظفين.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(noticeContext),
                                    child: const Text('حسنًا'),
                                  ),
                                ],
                              ),
                            ),
                          );
                          return;
                        }

                        final newEmp = Employee(
                          id: DateTime.now()
                              .millisecondsSinceEpoch
                              .toString(),
                          name: name,
                          idNumber: idNumber,
                          expiryDate: dateController.text.isEmpty
                              ? "2026-10-01"
                              : dateController.text,
                          status: "سارية",
                        );

                        try {
                          await provider.addEmployee(newEmp);

                          if (!ctx.mounted || !mounted) return;

                          Navigator.pop(ctx);

                          await Future<void>.delayed(
                            const Duration(milliseconds: 180),
                          );

                          if (!mounted) return;

                          await ActionResultDialog.show(
                            context,
                            type: ActionResultType.success,
                            title: 'تمت إضافة الموظف بنجاح',
                            name: newEmp.name,
                            message: 'تم حفظ بيانات الموظف ${newEmp.name} بنجاح.',
                          );
                        } catch (e) {
                          if (!ctx.mounted || !mounted) return;

                          await ActionResultDialog.show(
                            context,
                            type: ActionResultType.error,
                            title: 'تعذرت إضافة الموظف',
                            name: newEmp.name,
                            message: 'حدث خطأ أثناء حفظ بيانات الموظف.',
                          );
                        }
                      },
                      child: const Text(
                        'حفظ',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xffF3F4F6),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text(
                        'إلغاء',
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                       
                          ),
                        ),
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
  }

  Future<void> _showRenewDialog(
    BuildContext context,
    Employee emp,
  ) async {
    final result = await RenewalDialog.show(
      context,
      employeeName: emp.name,
      expiryDate: emp.expiryDate,
    );

    if (result == null || !mounted) return;

    await Provider.of<EmployeeProvider>(
      context,
      listen: false,
    ).renewEmployeeId(emp.id, result.formattedDate);

    if (!mounted) return;

    setState(() {});

    await ActionResultDialog.show(
      context,
      type: ActionResultType.success,
      title: 'تم تجديد الهوية بنجاح',
      name: emp.name,
      message: 'تم حفظ تاريخ التجديد الجديد: ${result.formattedDate}',
    );
  }

  void _showLogsDialog(BuildContext context, Employee emp) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 24,
          ),
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xffF3F4F6),
                      radius: 16,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: Colors.grey,
                        ),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const Text(
                      'سجل الإجراءات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.maxFinite,
                  child: emp.logs.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            "لا يوجد سجلات حالية",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: emp.logs.length,
                          itemBuilder: (context, i) => ListTile(
                            leading: const Icon(
                              Icons.history,
                              size: 16,
                              color: Color(0xff2563EB),
                            ),
                            title: Text(
                              emp.logs[i],
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffF3F4F6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "إغلاق",
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Employee emp) async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'تأكيد حذف الموظف',
      message:
          'هل أنت متأكد من حذف الموظف ${emp.name}؟\nلا يمكن التراجع عن هذا الإجراء.',
    );

    if (!confirmed || !mounted) return;

    try {
      final provider = Provider.of<EmployeeProvider>(
        context,
        listen: false,
      );

      await provider.removeEmployee(emp.id);

      if (!mounted) return;

      final stillExists = provider.employees.any(
        (employee) => employee.id == emp.id,
      );

      if (stillExists) {
        throw Exception('لم يتم حذف الموظف من القائمة');
      }

      setState(() {});

      await ActionResultDialog.show(
        context,
        type: ActionResultType.delete,
        title: 'تم حذف الموظف بنجاح',
        name: emp.name,
        message: 'تم حذف الموظف ${emp.name} من قائمة الموظفين.',
      );
    } catch (e) {
      if (!mounted) return;

      await ActionResultDialog.show(
        context,
        type: ActionResultType.error,
        title: 'تعذر حذف الموظف',
        name: emp.name,
        message: 'حدث خطأ أثناء حذف الموظف ${emp.name}.',
      );
    }
  }

  InputDecoration _inputStyle(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Colors.grey,
        fontSize: 12,
      ),
      filled: true,
      fillColor: const Color(0xffFAFAFA),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFF1D4ED8),
        ),
      ),
    );
  }
}
