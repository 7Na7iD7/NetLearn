// ─────────────────────────────────────────────────────────────────────────────
//  NetworkCalculator — با اعتبارسنجی Regex قبل از هر محاسبه
//
//  تغییرات اصلی نسبت به نسخه قبل:
//  1. IpValidator  — کلاس جداگانه‌ای برای تمام validation ها
//  2. هر متد عمومی پیش از پارس کردن، ابتدا validate می‌کند.
//  3. خطاها از طریق NetworkCalcException (با پیام فارسی) پرتاب می‌شوند
//     تا UI بتواند مستقیماً آن‌ها را به کاربر نشان دهد.
//  4. قوانین Regex به‌صورت const در یک مکان تعریف شده‌اند.
// ─────────────────────────────────────────────────────────────────────────────

/// خطای اختصاصی محاسبات شبکه با پیام قابل نمایش به کاربر
class NetworkCalcException implements Exception {
  final String message;
  const NetworkCalcException(this.message);

  @override
  String toString() => message;
}

// ─────────────────────────────────────────────────────────────────────────────
//  IpValidator
// ─────────────────────────────────────────────────────────────────────────────
class IpValidator {
  // هر اکتت: عدد ۰–۲۵۵ (بدون صفر اضافه)
  static final _octetPattern = r'(25[0-5]|2[0-4]\d|1\d{2}|[1-9]?\d)';
  static final _ipRegex = RegExp(
    r'^' + _octetPattern + r'\.' + _octetPattern + r'\.' +
    _octetPattern + r'\.' + _octetPattern + r'$',
  );

  // عدد صحیح مثبت (بدون کاراکتر اضافه)
  static final _positiveIntRegex = RegExp(r'^\d+$');

  // رشته باینری (فقط 0 و 1)
  static final _binaryRegex = RegExp(r'^[01]+$');

  // رشته هگزادسیمال
  static final _hexRegex = RegExp(r'^[0-9a-fA-F]+$');

  // رشته اکتال
  static final _octalRegex = RegExp(r'^[0-7]+$');

  /// آدرس IP را validate می‌کند و در صورت نامعتبر بودن exception پرتاب می‌کند.
  static void validateIp(String ip) {
    final trimmed = ip.trim();
    if (trimmed.isEmpty) {
      throw const NetworkCalcException('آدرس IP نمی‌تواند خالی باشد.');
    }
    if (!_ipRegex.hasMatch(trimmed)) {
      throw const NetworkCalcException(
        'آدرس IP نامعتبر است.\n'
        'فرمت صحیح: چهار عدد ۰–۲۵۵ با نقطه جدا شده (مثال: 192.168.1.1)',
      );
    }
  }

  /// پیشوند CIDR را validate می‌کند (۰–۳۲).
  static void validatePrefix(int prefix) {
    if (prefix < 0 || prefix > 32) {
      throw const NetworkCalcException(
        'پیشوند باید بین ۰ تا ۳۲ باشد.',
      );
    }
  }

