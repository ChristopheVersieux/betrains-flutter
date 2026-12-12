import '../models/composition.dart';

/// Maps an iRail [CompositionUnit] to its SNCB train GIF asset path,
/// matching Android `ConnectionAdapter.convert(...)`.
String trainAssetPath(CompositionUnit unit) {
  final parent = unit.materialType.parentType;
  final sub = unit.materialType.subType.toUpperCase();
  final firstClass = unit.seatsFirstClass;

  final (mappedParent, mappedSub) = _convert(parent, sub, firstClass);
  final suffix = mappedSub.isNotEmpty ? '_$mappedSub' : '';
  return 'assets/trains/SNCB_$mappedParent${suffix}_R.GIF';
}

/// Whether the `_R.GIF` sprite must be mirrored horizontally because the
/// unit's iRail orientation is `LEFT`.
bool isTrainUnitFlippedLeft(CompositionUnit unit) =>
    unit.materialType.orientation.trim().toUpperCase() == 'LEFT';

(String, String) _convert(String parentType, String subType, int firstClass) {
  if (parentType.startsWith('HLE')) {
    return _convertHle(parentType, subType);
  }
  if (parentType.startsWith('AM') ||
      parentType.startsWith('MR') ||
      parentType.startsWith('AR')) {
    return _convertAm(parentType, subType, firstClass);
  }
  if (parentType.startsWith('I') || parentType.startsWith('M')) {
    return _convertCarriage(parentType, subType, firstClass);
  }
  return (parentType, subType);
}

(String, String) _convertCarriage(
  String parentType,
  String subType,
  int firstClass,
) {
  var newSub = subType;
  switch (parentType) {
    case 'M4':
      switch (subType) {
        case 'A':
        case 'AU':
          newSub = 'B_A';
        case 'AD':
        case 'AUD':
          newSub = 'B_AD';
        case 'ADX':
          newSub = 'B_ADX';
        case 'B':
        case 'BU':
        case 'BYU':
          newSub = 'B_B';
        case 'BD':
        case 'BDU':
          newSub = 'B_BD';
      }
    case 'M6':
      switch (subType) {
        case 'BXAA':
        case 'BXCT':
          newSub = 'BDX';
        case 'BUH':
        case 'BDUH':
        case 'BAU':
        case 'BU':
          newSub = 'B';
        case 'AU':
          newSub = 'A';
        case 'BDU':
          newSub = 'BD';
        case 'BDAU':
          newSub = 'ABD';
      }
    case 'M7':
      if (subType.contains('X')) {
        newSub = 'BDx';
      } else if (subType.contains('D')) {
        newSub = 'BD';
      } else if (firstClass > 0) {
        newSub = 'AB';
      } else {
        newSub = 'B';
      }
    case 'I10':
      newSub = firstClass > 0 ? 'B_A' : 'B_B';
    case 'I11':
      if (subType.contains('X')) {
        newSub = 'BDX';
      } else if (firstClass > 0) {
        newSub = 'A';
      } else {
        newSub = 'B';
      }
  }
  return (parentType, newSub);
}

(String, String) _convertAm(
  String parentType,
  String subType,
  int firstClass,
) {
  var newParent = parentType;
  var newSub = subType;
  switch (parentType) {
    case 'AM08':
    case 'AM08M':
      newParent = 'AM08';
      if (subType == 'A' || subType == 'C') {
        newSub = '0_C';
      } else if (subType == 'B') {
        newSub = '0_B';
      }
    case 'AM08P':
      newParent = 'AM08';
      if (subType == 'A' || subType == 'C') {
        newSub = '5_C';
      } else if (subType == 'B') {
        newSub = '5_B';
      }
    case 'AM86':
      newSub = firstClass > 0 ? 'R_B' : 'M_B';
    case 'AR41':
      newParent = 'MW41';
      newSub = firstClass > 0 ? 'AB' : 'B';
    case 'AM75':
      if (subType == 'A' || subType == 'D') {
        newSub = firstClass > 0 ? 'RXA_B' : 'RXB_B';
      } else if (subType == 'B') {
        newSub = 'M1_B';
      } else if (subType == 'C') {
        newSub = 'M2_B';
      }
    case 'AM80':
    case 'AM80M':
      newParent = 'AM80';
      if (subType == 'A' || subType == 'C') {
        newSub = firstClass > 0 ? 'ABDX_B' : 'BX_B';
      } else if (subType == 'B') {
        newSub = 'B_B';
      }
    case 'AM62-66':
      newParent = 'AM66';
      newSub = firstClass > 0 ? 'M2_B' : 'M1_B';
    case 'AM96':
    case 'AM96M':
    case 'AM96P':
      newParent = 'AM96';
      if (subType == 'A' || subType == 'C') {
        newSub = firstClass > 0 ? 'AX' : 'BX';
      } else if (subType == 'B') {
        newSub = 'BBIC';
      }
  }
  return (newParent, newSub);
}

(String, String) _convertHle(String parentType, String subType) {
  var newParent = parentType;
  var newSub = subType;
  switch (parentType) {
    case 'HLE18':
      newParent = '${parentType}II';
      newSub = '';
    case 'HLE11':
    case 'HLE12':
    case 'HLE13':
    case 'HLE15':
    case 'HLE16':
    case 'HLE19':
    case 'HLE20':
      if (subType.isEmpty) newSub = 'B';
    case 'HLE21':
    case 'HLE27':
      newSub = '';
  }
  return (newParent, newSub);
}
