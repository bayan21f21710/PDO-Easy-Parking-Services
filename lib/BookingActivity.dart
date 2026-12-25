
import 'package:flutter/material.dart';
import 'BookingData.dart';
import 'DatabaseHelper.dart';
import 'FirestoreService.dart';

class BookingActivity extends StatefulWidget {
  final int userId;

  const BookingActivity({
    super.key,
    required this.userId,
  });

  @override
  State<BookingActivity> createState() => _BookingActivityState();
}

class _BookingActivityState extends State<BookingActivity> {
  final nameController = TextEditingController();
  final plateController = TextEditingController();
  final daysController = TextEditingController();

  String? selectedVehicle;
  String? selectedSlot;
  DateTime? selectedDate;
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  double totalAmount = 0;
  bool isSaving = false;

  static const int maxBookingDays = 50;

  final List<String> parkingSlots = List.generate(
    20,
        (index) => 'P${(index + 1).toString().padLeft(2, '0')}',
  );

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  // Reset all fields without deleting saved bookings
  void resetForm() {
    nameController.clear();
    plateController.clear();
    daysController.clear();

    setState(() {
      selectedVehicle = null;
      selectedSlot = null;
      selectedDate = null;
      startTime = null;
      endTime = null;
      totalAmount = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All fields have been cleared'),
      ),
    );
  }

  void calculate() {
    int days = int.tryParse(daysController.text) ?? 0;

    if (days <= 0 || days > maxBookingDays) {
      setState(() {
        totalAmount = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Booking duration must be between 1 and 50 days',
          ),
        ),
      );
      return;
    }

    setState(() {
      totalAmount = days * 2.0;
    });
  }

  Future<void> chooseDate() async {
    DateTime? date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  Future<void> chooseStartTime() async {
    TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time != null && mounted) {
      setState(() {
        startTime = time;
        endTime = null;
      });
    }
  }

  Future<void> chooseEndTime() async {
    TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: startTime ?? TimeOfDay.now(),
    );

    if (time != null && mounted) {
      setState(() {
        endTime = time;
      });
    }
  }

  Future<void> saveBooking() async {
    if (isSaving) return;

    int days = int.tryParse(daysController.text) ?? 0;

    if (days <= 0 || days > maxBookingDays) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Booking duration must be between 1 and 50 days',
          ),
        ),
      );
      return;
    }

    if (nameController.text.trim().isEmpty ||
        selectedVehicle == null ||
        plateController.text.trim().isEmpty ||
        selectedDate == null ||
        startTime == null ||
        endTime == null ||
        selectedSlot == null ||
        totalAmount != days * 2.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please complete all fields and calculate amount',
          ),
        ),
      );
      return;
    }

    int startMinutes =
        startTime!.hour * 60 + startTime!.minute;

    int endMinutes =
        endTime!.hour * 60 + endTime!.minute;

    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time'),
        ),
      );
      return;
    }

    String start = formatTime(startTime!);
    String end = formatTime(endTime!);

    setState(() {
      isSaving = true;
    });

    try {
      for (int i = 0; i < days; i++) {
        DateTime bookingDay = selectedDate!.add(
          Duration(days: i),
        );

        bool available =
        await FirestoreService.instance.isSlotAvailable(
          parkingDate: formatDate(bookingDay),
          startTime: start,
          endTime: end,
          slotNumber: selectedSlot!,
        );

        if (!mounted) return;

        if (!available) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${selectedSlot!} is already booked on '
                    '${formatDate(bookingDay)} at this time',
              ),
            ),
          );
          return;
        }
      }

      final newBooking = BookingData(
        customerName: nameController.text.trim(),
        vehicleType: selectedVehicle!,
        plateNumber: plateController.text.trim(),
        parkingDate: formatDate(selectedDate!),
        numberOfDays: days,
        totalAmount: totalAmount,
        startTime: start,
        endTime: end,
        slotNumber: selectedSlot!,
      );

      String firestoreId =
      await FirestoreService.instance.addBooking(newBooking);

      await DatabaseHelper.instance.insertBooking(
        newBooking,
        widget.userId,
        firestoreId: firestoreId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking saved successfully!'),
        ),
      );

      nameController.clear();
      plateController.clear();
      daysController.clear();

      setState(() {
        selectedVehicle = null;
        selectedSlot = null;
        selectedDate = null;
        startTime = null;
        endTime = null;
        totalAmount = 0;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving booking: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    plateController.dispose();
    daysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('PDO - Add New Booking'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.local_parking,
                size: 75,
                color: Colors.blue,
              ),

              const SizedBox(height: 10),

              const Text(
                'PDO Easy Parking Services',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Employee Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),

              const SizedBox(height: 18),

              DropdownButtonFormField<String>(
                initialValue: selectedVehicle,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Vehicle Type',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.directions_car),
                ),
                items: [
                  'BMW',
                  'Toyota',
                  'Mercedes-Benz',
                  'Nissan',
                  'Hyundai',
                  'Honda',
                  'Kia',
                  'Other',
                ].map((vehicle) {
                  return DropdownMenuItem<String>(
                    value: vehicle,
                    child: Text(vehicle),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedVehicle = value;
                  });
                },
              ),

              const SizedBox(height: 18),

              TextField(
                controller: plateController,
                decoration: const InputDecoration(
                  labelText: 'Car Plate Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.confirmation_number),
                ),
              ),

              const SizedBox(height: 18),

              DropdownButtonFormField<String>(
                initialValue: selectedSlot,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Parking Slot',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_parking),
                ),
                items: parkingSlots.map((slot) {
                  return DropdownMenuItem<String>(
                    value: slot,
                    child: Text(slot),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedSlot = value;
                  });
                },
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: chooseDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    selectedDate == null
                        ? 'Select Parking Date'
                        : formatDate(selectedDate!),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: chooseStartTime,
                  icon: const Icon(Icons.access_time),
                  label: Text(
                    startTime == null
                        ? 'Select Start Time'
                        : 'Start: ${formatTime(startTime!)}',
                  ),
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: chooseEndTime,
                  icon: const Icon(Icons.access_time_filled),
                  label: Text(
                    endTime == null
                        ? 'Select End Time'
                        : 'End: ${formatTime(endTime!)}',
                  ),
                ),
              ),

              const SizedBox(height: 18),

              TextField(
                controller: daysController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Number of Days (Maximum 50)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.date_range),
                ),
                onChanged: (value) {
                  setState(() {
                    totalAmount = 0;
                  });
                },
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: calculate,
                  child: const Text('CALCULATE'),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Total Amount: ${totalAmount.toStringAsFixed(2)} OMR',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),

              const SizedBox(height: 25),

              // Save Booking and Reset buttons
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 55,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : saveBooking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                        child: isSaving
                            ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                            : const Text(
                          'SAVE BOOKING',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: SizedBox(
                      height: 55,
                      child: OutlinedButton.icon(
                        onPressed: isSaving ? null : resetForm,
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                          'RESET',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
