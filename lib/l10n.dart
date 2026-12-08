import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// Current language: 'bn' (default) or 'en'.
final lang = ValueNotifier<String>('bn');

bool get isBn => lang.value == 'bn';

String t(String key) => (isBn ? _bn : _en)[key] ?? _en[key] ?? key;

/// Category / row name in the current language.
String nameOf(Map<String, Object?> row) => (isBn ? row['name_bn'] : row['name_en']) as String;

/// ৳ 12,500 in South-Asian grouping; Bangla digits when language is bn.
String money(int poisha) => '৳ ${NumberFormat('#,##,##0', lang.value).format(poisha ~/ 100)}';

String digits(Object n) => NumberFormat('0.##', lang.value).format(n);

String monthLabel(DateTime m) => DateFormat.yMMMM(lang.value).format(m);

String dayLabel(DateTime d) => DateFormat.yMMMMd(lang.value).format(d);

/// Parses user-typed taka (Bangla or Latin digits, optional decimals) into poisha. Null if invalid.
int? parseTaka(String s) {
  const bnDigits = '০১২৩৪৫৬৭৮৯';
  final latin = s.trim().replaceAll(',', '').split('').map((c) {
    final i = bnDigits.indexOf(c);
    return i >= 0 ? '$i' : c;
  }).join();
  final v = double.tryParse(latin);
  // Rejects pasted 'Infinity'/'NaN' (round() would throw) and absurd amounts.
  return v == null || !v.isFinite || v < 0 || v >= 1e12 ? null : (v * 100).round();
}

const _bn = {
  'app': 'সঞ্চয়',
  'welcome': 'স্বাগতম',
  'home': 'হোম',
  'history': 'হিসাব',
  'rent': 'ভাড়া',
  'savings': 'সঞ্চয়',
  'settings': 'সেটিংস',
  'thisMonth': 'এই মাস',
  'income': 'আয়',
  'expense': 'খরচ',
  'left': 'হাতে আছে',
  'moneyIn': 'টাকা এলো',
  'moneyOut': 'টাকা গেলো',
  'amount': 'কত টাকা?',
  'category': 'কিসের জন্য?',
  'date': 'তারিখ',
  'change': 'বদলান',
  'note': 'নোট (ইচ্ছা হলে)',
  'save': 'সংরক্ষণ করুন',
  'saved': 'সংরক্ষণ হয়েছে ✓',
  'delete': 'মুছে ফেলুন',
  'deleteConfirm': 'সত্যিই মুছে ফেলবেন?',
  'cancel': 'না',
  'yes': 'হ্যাঁ',
  'edit': 'সম্পাদনা',
  'needAmount': 'টাকার পরিমাণ লিখুন',
  'needCategory': 'একটি ঘর বেছে নিন',
  'needName': 'নাম লিখুন',
  'noEntries': 'এই মাসে কোনো হিসাব নেই',
  'prev': 'আগের',
  'next': 'পরের',
  'paid': 'পরিশোধিত ✓',
  'due': 'বাকি',
  'markPaid': 'ভাড়া পেয়েছি',
  'rentThisMonth': 'এই মাসের ভাড়া',
  'addTenant': 'নতুন ভাড়াটিয়া',
  'noTenants': 'কোনো ভাড়াটিয়া যোগ করা হয়নি',
  'name': 'নাম',
  'flat': 'ফ্ল্যাট / তলা',
  'monthlyRent': 'মাসিক ভাড়া (টাকা)',
  'addSaving': 'নতুন সঞ্চয়',
  'noSavings': 'কোনো সঞ্চয় যোগ করা হয়নি',
  'savingName': 'নাম (যেমন: পরিবার সঞ্চয়পত্র)',
  'bank': 'ব্যাংক / অফিস',
  'savingAmount': 'পরিমাণ (টাকা)',
  'rate': 'মুনাফার হার (%)',
  'maturity': 'মেয়াদ শেষ',
  'pickDate': 'তারিখ বাছুন',
  'nextMaturity': 'পরবর্তী মেয়াদ শেষ',
  'daysLeft': 'দিন বাকি',
  'language': 'ভাষা',
  'google': 'গুগল ব্যাকআপ',
  'signedInAs': 'যুক্ত আছে:',
  'signIn': 'গুগল দিয়ে যুক্ত করুন',
  'signInTitle': 'আপনার হিসাব নিরাপদ রাখুন',
  'signInBody': 'আপনার জিমেইল দিয়ে যুক্ত করলে সব হিসাব আপনার গুগল অ্যাকাউন্টে জমা থাকবে। ফোন বদলালেও বা অ্যাপ মুছে গেলেও কিছু হারাবে না।',
  'later': 'পরে করব',
  'backupNow': 'এখনই ব্যাকআপ নিন',
  'restore': 'গুগল থেকে ফিরিয়ে আনুন',
  'restoreConfirm': 'ফোনের বর্তমান হিসাব মুছে গুগলের ব্যাকআপ বসানো হবে। চালিয়ে যাবেন?',
  'restored': 'ব্যাকআপ ফিরিয়ে আনা হয়েছে ✓',
  'noBackup': 'গুগলে কোনো ব্যাকআপ পাওয়া যায়নি',
  'lastBackup': 'শেষ ব্যাকআপ:',
  'never': 'কখনো হয়নি',
  'notBackedUp': 'ব্যাকআপ হয়নি — ইন্টারনেট দেখুন',
  'backupDone': 'ব্যাকআপ হয়েছে ✓',
  'error': 'সমস্যা হয়েছে, আবার চেষ্টা করুন',
  'signInFailed': 'যুক্ত করা যায়নি — ইন্টারনেট দেখে আবার চেষ্টা করুন',
  'backupOff': 'ব্যাকআপ চালু নেই — চালু করতে চাপুন',
  'useGoogleBackup':
      'গুগলে আগের একটি ব্যাকআপ আছে।\n"হ্যাঁ" চাপলে ফোনের হিসাব মুছে গুগলের ব্যাকআপ বসবে।\n"না" চাপলে ফোনের হিসাবই নতুন ব্যাকআপ হবে।',
};

