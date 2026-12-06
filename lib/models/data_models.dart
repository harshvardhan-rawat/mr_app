class CallReport {
  final String id;
  final String doctorId; // NEW: Doctor ID for reliable cleanup
  final String doctorName;
  final String visualAidName;
  final DateTime date;
  final int durationSeconds;
  final double? latitude;
  final double? longitude;
  final int rating; // 0-5
  final bool promisedPrescription;
  final String feedbackNotes;

  CallReport(
      {required this.id,
      this.doctorId = '', // Default empty for backward compatibility
      required this.doctorName,
      required this.visualAidName,
      required this.date,
      required this.durationSeconds,
      this.latitude,
      this.longitude,
      this.rating = 0,
      this.promisedPrescription = false,
      this.feedbackNotes = ""});

  Map<String, dynamic> toJson() => {
        'id': id,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'visualAidName': visualAidName,
        'date': date.toIso8601String(),
        'durationSeconds': durationSeconds,
        'latitude': latitude,
        'longitude': longitude,
        'rating': rating,
        'promisedPrescription': promisedPrescription,
        'feedbackNotes': feedbackNotes
      };

  factory CallReport.fromJson(Map<String, dynamic> json) => CallReport(
      id: json['id'],
      doctorId: json['doctorId'] ?? '', // Backward compatibility
      doctorName: json['doctorName'],
      visualAidName: json['visualAidName'],
      date: DateTime.parse(json['date']),
      durationSeconds: (json['durationSeconds'] as num).toInt(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      promisedPrescription: json['promisedPrescription'] ?? false,
      feedbackNotes: json['feedbackNotes'] ?? "");
}

class VisualAid {
  final String id;
  final String name;
  final List<String> slidePaths;
  final List<String> slideNames;
  VisualAid(
      {required this.id,
      required this.name,
      required this.slidePaths,
      required this.slideNames});
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slidePaths': slidePaths,
        'slideNames': slideNames
      };
  factory VisualAid.fromJson(Map<String, dynamic> json) {
    var paths = List<String>.from(json['slidePaths'] ?? const []);
    var names = json['slideNames'] != null
        ? List<String>.from(json['slideNames'])
        : <String>[];
    // Keep one name per slide so screens indexing both lists can't go out of range
    if (names.length > paths.length) {
      names = names.sublist(0, paths.length);
    }
    while (names.length < paths.length) {
      names.add("Slide ${names.length + 1}");
    }
    return VisualAid(
        id: json['id'],
        name: json['name'],
        slidePaths: paths,
        slideNames: names);
  }
}

class Doctor {
  final String id;
  final String name;
  final String hospital;
  final String phone;
  final String email;
  final String address;
  final String dob; // Date of Birth
  final String? imagePath; // Profile Picture Path
  final DateTime createdAt; // Track when doctor was added
  final List<VisualAid> visualAids;

  Doctor(
      {required this.id,
      required this.name,
      this.hospital = "", // No default - user sets it
      this.phone = "",
      this.email = "",
      this.address = "",
      this.dob = "",
      this.imagePath,
      DateTime? createdAt,
      List<VisualAid>? visualAids}) // Make mutable
      : createdAt = createdAt ?? DateTime.now(),
        visualAids = visualAids ?? []; // Mutable list, not const!

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'hospital': hospital,
        'phone': phone,
        'email': email,
        'address': address,
        'dob': dob,
        'imagePath': imagePath,
        'createdAt': createdAt.toIso8601String(), // Save creation date
        'visualAids': visualAids.map((v) => v.toJson()).toList()
      };

  factory Doctor.fromJson(Map<String, dynamic> json) => Doctor(
      id: json['id'],
      name: json['name'],
      hospital: json['hospital'] ?? "", // No default
      phone: json['phone'] ?? "",
      email: json['email'] ?? "",
      address: json['address'] ?? "",
      dob: json['dob'] ?? "",
      imagePath: json['imagePath'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(), // Default for legacy data
      visualAids: (json['visualAids'] as List)
          .map((v) => VisualAid.fromJson(v))
          .toList());
}

class Category {
  final String id;
  final String name;
  final List<Doctor> doctors;
  Category({required this.id, required this.name, List<Doctor>? doctors})
      : doctors = doctors ?? []; // Mutable list, not const!
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'doctors': doctors.map((d) => d.toJson()).toList()
      };
  factory Category.fromJson(Map<String, dynamic> json) => Category(
      id: json['id'],
      name: json['name'],
      doctors:
          (json['doctors'] as List).map((d) => Doctor.fromJson(d)).toList());
}

class InventoryItem {
  final String id;
  final String name;
  int quantity;
  final String type;
  InventoryItem(
      {required this.id,
      required this.name,
      required this.quantity,
      required this.type});
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'quantity': quantity, 'type': type};
  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
      id: json['id'],
      name: json['name'],
      quantity: (json['quantity'] as num).toInt(),
      type: json['type']);
}

class Appointment {
  final String id;
  final String doctorId;
  final String doctorName;
  final DateTime date;
  final String notes;
  Appointment(
      {required this.id,
      required this.doctorId,
      required this.doctorName,
      required this.date,
      required this.notes});
  Map<String, dynamic> toJson() => {
        'id': id,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'date': date.toIso8601String(),
        'notes': notes
      };
  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
      id: json['id'],
      doctorId: json['doctorId'],
      doctorName: json['doctorName'],
      date: DateTime.parse(json['date']),
      notes: json['notes']);
}

class ExpenseItem {
  final String id;
  final String category;
  final double amount;
  final DateTime date;
  final String notes;

  ExpenseItem(
      {required this.id,
      required this.category,
      required this.amount,
      required this.date,
      required this.notes});

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'amount': amount,
        'date': date.toIso8601String(),
        'notes': notes
      };

  factory ExpenseItem.fromJson(Map<String, dynamic> json) => ExpenseItem(
      id: json['id'],
      category: json['category'],
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date']),
      notes: json['notes'] ?? '');
}
