class Member {
  final int id;
  final String username;
  const Member({required this.id, required this.username});

  factory Member.fromJson(Map<String, dynamic> json) =>
      Member(id: json['id'] as int, username: json['username'] as String);
}

class MembersResponse {
  final Member manager;
  final List<Member> members;
  const MembersResponse({required this.manager, required this.members});

  factory MembersResponse.fromJson(Map<String, dynamic> json) =>
      MembersResponse(
        manager: Member.fromJson(json['manager'] as Map<String, dynamic>),
        members: (json['members'] as List)
            .map((e) => Member.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

enum InviteType { singleUse, reusable }

extension InviteTypeX on InviteType {
  String get apiValue =>
      this == InviteType.singleUse ? 'single_use' : 'reusable';
  String get label => this == InviteType.singleUse ? 'Single Use' : 'Reusable';
}

class InviteResult {
  final String inviteCode;
  final DateTime? expiresAt;
  const InviteResult({required this.inviteCode, this.expiresAt});

  factory InviteResult.fromJson(Map<String, dynamic> json) => InviteResult(
    inviteCode: json['invite_code'] as String,
    expiresAt: json['expires_at'] != null
        ? DateTime.parse(json['expires_at'] as String)
        : null,
  );
}

/// The single currently-active invite for a building (at most one can
/// exist at a time per the backend). `usedBy` shape isn't documented in
/// api.md beyond "[]" — treated as an opaque list here; only its length
/// (use count) is surfaced in the UI. TODO: confirm usedBy item shape
/// with backend if per-user display is ever needed.
class ActiveInvite {
  final String inviteCode;
  final DateTime? expiresAt;
  final InviteType inviteType;
  final String? email;
  final int? maxUses;
  final List<dynamic> usedBy;

  const ActiveInvite({
    required this.inviteCode,
    this.expiresAt,
    required this.inviteType,
    this.email,
    this.maxUses,
    this.usedBy = const [],
  });

  factory ActiveInvite.fromJson(Map<String, dynamic> json) => ActiveInvite(
    inviteCode: json['invite_code'] as String,
    expiresAt: json['expires_at'] != null
        ? DateTime.parse(json['expires_at'] as String)
        : null,
    inviteType: (json['invite_type'] as String) == 'single_use'
        ? InviteType.singleUse
        : InviteType.reusable,
    email: json['email'] as String?,
    maxUses: json['max_uses'] as int?,
    usedBy: (json['used_by'] as List?) ?? const [],
  );

  int get usedCount => usedBy.length;
}
