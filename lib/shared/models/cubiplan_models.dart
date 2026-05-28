import 'package:isar/isar.dart';

part 'cubiplan_models.g.dart';

const spaceTypes = [
  'Hall',
  'Kitchen',
  'Bedroom 1',
  'Bedroom 2',
  'Bedroom 3',
  'Dining Room',
  'TV Unit Area',
  'Pooja Room',
  'Utility Area',
  'Balcony',
  'Office Room',
  'Study Room',
  'Loft Area',
  'Custom Space',
];

const itemTypes = [
  'Cupboard',
  'Loft',
  'Slab Kitchen Door',
  'Kitchen Plate Stand',
  'Drawer Unit',
  'TV Unit',
  'Shoe Rack',
  'Wardrobe',
  'Storage Unit',
  'Open Shelf',
  'Cabinet',
  'Study Table',
  'Partition',
  'Custom Item',
];

@collection
class CubiProject {
  Id id = Isar.autoIncrement;

  late String projectName;
  late String customerName;
  late String phoneNumber;
  late String siteAddress;
  String locationUrl = '';
  late String projectType;
  late DateTime date;
  late String notes;
  late DateTime createdAt;
  late DateTime updatedAt;
  bool isDraft = false;

  double pricePerSqft = 240;
  double labourCharges = 0;
  double discount = 0;
  double gstPercent = 0;

  List<CubiRoom> rooms = [];

  double get totalArea => rooms.fold(0, (sum, room) => sum + room.area);

  double get finalAmount => totalArea * pricePerSqft;

  double get materialCost => finalAmount;

  double get discountedSubtotal => finalAmount + labourCharges - discount;

  double get gstAmount => discountedSubtotal * gstPercent / 100;

  double get grandTotal =>
      gstPercent == 0 && labourCharges == 0 && discount == 0
      ? finalAmount
      : discountedSubtotal + gstAmount;

  CubiProject duplicate() {
    return CubiProject()
      ..projectName = '$projectName Copy'
      ..customerName = customerName
      ..phoneNumber = phoneNumber
      ..siteAddress = siteAddress
      ..locationUrl = locationUrl
      ..projectType = projectType
      ..date = DateTime.now()
      ..notes = notes
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now()
      ..isDraft = isDraft
      ..pricePerSqft = pricePerSqft
      ..labourCharges = labourCharges
      ..discount = discount
      ..gstPercent = gstPercent
      ..rooms = rooms.map((room) => room.copy()).toList();
  }
}

@embedded
class CubiRoom {
  String name = '';
  String roomType = 'Kitchen';
  double widthFeet = 12;
  double heightFeet = 8;
  String notes = '';
  List<CubiDivision> divisions = [];

  double get area {
    final divisionArea = divisions.fold(0.0, (sum, item) => sum + item.area);
    return divisionArea;
  }

  CubiRoom copy() {
    return CubiRoom()
      ..name = name
      ..roomType = roomType
      ..widthFeet = widthFeet
      ..heightFeet = heightFeet
      ..notes = notes
      ..divisions = divisions.map((division) => division.copy()).toList();
  }
}

@embedded
class CubiDivision {
  String label = '';
  String kind = 'Cupboard';
  double widthFeet = 3;
  double heightFeet = 6;
  double depthFeet = 0;
  double quantity = 1;
  bool hasInnerPlates = false;
  double plateWidthFeet = 0;
  double plateHeightFeet = 0;
  double plateQuantity = 0;
  String materialType = '';
  String notes = '';
  bool horizontalSplit = false;
  List<CubiDivision> children = [];

  double get area {
    final childArea = children.fold(0.0, (sum, item) => sum + item.area);
    if (childArea > 0) return childArea;
    return baseArea + innerPlateArea;
  }

  double get baseArea => widthFeet * heightFeet * quantity;

  double get innerPlateArea =>
      hasInnerPlates ? plateWidthFeet * plateHeightFeet * plateQuantity : 0;

  CubiDivision copy() {
    return CubiDivision()
      ..label = label
      ..kind = kind
      ..widthFeet = widthFeet
      ..heightFeet = heightFeet
      ..depthFeet = depthFeet
      ..quantity = quantity
      ..hasInnerPlates = hasInnerPlates
      ..plateWidthFeet = plateWidthFeet
      ..plateHeightFeet = plateHeightFeet
      ..plateQuantity = plateQuantity
      ..materialType = materialType
      ..notes = notes
      ..horizontalSplit = horizontalSplit
      ..children = children.map((child) => child.copy()).toList();
  }
}

@collection
class QuotationTemplate {
  Id id = Isar.autoIncrement;

  late String name;
  late String body;
  late DateTime updatedAt;
}

@collection
class LocalUser {
  Id id = Isar.autoIncrement;

  late String name;
  late String email;
  late String password;
  bool rememberLogin = true;
  late DateTime updatedAt;
}
