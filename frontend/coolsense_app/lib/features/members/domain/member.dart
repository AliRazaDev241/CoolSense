class Member {
  final int id;
  final String username;
  const Member({required this.id, required this.username});

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        id: json['id'] as int,
        username: json['username'] as String,
      );
}

class MembersResponse {
  final Member manager;
  final List<Member> members;
  const MembersResponse({required this.manager, required this.members});

  factory MembersResponse.fromJson(Map<String, dynamic> json) => MembersResponse(
        manager: Member.fromJson(json['manager'] as Map<String, dynamic>),
        members: (json['members'] as List)
            .map((e) => Member.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

enum InviteType { singleUse, reusable }

extension InviteTypeX on InviteType {
  String get apiValue => this == InviteType.singleUse ? 'single_use' : 'reusable';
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