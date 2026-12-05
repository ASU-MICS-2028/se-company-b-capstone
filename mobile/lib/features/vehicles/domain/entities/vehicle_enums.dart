enum Powertrain {
  petrol('petrol', 'Petrol'),
  diesel('diesel', 'Diesel'),
  hybrid('hybrid', 'Hybrid'),
  plugInHybrid('plug_in_hybrid', 'Plug-in hybrid'),
  electric('electric', 'Electric');

  const Powertrain(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  static Powertrain fromApi(String? value) {
    return Powertrain.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => Powertrain.petrol,
    );
  }
}

enum BodyStyle {
  sedan('sedan', 'Sedan'),
  hatchback('hatchback', 'Hatchback'),
  suv('suv', 'SUV'),
  other('other', 'Other'),
  unknown('unknown', "I don't know");

  const BodyStyle(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  static BodyStyle fromApi(String? value) {
    return BodyStyle.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => BodyStyle.unknown,
    );
  }
}

enum SourceMarket {
  us('US', 'United States'),
  ca('CA', 'Canada'),
  gh('GH', 'Ghana'),
  other('OTHER', 'Other'),
  unknown('UNKNOWN', "I don't know");

  const SourceMarket(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  static SourceMarket fromApi(String? value) {
    return SourceMarket.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => SourceMarket.unknown,
    );
  }
}

enum DrivingCondition {
  normal('normal', 'Normal roads'),
  primarilyDirtOrDusty('primarily_dirt_or_dusty', 'Mostly dusty or dirt roads'),
  otherSpecialUse('other_special_use', 'Heavy load or towing'),
  unknown('unknown', "I don't know");

  const DrivingCondition(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  static DrivingCondition fromApi(String? value) {
    return DrivingCondition.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => DrivingCondition.unknown,
    );
  }
}

enum ReminderSupport {
  supported('supported'),
  limited('limited');

  const ReminderSupport(this.apiValue);

  final String apiValue;

  static ReminderSupport fromApi(String? value) {
    return value == 'supported'
        ? ReminderSupport.supported
        : ReminderSupport.limited;
  }
}
