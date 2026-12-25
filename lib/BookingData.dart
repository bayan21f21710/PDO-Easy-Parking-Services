
class BookingData {
  final int? id;
  final String? firestoreId;

  final String customerName;
  final String vehicleType;
  final String plateNumber;
  final String parkingDate;
  final int numberOfDays;
  final double totalAmount;
  final String startTime;
  final String endTime;
  final String slotNumber;

  BookingData({
    this.id,
    this.firestoreId,
    required this.customerName,
    required this.vehicleType,
    required this.plateNumber,
    required this.parkingDate,
    required this.numberOfDays,
    required this.totalAmount,
    this.startTime = '',
    this.endTime = '',
    this.slotNumber = '',
  });
}

List<BookingData> bookingList = [];
