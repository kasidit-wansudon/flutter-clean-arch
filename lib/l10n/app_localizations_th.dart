// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'Clean arch';

  @override
  String get email => 'อีเมล';

  @override
  String get password => 'รหัสผ่าน';

  @override
  String get signIn => 'เข้าสู่ระบบ';

  @override
  String get signOut => 'ออกจากระบบ';

  @override
  String get sessionExpired => 'เซสชันสิ้นสุดแล้ว กรุณาเข้าสู่ระบบอีกครั้ง';

  @override
  String get profile => 'โปรไฟล์';

  @override
  String get displayName => 'ชื่อที่แสดง';

  @override
  String get editName => 'เปลี่ยนชื่อ';

  @override
  String get save => 'บันทึก';

  @override
  String get retry => 'ลองอีกครั้ง';

  @override
  String savedCopy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat.yMMMd(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'อาจไม่เป็นปัจจุบัน ข้อมูลนี้บันทึกไว้เมื่อ $timeString';
  }

  @override
  String get failureOffline => 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้';

  @override
  String get failureWrongCredentials => 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';

  @override
  String get failureSessionOver => 'คุณออกจากระบบแล้ว';

  @override
  String get failureInvalidEmail => 'รูปแบบอีเมลไม่ถูกต้อง';

  @override
  String get failureEmptyPassword => 'กรุณากรอกรหัสผ่าน';

  @override
  String get failureInvalidName => 'ชื่อต้องมี 1 ถึง 80 ตัวอักษร';

  @override
  String get failureServer =>
      'เซิร์ฟเวอร์ทำรายการไม่สำเร็จ กรุณาลองใหม่ภายหลัง';

  @override
  String get failureUnreadable => 'แอปไม่เข้าใจคำตอบจากเซิร์ฟเวอร์';
}
