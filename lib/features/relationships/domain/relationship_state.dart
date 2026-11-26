enum FollowState { none, following, followedBy, mutual }

enum FriendState { none, requestSent, requestReceived, friends }

class RelationshipState {
  const RelationshipState({required this.follow, required this.friend});

  final FollowState follow;
  final FriendState friend;

  bool get canMessage => follow == FollowState.mutual;

  String get followLabel => switch (follow) {
    FollowState.none => 'Follow',
    FollowState.following => 'Following',
    FollowState.followedBy => 'Follow back',
    FollowState.mutual => 'Following',
  };

  String get friendLabel => switch (friend) {
    FriendState.none => 'Add friend',
    FriendState.requestSent => 'Request sent',
    FriendState.requestReceived => 'Respond',
    FriendState.friends => 'Friends',
  };
}
