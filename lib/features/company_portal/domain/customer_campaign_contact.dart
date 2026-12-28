import '../../../core/utils/arabic_numbers_utils.dart';

/// Contact model representing a customer targeted for WhatsApp/SMS campaigns
class CustomerCampaignContact {
  final String id;
  final String name;
  final String rawPhone;
  final String cleanPhone;
  final double totalSpend;
  final int totalInvoices;
  final List<String> prizesWon;
  final List<String> branches;
  final String lastBranch;
  final DateTime? lastVisitDate;
  final String? sourceTag;
  final List<String> alternateNames;
  ContactDispatchStatus status;
  bool? isWhatsAppActive;

  CustomerCampaignContact({
    required this.id,
    required this.name,
    required this.rawPhone,
    required this.cleanPhone,
    required this.totalSpend,
    required this.totalInvoices,
    required this.prizesWon,
    required this.branches,
    required this.lastBranch,
    this.lastVisitDate,
    this.sourceTag,
    this.alternateNames = const [],
    this.status = ContactDispatchStatus.pending,
    this.isWhatsAppActive,
  });

  bool get isWinner => prizesWon.isNotEmpty;
  bool get isRepeat => totalInvoices >= 2;

  /// Pre-computed search index token for ultra-fast O(1) filtering (Rule 9)
  late final String searchIndex = () {
    final sb = StringBuffer();
    sb.write(name.toLowerCase());
    sb.write(' ');
    sb.write(rawPhone.toEnglishDigits());
    sb.write(' ');
    sb.write(cleanPhone);
    sb.write(' ');
    for (final b in branches) {
      sb.write(b.toLowerCase());
      sb.write(' ');
    }
    for (final alternate in alternateNames) {
      sb.write(alternate.toLowerCase().toEnglishDigits());
      sb.write(' ');
    }
    return sb.toString();
  }();
}

enum ContactDispatchStatus {
  pending,
  sent,
  failed,
  skipped,
}