const _en = {
  'app': 'Shonchoy',
  'welcome': 'Welcome',
  'home': 'Home',
  'history': 'History',
  'rent': 'Rent',
  'savings': 'Savings',
  'settings': 'Settings',
  'thisMonth': 'This month',
  'income': 'Income',
  'expense': 'Expense',
  'left': 'Left in hand',
  'moneyIn': 'Money in',
  'moneyOut': 'Money out',
  'amount': 'How much?',
  'category': 'What for?',
  'date': 'Date',
  'change': 'Change',
  'note': 'Note (optional)',
  'save': 'Save',
  'saved': 'Saved ✓',
  'delete': 'Delete',
  'deleteConfirm': 'Really delete this?',
  'cancel': 'No',
  'yes': 'Yes',
  'edit': 'Edit',
  'needAmount': 'Enter the amount',
  'needCategory': 'Pick one',
  'needName': 'Enter a name',
  'noEntries': 'Nothing recorded this month',
  'prev': 'Previous',
  'next': 'Next',
  'paid': 'Paid ✓',
  'due': 'Due',
  'markPaid': 'Rent received',
  'rentThisMonth': 'Rent this month',
  'addTenant': 'Add tenant',
  'noTenants': 'No tenants added yet',
  'name': 'Name',
  'flat': 'Flat / floor',
  'monthlyRent': 'Monthly rent (taka)',
  'addSaving': 'Add saving',
  'noSavings': 'No savings added yet',
  'savingName': 'Name (e.g. Family Sanchayapatra)',
  'bank': 'Bank / office',
  'savingAmount': 'Amount (taka)',
  'rate': 'Profit rate (%)',
  'maturity': 'Matures on',
  'pickDate': 'Pick date',
  'nextMaturity': 'Next maturity',
  'daysLeft': 'days left',
  'language': 'Language',
  'google': 'Google backup',
  'signedInAs': 'Connected:',
  'signIn': 'Connect with Google',
  'signInTitle': 'Keep your records safe',
  'signInBody': 'Connect your Gmail and every record is saved to your Google account. Nothing is lost if you change phones or the app is removed.',
  'later': 'Later',
  'backupNow': 'Back up now',
  'restore': 'Restore from Google',
  'restoreConfirm': 'This replaces the records on this phone with the Google backup. Continue?',
  'restored': 'Backup restored ✓',
  'noBackup': 'No backup found on Google',
  'lastBackup': 'Last backup:',
  'never': 'Never',
  'notBackedUp': 'Not backed up — check internet',
  'backupDone': 'Backed up ✓',
  'error': 'Something went wrong, please try again',
  'signInFailed': 'Could not connect — check the internet and try again',
  'backupOff': 'Backup is off — tap to turn it on',
  'useGoogleBackup':
      'There is an earlier backup on Google.\nYes: replace this phone\'s records with it.\nNo: keep this phone\'s records and back them up instead.',
};
