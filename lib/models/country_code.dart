class CountryCode {
  final String iso;
  final String nameAr;
  final String dialCode;
  final String flag;
  final String example;

  const CountryCode({
    required this.iso,
    required this.nameAr,
    required this.dialCode,
    required this.flag,
    required this.example,
  });

  static const CountryCode sudan = CountryCode(
    iso: 'SD',
    nameAr: 'السودان',
    dialCode: '+249',
    flag: '🇸🇩',
    example: '912345678',
  );

  static const List<CountryCode> all = [
    sudan,
    CountryCode(iso: 'SA', nameAr: 'السعودية', dialCode: '+966', flag: '🇸🇦', example: '512345678'),
    CountryCode(iso: 'EG', nameAr: 'مصر', dialCode: '+20', flag: '🇪🇬', example: '1012345678'),
    CountryCode(iso: 'AE', nameAr: 'الإمارات', dialCode: '+971', flag: '🇦🇪', example: '501234567'),
    CountryCode(iso: 'QA', nameAr: 'قطر', dialCode: '+974', flag: '🇶🇦', example: '55123456'),
    CountryCode(iso: 'KW', nameAr: 'الكويت', dialCode: '+965', flag: '🇰🇼', example: '51234567'),
    CountryCode(iso: 'BH', nameAr: 'البحرين', dialCode: '+973', flag: '🇧🇭', example: '36123456'),
    CountryCode(iso: 'OM', nameAr: 'عُمان', dialCode: '+968', flag: '🇴🇲', example: '91234567'),
    CountryCode(iso: 'JO', nameAr: 'الأردن', dialCode: '+962', flag: '🇯🇴', example: '791234567'),
    CountryCode(iso: 'TR', nameAr: 'تركيا', dialCode: '+90', flag: '🇹🇷', example: '5321234567'),
    CountryCode(iso: 'SS', nameAr: 'جنوب السودان', dialCode: '+211', flag: '🇸🇸', example: '912345678'),
    CountryCode(iso: 'TD', nameAr: 'تشاد', dialCode: '+235', flag: '🇹🇩', example: '66123456'),
    CountryCode(iso: 'ET', nameAr: 'إثيوبيا', dialCode: '+251', flag: '🇪🇹', example: '911234567'),
    CountryCode(iso: 'ER', nameAr: 'إريتريا', dialCode: '+291', flag: '🇪🇷', example: '7123456'),
    CountryCode(iso: 'LY', nameAr: 'ليبيا', dialCode: '+218', flag: '🇱🇾', example: '912345678'),
    CountryCode(iso: 'YE', nameAr: 'اليمن', dialCode: '+967', flag: '🇾🇪', example: '712345678'),
    CountryCode(iso: 'IQ', nameAr: 'العراق', dialCode: '+964', flag: '🇮🇶', example: '7701234567'),
    CountryCode(iso: 'SY', nameAr: 'سوريا', dialCode: '+963', flag: '🇸🇾', example: '944123456'),
    CountryCode(iso: 'LB', nameAr: 'لبنان', dialCode: '+961', flag: '🇱🇧', example: '71123456'),
    CountryCode(iso: 'PS', nameAr: 'فلسطين', dialCode: '+970', flag: '🇵🇸', example: '599123456'),
    CountryCode(iso: 'TN', nameAr: 'تونس', dialCode: '+216', flag: '🇹🇳', example: '20123456'),
    CountryCode(iso: 'DZ', nameAr: 'الجزائر', dialCode: '+213', flag: '🇩🇿', example: '551234567'),
    CountryCode(iso: 'MA', nameAr: 'المغرب', dialCode: '+212', flag: '🇲🇦', example: '612345678'),
    CountryCode(iso: 'MR', nameAr: 'موريتانيا', dialCode: '+222', flag: '🇲🇷', example: '22123456'),
    CountryCode(iso: 'SO', nameAr: 'الصومال', dialCode: '+252', flag: '🇸🇴', example: '611234567'),
    CountryCode(iso: 'DJ', nameAr: 'جيبوتي', dialCode: '+253', flag: '🇩🇯', example: '77123456'),
    CountryCode(iso: 'KE', nameAr: 'كينيا', dialCode: '+254', flag: '🇰🇪', example: '712345678'),
    CountryCode(iso: 'UG', nameAr: 'أوغندا', dialCode: '+256', flag: '🇺🇬', example: '771234567'),
    CountryCode(iso: 'NG', nameAr: 'نيجيريا', dialCode: '+234', flag: '🇳🇬', example: '8021234567'),
    CountryCode(iso: 'MY', nameAr: 'ماليزيا', dialCode: '+60', flag: '🇲🇾', example: '123456789'),
    CountryCode(iso: 'ID', nameAr: 'إندونيسيا', dialCode: '+62', flag: '🇮🇩', example: '81234567890'),
    CountryCode(iso: 'PK', nameAr: 'باكستان', dialCode: '+92', flag: '🇵🇰', example: '3012345678'),
    CountryCode(iso: 'IN', nameAr: 'الهند', dialCode: '+91', flag: '🇮🇳', example: '9876543210'),
    CountryCode(iso: 'GB', nameAr: 'المملكة المتحدة', dialCode: '+44', flag: '🇬🇧', example: '7700900123'),
    CountryCode(iso: 'US', nameAr: 'الولايات المتحدة', dialCode: '+1', flag: '🇺🇸', example: '2025550123'),
    CountryCode(iso: 'CA', nameAr: 'كندا', dialCode: '+1', flag: '🇨🇦', example: '4165550123'),
    CountryCode(iso: 'DE', nameAr: 'ألمانيا', dialCode: '+49', flag: '🇩🇪', example: '15123456789'),
    CountryCode(iso: 'FR', nameAr: 'فرنسا', dialCode: '+33', flag: '🇫🇷', example: '612345678'),
    CountryCode(iso: 'NL', nameAr: 'هولندا', dialCode: '+31', flag: '🇳🇱', example: '612345678'),
    CountryCode(iso: 'SE', nameAr: 'السويد', dialCode: '+46', flag: '🇸🇪', example: '701234567'),
    CountryCode(iso: 'AU', nameAr: 'أستراليا', dialCode: '+61', flag: '🇦🇺', example: '412345678'),
  ];
}
