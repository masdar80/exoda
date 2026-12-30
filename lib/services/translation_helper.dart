import 'package:exoda/l10n/app_localizations.dart';

/// Resolves the display name for database items.
/// Pre-defined items have a `translationKey` that maps to ARB localization.
/// User-added items ideally have `translationKey == null` and display raw `name`.
/// For transactions where `translationKey` is not joined from the DB, we fall back to a reverse lookup map.
String getDisplayName(String name, String? translationKey, AppLocalizations tr) {
  final map = _buildTranslationMap(tr);
  
  if (translationKey != null && translationKey.isNotEmpty) {
    return map[translationKey] ?? name;
  }

  // Fallback for when translationKey is missing (e.g., Transactions list)
  final reverseLookupKey = _getPredefinedKeyFromName(name);
  if (reverseLookupKey != null) {
    return map[reverseLookupKey] ?? name;
  }

  return name;
}

/// Resolves display name for payment methods stored as plain strings.
String getPaymentMethodDisplayName(String name, String? translationKey, AppLocalizations tr) {
  return getDisplayName(name, translationKey, tr);
}

// Map of known English and Arabic names to their translation keys
String? _getPredefinedKeyFromName(String name) {
  const reverseMap = {
    // Payment methods
    'Cash': 'pm_cash', 'كاش': 'pm_cash',
    'Credit Card': 'pm_credit_card', 'فيزا': 'pm_credit_card',
    // Expense Types
    'Family': 'type_family', 'الأسرة': 'type_family',
    'Father': 'type_father', 'الأب': 'type_father',
    'Mother': 'type_mother', 'الأم': 'type_mother',
    'First Child': 'type_child1', 'الولد الأول': 'type_child1',
    'Second Child': 'type_child2', 'الولد الثاني': 'type_child2',
    'Car': 'type_car', 'السيارة': 'type_car',
    'Home': 'type_home', 'البناء': 'type_home',
    'Grandfather': 'type_grandfather', 'الجد': 'type_grandfather',
    'Grandmother': 'type_grandmother', 'الجدة': 'type_grandmother',
    'Miscellaneous': 'type_misc', 'متنوع': 'type_misc',
    // Entities
    'Supermarket': 'entity_supermarket', 'سوبر ماركت': 'entity_supermarket',
    'Restaurant': 'entity_restaurant', 'مطعم': 'entity_restaurant',
    'Clothes': 'entity_clothes', 'ملابس': 'entity_clothes',
    'Transport': 'entity_transport', 'مواصلات': 'entity_transport',
    'Bills': 'entity_bills', 'فواتير': 'entity_bills',
    'Pharmacy': 'entity_pharmacy', 'صيدلية': 'entity_pharmacy',
    'Hospital': 'entity_hospital', 'مستشفى': 'entity_hospital',
    'Education': 'entity_education', 'تعليم': 'entity_education',
    'Entertainment': 'entity_entertainment', 'ترفيه': 'entity_entertainment',
    'Monthly Salary': 'entity_salary', 'راتب شهري': 'entity_salary',
    'Salary Advance': 'entity_salary_advance', 'سلفة على الراتب': 'entity_salary_advance',
    'Work Wage': 'entity_work_wage', 'أجر عمل': 'entity_work_wage',
    'Gift': 'entity_gift', 'هدية': 'entity_gift',
    'Eid Gift': 'entity_eid_gift', 'عيدية': 'entity_eid_gift',
    'Carrefour': 'entity_carrefour', 'كارفور': 'entity_carrefour',
    'Lulu': 'entity_lulu', 'لولو': 'entity_lulu',
    'Nesto': 'entity_nesto', 'نيستو': 'entity_nesto',
  };

  // 'Other' / 'آخر' is ambiguous between payment and receipt, but both translate identically in all languages usually.
  if (name == 'Other' || name == 'آخر') {
    return 'entity_other_payment'; // safe fallback
  }

  return reverseMap[name];
}

Map<String, String> _buildTranslationMap(AppLocalizations tr) {
  return {
    'entity_supermarket': tr.entitySupermarket,
    'entity_restaurant': tr.entityRestaurant,
    'entity_clothes': tr.entityClothes,
    'entity_transport': tr.entityTransport,
    'entity_bills': tr.entityBills,
    'entity_pharmacy': tr.entityPharmacy,
    'entity_hospital': tr.entityHospital,
    'entity_education': tr.entityEducation,
    'entity_entertainment': tr.entityEntertainment,
    'entity_other_payment': tr.entityOtherPayment,
    'entity_salary': tr.entitySalary,
    'entity_salary_advance': tr.entitySalaryAdvance,
    'entity_work_wage': tr.entityWorkWage,
    'entity_gift': tr.entityGift,
    'entity_eid_gift': tr.entityEidGift,
    'entity_other_receipt': tr.entityOtherReceipt,
    'entity_carrefour': tr.entityCarrefour,
    'entity_lulu': tr.entityLulu,
    'entity_nesto': tr.entityNesto,
    'type_family': tr.typeFamily,
    'type_father': tr.typeFather,
    'type_mother': tr.typeMother,
    'type_child1': tr.typeChild1,
    'type_child2': tr.typeChild2,
    'type_car': tr.typeCar,
    'type_home': tr.typeHome,
    'type_grandfather': tr.typeGrandfather,
    'type_grandmother': tr.typeGrandmother,
    'type_misc': tr.typeMisc,
    'pm_cash': tr.pmCash,
    'pm_credit_card': tr.pmCreditCard,
  };
}
