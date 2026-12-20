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
  final List<String> blocks;
  final String namingStyle;
  final String groundFloorMode;
  final List<String> floorLabels;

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
    this.blocks = const [],
    this.namingStyle = 'numeric',
    this.groundFloorMode = 'none',
    this.floorLabels = const [],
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
    List<String>? blocks,
    String? namingStyle,
    String? groundFloorMode,
    List<String>? floorLabels,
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
      blocks: blocks ?? this.blocks,
      namingStyle: namingStyle ?? this.namingStyle,
      groundFloorMode: groundFloorMode ?? this.groundFloorMode,
      floorLabels: floorLabels ?? this.floorLabels,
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
        'blocks': blocks,
        'namingStyle': namingStyle,
        'groundFloorMode': groundFloorMode,
        'floorLabels': floorLabels,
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
        blocks: (json['blocks'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .where((e) => e.trim().isNotEmpty)
                .toList() ??
            const [],
        namingStyle: json['namingStyle'] as String? ?? 'numeric',
        groundFloorMode: json['groundFloorMode'] as String? ?? 'none',
        floorLabels: (json['floorLabels'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}
