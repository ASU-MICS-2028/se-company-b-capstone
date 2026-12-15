enum Powertrain {
  petrol('petrol'),
  diesel('diesel'),
  hybrid('hybrid'),
  plugInHybrid('plug_in_hybrid'),
  electric('electric');

  const Powertrain(this.apiValue);

  final String apiValue;

  static Powertrain fromApi(String? value) {
    return Powertrain.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => Powertrain.petrol,
    );
  }
}

enum BodyStyle {
  sedan('sedan'),
  hatchback('hatchback'),
  suv('suv'),
  other('other'),
  unknown('unknown');

  const BodyStyle(this.apiValue);

  final String apiValue;

  static BodyStyle fromApi(String? value) {
    return BodyStyle.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => BodyStyle.unknown,
    );
  }
}

enum SourceMarket {
  us('US'),
  ca('CA'),
  gh('GH'),
  other('OTHER'),
  unknown('UNKNOWN');

  const SourceMarket(this.apiValue);

  final String apiValue;

  static SourceMarket fromApi(String? value) {
    return SourceMarket.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => SourceMarket.unknown,
    );
  }
}

enum DrivingCondition {
  normal('normal'),
  primarilyDirtOrDusty('primarily_dirt_or_dusty'),
  otherSpecialUse('other_special_use'),
  unknown('unknown');

  const DrivingCondition(this.apiValue);

  final String apiValue;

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
