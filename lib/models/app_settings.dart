class AppSettings {
  final String apartmentName;
  final int totalFloors;
  final int flatsPerFloor;
  final double occupiedRate;
  final double vacantRate;
  final double openingBalance;
  final bool isSetupComplete;
  final bool isViewerMode;
  final bool hidePhonesForViewers;

  const AppSettings({
    this.apartmentName = 'My Apartment',
    this.totalFloors = 5,
    this.flatsPerFloor = 4,
    this.occupiedRate = 1500,
    this.vacantRate = 1000,
    this.openingBalance = 0,
    this.isSetupComplete = false,
    this.isViewerMode = false,
    this.hidePhonesForViewers = false,
  });

  AppSettings copyWith({
    String? apartmentName,
    int? totalFloors,
    int? flatsPerFloor,
    double? occupiedRate,
    double? vacantRate,
    double? openingBalance,
    bool? isSetupComplete,
    bool? isViewerMode,
    bool? hidePhonesForViewers,
  }) {
    return AppSettings(
      apartmentName: apartmentName ?? this.apartmentName,
      totalFloors: totalFloors ?? this.totalFloors,
      flatsPerFloor: flatsPerFloor ?? this.flatsPerFloor,
      occupiedRate: occupiedRate ?? this.occupiedRate,
      vacantRate: vacantRate ?? this.vacantRate,
      openingBalance: openingBalance ?? this.openingBalance,
      isSetupComplete: isSetupComplete ?? this.isSetupComplete,
      isViewerMode: isViewerMode ?? this.isViewerMode,
      hidePhonesForViewers: hidePhonesForViewers ?? this.hidePhonesForViewers,
    );
  }

  Map<String, dynamic> toJson() => {
        'apartmentName': apartmentName,
        'totalFloors': totalFloors,
        'flatsPerFloor': flatsPerFloor,
        'occupiedRate': occupiedRate,
        'vacantRate': vacantRate,
        'openingBalance': openingBalance,
        'isSetupComplete': isSetupComplete,
        'isViewerMode': isViewerMode,
        'hidePhonesForViewers': hidePhonesForViewers,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        apartmentName: json['apartmentName'] as String? ?? 'My Apartment',
        totalFloors: json['totalFloors'] as int? ?? 5,
        flatsPerFloor: json['flatsPerFloor'] as int? ?? 4,
        occupiedRate: (json['occupiedRate'] as num?)?.toDouble() ?? 1500,
        vacantRate: (json['vacantRate'] as num?)?.toDouble() ?? 1000,
        openingBalance: (json['openingBalance'] as num?)?.toDouble() ?? 0,
        isSetupComplete: json['isSetupComplete'] as bool? ?? false,
        isViewerMode: json['isViewerMode'] as bool? ?? false,
        hidePhonesForViewers: json['hidePhonesForViewers'] as bool? ?? false,
      );
}