  /// رشته عددی را بر اساس مبنا validate می‌کند.
  static void validateNumberInput(String input, String base) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const NetworkCalcException('فیلد ورودی نمی‌تواند خالی باشد.');
    }
    switch (base) {
      case 'decimal':
        if (!_positiveIntRegex.hasMatch(trimmed)) {
          throw const NetworkCalcException(
              'مقدار دسیمال باید فقط شامل اعداد ۰–۹ باشد.');
        }
        final val = int.tryParse(trimmed);
        if (val == null || val < 0) {
          throw const NetworkCalcException('عدد دسیمال نامعتبر است.');
        }
        break;
      case 'binary':
        if (!_binaryRegex.hasMatch(trimmed)) {
          throw const NetworkCalcException(
              'مقدار باینری باید فقط شامل ۰ و ۱ باشد.');
        }
        break;
      case 'hex':
        if (!_hexRegex.hasMatch(trimmed)) {
          throw const NetworkCalcException(
              'مقدار هگزادسیمال شامل کاراکتر نامعتبر است (مجاز: ۰–۹، A–F).');
        }
        break;
      case 'octal':
        if (!_octalRegex.hasMatch(trimmed)) {
          throw const NetworkCalcException(
              'مقدار اکتال باید فقط شامل اعداد ۰–۷ باشد.');
        }
        break;
    }
  }

  /// لیست تعداد هاست‌ها را validate می‌کند.
  static void validateHostCounts(List<int> counts) {
    if (counts.isEmpty) {
      throw const NetworkCalcException(
          'حداقل یک تعداد هاست وارد کنید.');
    }
    for (final c in counts) {
      if (c < 1) {
        throw const NetworkCalcException(
            'تعداد هاست باید حداقل ۱ باشد.');
      }
      if (c > 16777214) {
        throw const NetworkCalcException(
            'تعداد هاست نمی‌تواند بیشتر از ۱۶,۷۷۷,۲۱۴ باشد.');
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Data classes (بدون تغییر)
// ─────────────────────────────────────────────────────────────────────────────

class IpClassInfo {
  final String className;
  final String range;
  final String defaultMask;
  final String usage;
  final String scientificReason;
  final String bitsPattern;

  const IpClassInfo({
    required this.className,
    required this.range,
    required this.defaultMask,
    required this.usage,
    required this.scientificReason,
    required this.bitsPattern,
  });
}

class IpValidityInfo {
  final bool isValid;
  final String status;
  final String reason;
  final String rfc;
  final String category;

  const IpValidityInfo({
    required this.isValid,
    required this.status,
    required this.reason,
    required this.rfc,
    required this.category,
  });
}

class SubnetResult {
  final String networkAddress;
  final String broadcastAddress;
  final String subnetMask;
  final String wildcardMask;
  final String range;
  final int totalHosts;
  final int usableHosts;
  final String ipClass;
  final String binaryMask;
  final String cidr;
  final bool isPrivate;
  final IpClassInfo classInfo;
  final IpValidityInfo validityInfo;

  SubnetResult({
    required this.networkAddress,
    required this.broadcastAddress,
    required this.subnetMask,
    required this.wildcardMask,
    required this.range,
    required this.totalHosts,
    required this.usableHosts,
    required this.ipClass,
    required this.binaryMask,
    required this.cidr,
    required this.isPrivate,
    required this.classInfo,
    required this.validityInfo,
  });
}

class BinaryConversionResult {
  final String decimal;
  final String binary;
  final String hex;
  final String octal;

  BinaryConversionResult({
    required this.decimal,
    required this.binary,
    required this.hex,
    required this.octal,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
//  NetworkCalculator
// ─────────────────────────────────────────────────────────────────────────────
class NetworkCalculator {
  /// محاسبه اطلاعات subnet
  ///
  /// پیش از محاسبه، IP و prefix با IpValidator بررسی می‌شوند.
  /// در صورت خطا، [NetworkCalcException] با پیام فارسی پرتاب می‌شود.
  static SubnetResult calculate(String ip, int prefix) {
    // ── Validation (قبل از هر پارس) ──────────────────────────────────────
    IpValidator.validateIp(ip);
    IpValidator.validatePrefix(prefix);

    // ── Parse ─────────────────────────────────────────────────────────────
    final parts = ip.trim().split('.');
    final octets = parts.map((p) {
      final v = int.parse(p);
      return v;
    }).toList();

    final ipInt =
        (octets[0] << 24) | (octets[1] << 16) | (octets[2] << 8) | octets[3];
    final mask =
        prefix == 0 ? 0 : (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF;
    final networkInt = ipInt & mask;
    final broadcastInt = networkInt | (~mask & 0xFFFFFFFF);
    final wildcard = ~mask & 0xFFFFFFFF;

    String intToIp(int val) =>
        '${(val >> 24) & 0xFF}.${(val >> 16) & 0xFF}.${(val >> 8) & 0xFF}.${val & 0xFF}';

    String intToBinary(int val) => [
          _padBinary((val >> 24) & 0xFF),
          _padBinary((val >> 16) & 0xFF),
          _padBinary((val >> 8) & 0xFF),
          _padBinary(val & 0xFF),
        ].join('.');

    // ── IP Class ──────────────────────────────────────────────────────────
    final firstOctet = octets[0];
    String ipClass;
    IpClassInfo classInfo;
    IpValidityInfo validityInfo;

    if (firstOctet >= 1 && firstOctet <= 126) {
      ipClass = 'A';
      classInfo = const IpClassInfo(
        className: 'Class A',
        range: '1.0.0.0 – 126.255.255.255',
        defaultMask: '255.0.0.0  (/8)',
        usage: 'شبکه‌های بسیار بزرگ، سازمان‌های دولتی و ISP های بزرگ',
        scientificReason:
            'بیت اول آدرس برابر 0 است (0xxxxxxx). این الگو توسط IANA برای شبکه‌های بزرگ رزرو شده و ۱۲۶ شبکه با هر کدام ~۱۶ میلیون هاست فراهم می‌کند.',
        bitsPattern: '0xxxxxxx',
      );
    } else if (firstOctet == 127) {
      ipClass = 'Loopback';
      classInfo = const IpClassInfo(
        className: 'Loopback',
        range: '127.0.0.0 – 127.255.255.255',
        defaultMask: '255.0.0.0  (/8)',
        usage: 'تست داخلی، ارتباط نرم‌افزار با خودش بدون نیاز به کارت شبکه',
        scientificReason:
            'طبق RFC 1122، بلوک 127.0.0.0/8 برای loopback رزرو شده. ترافیک ارسال‌شده به این آدرس‌ها توسط kernel سیستم‌عامل قبل از رسیدن به لایه فیزیکی بازگردانده می‌شود.',
        bitsPattern: '01111111',
      );
    } else if (firstOctet >= 128 && firstOctet <= 191) {
      ipClass = 'B';
      classInfo = const IpClassInfo(
        className: 'Class B',
        range: '128.0.0.0 – 191.255.255.255',
        defaultMask: '255.255.0.0  (/16)',
        usage: 'دانشگاه‌ها، سازمان‌های متوسط و ISP های منطقه‌ای',
        scientificReason:
            'دو بیت اول برابر 10 است (10xxxxxx). این طراحی ۱۶,۳۸۴ شبکه با هر کدام ۶۵,۵۳۴ هاست قابل استفاده فراهم می‌کند. مناسب سازمان‌های متوسط تا بزرگ.',
        bitsPattern: '10xxxxxx',
      );
    } else if (firstOctet >= 192 && firstOctet <= 223) {
      ipClass = 'C';
      classInfo = const IpClassInfo(
        className: 'Class C',
        range: '192.0.0.0 – 223.255.255.255',
        defaultMask: '255.255.255.0  (/24)',
        usage: 'شبکه‌های خانگی، شرکت‌های کوچک و LAN های معمولی',
        scientificReason:
            'سه بیت اول برابر 110 است (110xxxxx). بیش از ۲ میلیون شبکه با هر کدام ۲۵۴ هاست. رایج‌ترین کلاس در شبکه‌های خانگی و دفاتر کوچک.',
        bitsPattern: '110xxxxx',
      );
    } else if (firstOctet >= 224 && firstOctet <= 239) {
      ipClass = 'D';
      classInfo = const IpClassInfo(
        className: 'Class D  (Multicast)',
        range: '224.0.0.0 – 239.255.255.255',
        defaultMask: 'تعریف‌نشده',
        usage: 'ارسال همزمان به گروهی از گیرنده‌ها (IPTV، پروتکل‌های routing)',
        scientificReason:
            'چهار بیت اول برابر 1110 است. این آدرس‌ها برای Multicast Group Addressing طراحی شده‌اند. هیچ Subnet Mask یا host address برای آن‌ها تعریف نمی‌شود (RFC 3171).',
        bitsPattern: '1110xxxx',
      );
    } else {
      ipClass = 'E';
      classInfo = const IpClassInfo(
        className: 'Class E  (Reserved)',
        range: '240.0.0.0 – 255.255.255.255',
        defaultMask: 'تعریف‌نشده',
        usage: 'رزرو شده برای تحقیقات آینده، در حال حاضر غیرقابل استفاده',
        scientificReason:
            'چهار بیت اول برابر 1111 است. طبق RFC 1112 این بلوک رزرو شده و در اینترنت عمومی روت نمی‌شود. 255.255.255.255 آدرس Broadcast محلی است.',
        bitsPattern: '1111xxxx',
      );
    }

    final isPrivate = (firstOctet == 10) ||
        (firstOctet == 172 && octets[1] >= 16 && octets[1] <= 31) ||
        (firstOctet == 192 && octets[1] == 168);

    final isLoopback = firstOctet == 127;
    final isLinkLocal = firstOctet == 169 && octets[1] == 254;
    final isMulticast = firstOctet >= 224 && firstOctet <= 239;
    final isReserved = firstOctet >= 240;
    final isZeroNetwork = firstOctet == 0;
    final isBroadcast = octets[0] == 255 &&
        octets[1] == 255 &&
        octets[2] == 255 &&
        octets[3] == 255;
    final isDocumentation =
        (firstOctet == 192 && octets[1] == 0 && octets[2] == 2) ||
            (firstOctet == 198 && octets[1] == 51 && octets[2] == 100) ||
            (firstOctet == 203 && octets[1] == 0 && octets[2] == 113);

    if (isBroadcast) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'غیرمجاز — Limited Broadcast',
        reason:
            '255.255.255.255 آدرس Limited Broadcast است. هیچ هاستی نمی‌تواند این آدرس را به عنوان IP خود داشته باشد. این آدرس برای ارسال پیام به تمام هاست‌های شبکه محلی استفاده می‌شود.',
        rfc: 'RFC 919',
        category: 'broadcast',
      );
    } else if (isZeroNetwork) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'غیرمجاز — آدرس شبکه صفر',
        reason:
            'اکتت اول برابر 0 است. بلوک 0.0.0.0/8 برای "این شبکه" رزرو شده و قابل انتساب به هاست نیست. 0.0.0.0 آدرس Default Route است.',
        rfc: 'RFC 1122',
        category: 'reserved',
      );
    } else if (isLoopback) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'غیرمجاز در شبکه — Loopback',
        reason:
            'بلوک 127.0.0.0/8 برای Loopback Interface رزرو شده است. این آدرس‌ها در هیچ شبکه فیزیکی قابل استفاده نیستند و ترافیک آن‌ها هرگز از کارت شبکه خارج نمی‌شود.',
        rfc: 'RFC 1122  §3.2.1.3',
        category: 'loopback',
      );
    } else if (isLinkLocal) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'محدود — Link-Local',
        reason:
            'بلوک 169.254.0.0/16 برای APIPA (Automatic Private IP Addressing) رزرو شده. این آدرس‌ها فقط در یک لینک محلی معتبرند و نباید در شبکه‌های عمومی استفاده شوند.',
        rfc: 'RFC 3927',
        category: 'link-local',
      );
    } else if (isMulticast) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'غیرمجاز به عنوان هاست — Multicast',
        reason:
            'بلوک 224.0.0.0/4 برای Multicast Group Addressing رزرو شده. این آدرس‌ها فقط به عنوان آدرس مقصد استفاده می‌شوند و نمی‌توان آن‌ها را به یک interface انتساب داد.',
        rfc: 'RFC 3171',
        category: 'multicast',
      );
    } else if (isReserved) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'غیرمجاز — Reserved (Class E)',
        reason:
            'بلوک 240.0.0.0/4 کاملاً توسط IANA رزرو شده و در هیچ شبکه عمومی یا خصوصی قابل استفاده نیست. روترها این آدرس‌ها را drop می‌کنند.',
        rfc: 'RFC 1112',
        category: 'reserved',
      );
    } else if (isDocumentation) {
      validityInfo = const IpValidityInfo(
        isValid: false,
        status: 'غیرمجاز — Documentation Only',
        reason:
            'این آدرس فقط برای مستندات، آموزش و نمونه‌های کتب درسی رزرو شده است. در هیچ شبکه واقعی قابل استفاده نیست و روترها آن را forward نمی‌کنند.',
        rfc: 'RFC 5737',
        category: 'documentation',
      );
    } else if (isPrivate) {
      validityInfo = const IpValidityInfo(
        isValid: true,
        status: 'مجاز — Private Network',
        reason:
            'این آدرس در یکی از بلوک‌های Private تعریف‌شده در RFC 1918 قرار دارد (10.0.0.0/8، 172.16.0.0/12، 192.168.0.0/16). در شبکه‌های داخلی کاملاً مجاز است اما در اینترنت عمومی قابل روت‌شدن نیست و نیاز به NAT دارد.',
        rfc: 'RFC 1918',
        category: 'private',
      );
    } else {
      validityInfo = const IpValidityInfo(
        isValid: true,
        status: 'مجاز — Public IP',
        reason:
            'این آدرس در فضای آدرس‌دهی عمومی اینترنت قرار دارد. برای استفاده در اینترنت باید توسط IANA یا RIR منطقه‌ای (مثل RIPE برای اروپا) تخصیص داده شده باشد.',
        rfc: 'RFC 791',
        category: 'public',
      );
    }

    final total =
        prefix <= 30 ? (1 << (32 - prefix)) : (prefix == 31 ? 2 : 1);
    final usable =
        prefix <= 30 ? total - 2 : (prefix == 31 ? 2 : 1);

    return SubnetResult(
      networkAddress: intToIp(networkInt),
      broadcastAddress: intToIp(broadcastInt),
      subnetMask: intToIp(mask),
      wildcardMask: intToIp(wildcard),
      range: usable > 0
          ? '${intToIp(networkInt + 1)}  ←→  ${intToIp(broadcastInt - 1)}'
          : 'بدون هاست قابل استفاده',
      totalHosts: total,
      usableHosts: usable < 0 ? 0 : usable,
      ipClass: ipClass,
      binaryMask: intToBinary(mask),
      cidr: '$ip/$prefix',
      isPrivate: isPrivate,
      classInfo: classInfo,
      validityInfo: validityInfo,
    );
  }

  static String _padBinary(int val) =>
      val.toRadixString(2).padLeft(8, '0');

  /// تبدیل عدد بین مبناها
  ///
  /// پیش از تبدیل، ورودی با IpValidator بررسی می‌شود.
  static BinaryConversionResult convertNumber(String input, String fromBase) {
    IpValidator.validateNumberInput(input, fromBase);

    final trimmed = input.trim();
    int decimal;
    switch (fromBase) {
      case 'decimal':
        decimal = int.parse(trimmed);
        break;
      case 'binary':
        decimal = int.parse(trimmed, radix: 2);
        break;
      case 'hex':
        decimal = int.parse(trimmed, radix: 16);
        break;
      case 'octal':
        decimal = int.parse(trimmed, radix: 8);
        break;
      default:
        decimal = int.parse(trimmed);
    }

    return BinaryConversionResult(
      decimal: decimal.toString(),
      binary: decimal.toRadixString(2),
      hex: decimal.toRadixString(16).toUpperCase(),
      octal: decimal.toRadixString(8),
    );
  }

  /// تبدیل آدرس IP به باینری
  static String ipToBinary(String ip) {
    try {
      IpValidator.validateIp(ip);
      final parts = ip.trim().split('.');
      return parts
          .map((p) => int.parse(p).toRadixString(2).padLeft(8, '0'))
          .join(' ');
    } on NetworkCalcException {
      return '';
    }
  }

  /// محاسبه VLSM
  ///
  /// پیش از محاسبه، network address، prefix و تعداد هاست‌ها validate می‌شوند.
  static List<String> vlsmSubnets(
      String network, int prefix, List<int> hostCounts) {
    IpValidator.validateIp(network);
    IpValidator.validatePrefix(prefix);
    IpValidator.validateHostCounts(hostCounts);

    final sorted = List<int>.from(hostCounts)..sort((a, b) => b.compareTo(a));
    final results = <String>[];

    final parts = network.split('.');
    int networkInt = (int.parse(parts[0]) << 24) |
        (int.parse(parts[1]) << 16) |
        (int.parse(parts[2]) << 8) |
        int.parse(parts[3]);

    String intToIp(int v) =>
        '${(v >> 24) & 0xFF}.${(v >> 16) & 0xFF}.${(v >> 8) & 0xFF}.${v & 0xFF}';

    for (final count in sorted) {
      int bits = 2;
      while ((1 << bits) - 2 < count) {
        bits++;
      }
      final subPrefix = 32 - bits;
      final subMask = (0xFFFFFFFF << bits) & 0xFFFFFFFF;
      final broadcast = networkInt | (~subMask & 0xFFFFFFFF);
      results.add(
        '/${subPrefix}  →  ${intToIp(networkInt)} - ${intToIp(broadcast)}  (${(1 << bits) - 2} هاست)',
      );
      networkInt = broadcast + 1;
    }

    return results;
  }
}
