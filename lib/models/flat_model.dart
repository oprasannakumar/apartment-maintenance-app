class FlatModel {
  final String id;
  final String flatNumber;
  final int floor;
  final bool isOccupied;
  final String occupiedBy; // 'owner' or 'tenant'
  final Map<String, bool> monthlyOccupancy; // yyyy-MM -> bool
  final Map<String, String> monthlyOccupiedBy; // yyyy-MM -> 'owner'|'tenant'
  final String ownerName;
  final String ownerPhone;
  final String residentName;
  final String phone;
  final String block;
  final String floorLabel;

  const FlatModel({
    required this.id,
    required this.flatNumber,
    required this.floor,
    this.isOccupied = true,
    this.occupiedBy = 'owner',
    this.monthlyOccupancy = const {},
    this.monthlyOccupiedBy = const {},
    this.ownerName = '',
    this.ownerPhone = '',
    this.residentName = '',
    this.phone = '',
    this.block = '',
    this.floorLabel = '',
  });

  String get displayLabel => block.isEmpty ? flatNumber : '$block - $flatNumber';
  String get effectiveFloorLabel =>
      floorLabel.isNotEmpty ? floorLabel : (floor == 0 ? 'GF' : 'Floor $floor');

  bool get isTenantOccupied => isOccupied && occupiedBy == 'tenant';

  bool isOccupiedForMonth(String monthKey) {
    if (monthlyOccupancy.containsKey(monthKey)) {
      return monthlyOccupancy[monthKey]!;
    }
    final earlierKeys = monthlyOccupancy.keys
        .where((k) => k.compareTo(monthKey) <= 0)
        .toList()
      ..sort();
    if (earlierKeys.isNotEmpty) {
      return monthlyOccupancy[earlierKeys.last]!;
    }
    return isOccupied;
  }

  String occupiedByForMonth(String monthKey) {
    if (monthlyOccupiedBy.containsKey(monthKey)) {
      return monthlyOccupiedBy[monthKey]!;
    }
    final earlierKeys = monthlyOccupiedBy.keys
        .where((k) => k.compareTo(monthKey) <= 0)
        .toList()
      ..sort();
    if (earlierKeys.isNotEmpty) {
      return monthlyOccupiedBy[earlierKeys.last]!;
    }
    return occupiedBy;
  }

  bool isTenantOccupiedForMonth(String monthKey) =>
      isOccupiedForMonth(monthKey) && occupiedByForMonth(monthKey) == 'tenant';

  FlatModel withMonthOccupancy(
    String monthKey, {
    bool? isOccupied,
    String? occupiedBy,
  }) {
    final nextOcc = Map<String, bool>.from(monthlyOccupancy);
    final nextBy = Map<String, String>.from(monthlyOccupiedBy);
    if (isOccupied != null) nextOcc[monthKey] = isOccupied;
    if (occupiedBy != null) nextBy[monthKey] = occupiedBy;
    return copyWith(
      monthlyOccupancy: nextOcc,
      monthlyOccupiedBy: nextBy,
    );
  }

  FlatModel copyWith({
    String? id,
    String? flatNumber,
    int? floor,
    bool? isOccupied,
    String? occupiedBy,
    Map<String, bool>? monthlyOccupancy,
    Map<String, String>? monthlyOccupiedBy,
    String? ownerName,
    String? ownerPhone,
    String? residentName,
    String? phone,
    String? block,
    String? floorLabel,
  }) {
    return FlatModel(
      id: id ?? this.id,
      flatNumber: flatNumber ?? this.flatNumber,
      floor: floor ?? this.floor,
      isOccupied: isOccupied ?? this.isOccupied,
      occupiedBy: occupiedBy ?? this.occupiedBy,
      monthlyOccupancy: monthlyOccupancy ?? this.monthlyOccupancy,
      monthlyOccupiedBy: monthlyOccupiedBy ?? this.monthlyOccupiedBy,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      residentName: residentName ?? this.residentName,
      phone: phone ?? this.phone,
      block: block ?? this.block,
      floorLabel: floorLabel ?? this.floorLabel,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'flatNumber': flatNumber,
        'floor': floor,
        'isOccupied': isOccupied,
        'occupiedBy': occupiedBy,
        'monthlyOccupancy': monthlyOccupancy,
        'monthlyOccupiedBy': monthlyOccupiedBy,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'residentName': residentName,
        'phone': phone,
        'block': block,
        'floorLabel': floorLabel,
      };

  factory FlatModel.fromJson(Map<String, dynamic> json) {
    final rawOcc = json['monthlyOccupancy'] as Map<String, dynamic>? ?? {};
    final rawBy = json['monthlyOccupiedBy'] as Map<String, dynamic>? ?? {};
    return FlatModel(
      id: json['id'] as String,
      flatNumber: json['flatNumber'] as String,
      floor: json['floor'] as int,
      isOccupied: json['isOccupied'] as bool? ?? true,
      occupiedBy: json['occupiedBy'] as String? ?? 'owner',
      monthlyOccupancy: rawOcc.map((k, v) => MapEntry(k, v as bool)),
      monthlyOccupiedBy: rawBy.map((k, v) => MapEntry(k, v.toString())),
      ownerName: json['ownerName'] as String? ?? '',
      ownerPhone: json['ownerPhone'] as String? ?? '',
      residentName: json['residentName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      block: json['block'] as String? ?? '',
      floorLabel: json['floorLabel'] as String? ?? '',
    );
  }
}
