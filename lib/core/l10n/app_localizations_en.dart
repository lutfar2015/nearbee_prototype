// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'NearBee';

  @override
  String get welcomeTitle => 'Discover people nearby.';

  @override
  String get welcomeSubtitle => 'Connect beyond proximity.';

  @override
  String get createAccount => 'Create account';

  @override
  String get logIn => 'Log in';

  @override
  String get adultNotice =>
      'NearBee is for adults 18+. By continuing you agree to the Terms and Privacy Policy.';

  @override
  String get nearby => 'Nearby';

  @override
  String get available => 'Available';

  @override
  String get invisible => 'Invisible';

  @override
  String get paused => 'Paused';

  @override
  String get nearbyNow => 'Nearby now';

  @override
  String nearbyPeople(int count) {
    return 'Nearby · $count people';
  }

  @override
  String get noOneNearby => 'No one nearby right now';

  @override
  String get noOneNearbyBody =>
      'No one is showing as nearby right now. Check back soon.';

  @override
  String get recentlyNearby => 'Recently nearby';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get locationOff => 'Location is off';

  @override
  String get locationOffBody =>
      'Turn on location access to discover people nearby. Others never see where you are.';

  @override
  String get preciseLocationRequired =>
      'Turn on location access to discover people nearby.';

  @override
  String get goAvailable => 'Go Available';

  @override
  String get resumeNow => 'Resume now';

  @override
  String get invisibleBody =>
      'You\'re invisible. You won\'t appear and you won\'t see others.';

  @override
  String get offlineBanner => 'You\'re offline — some things may not load.';

  @override
  String get discoverError => 'Couldn\'t look for people nearby';

  @override
  String get tryAgain => 'Try again';

  @override
  String get howNearbyWorks => 'How Nearby works';

  @override
  String get onlyAvailableTitle => 'Only while you\'re Available';

  @override
  String get onlyAvailableBody =>
      'We look for people nearby while the app is open and you\'re set to Available.';

  @override
  String get neverYourLocationTitle => 'Never your location';

  @override
  String get neverYourLocationBody =>
      'People see your profile photo in their Nearby circle. No map or pinpoint is shown.';

  @override
  String get inControlTitle => 'You\'re in control';

  @override
  String get inControlBody =>
      'Go Invisible or pause any time. Blocking someone hides you from each other everywhere.';

  @override
  String get noTrailTitle => 'We don\'t keep a trail';

  @override
  String get noTrailBody =>
      'Your position is used for matching and then discarded. We keep only a list of who you were near, by day, for 30 days — and you can clear it.';

  @override
  String get othersSeeNearby =>
      'Others can see that you\'re nearby — never where.';

  @override
  String get follow => 'Follow';

  @override
  String get addFriend => 'Add friend';

  @override
  String get viewFullProfile => 'View full profile';

  @override
  String get profileUnavailable => 'This profile isn\'t available.';

  @override
  String get discoverTab => 'Discover';

  @override
  String get feedTab => 'Feed';

  @override
  String get createTab => 'Create';

  @override
  String get notificationsTab => 'Notifications';

  @override
  String get profileTab => 'Profile';

  @override
  String get detailsTitle => 'Create your account';

  @override
  String get fullName => 'Full name';

  @override
  String get username => 'Username';

  @override
  String get dateOfBirth => 'Date of birth';

  @override
  String get continueLabel => 'Continue';

  @override
  String get interestsTitle => 'What are you into?';

  @override
  String get interestsBody =>
      'Pick at least 3. We use these to find people and posts you\'ll like.';

  @override
  String get occupationTitle => 'What do you do?';

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get profileSetupTitle => 'Set up your profile';

  @override
  String get finish => 'Finish';

  @override
  String get locationPrimingTitle => 'Find people nearby';

  @override
  String get locationPrimingBody =>
      'NearBee uses your location only to discover people nearby. Others never see where you are.';

  @override
  String get allow => 'Allow';

  @override
  String get notNow => 'Not now';

  @override
  String get permissionsTitle => 'Stay in the loop';

  @override
  String get permissionsBody =>
      'Get notified about follows, friend requests and messages.';

  @override
  String get verifyTitle => 'Check your email';

  @override
  String get verifyBody =>
      'Enter the 6-digit code we sent to your email address.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'Use at least 10 characters.';

  @override
  String get or => 'or';

  @override
  String get signInApple => 'Continue with Apple';

  @override
  String get signInGoogle => 'Continue with Google';

  @override
  String get availabilityTitle => 'Your availability';

  @override
  String get availableDescription =>
      'People nearby can see you while the app is open.';

  @override
  String get invisibleDescription =>
      'You won\'t appear and you won\'t see others.';

  @override
  String get pausedDescription => 'Take a break. Resume automatically.';

  @override
  String get pauseFor => 'Pause for';

  @override
  String get fifteenMinutes => '15 min';

  @override
  String get oneHour => '1 hour';

  @override
  String get fourHours => '4 hours';

  @override
  String get untilTomorrow => 'Until tomorrow 6 AM';

  @override
  String get untilTurnOn => 'Until I turn it on';

  @override
  String get nearbyListTitle => 'Nearby';

  @override
  String get emptyRecentTitle => 'No one yet';

  @override
  String get emptyRecentBody =>
      'People you\'ve been near in the last 30 days will appear here.';

  @override
  String get mockDataNotice => 'Prototype · sample profiles only';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get discoverErrorBody => 'Please try again in a moment.';

  @override
  String get previewState => 'Preview state';

  @override
  String get sampleProfiles => 'Sample profiles';

  @override
  String get loadingState => 'Loading';

  @override
  String get emptyState => 'Empty';

  @override
  String get errorState => 'Error';

  @override
  String get offlineState => 'Offline';

  @override
  String get locationOffState => 'Location off';

  @override
  String get searchLabel => 'Search';

  @override
  String get messagesLabel => 'Messages';

  @override
  String availabilityLabel(Object label) {
    return 'Availability: $label';
  }

  @override
  String sharedInterests(int count) {
    return '$count shared interests';
  }

  @override
  String get following => 'Following';

  @override
  String get requestSent => 'Request sent';

  @override
  String get profileUnavailableTitle => 'This profile isn\'t available.';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get passwordResetMock =>
      'Password reset is not connected in this mock.';

  @override
  String get newHereCreateAccount => 'New here? Create account';

  @override
  String get underageTitle => 'NearBee is for people 18 and over.';

  @override
  String get underageBody =>
      'You can try creating an account again after 24 hours.';

  @override
  String get backToWelcome => 'Back to welcome';

  @override
  String get verificationCode => '6-digit code';

  @override
  String get invalidVerificationCode => 'Enter the 6-digit code.';

  @override
  String get resendCode => 'Resend code';

  @override
  String get usernameExample => 'e.g. maya.rahman';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get invalidDetails =>
      'Add your name, a valid username and date of birth.';

  @override
  String get genderOptional => 'Gender (optional)';

  @override
  String get woman => 'Woman';

  @override
  String get man => 'Man';

  @override
  String get nonBinary => 'Non-binary';

  @override
  String get preferNotToSay => 'Prefer not to say';

  @override
  String get maxInterestsReached => 'Choose up to 10 interests.';

  @override
  String get occupationCustom => 'Or type it';

  @override
  String get bioOptional => 'Bio (optional)';

  @override
  String get bioHint => 'A little about you';

  @override
  String get socialsOptional => 'Add your socials (optional)';

  @override
  String get socialUsername => 'username';

  @override
  String get instagram => 'Instagram';

  @override
  String get tiktok => 'TikTok';

  @override
  String get facebook => 'Facebook';

  @override
  String get xSocial => 'X';

  @override
  String get samplePhotoSelected => 'Sample profile photo selected';

  @override
  String get addProfilePhoto => 'Add a profile photo';

  @override
  String get samplePhotoAdded => 'Sample photo added';

  @override
  String get profilePhotoRequired =>
      'Add a profile photo to appear in Discover';

  @override
  String onboardingStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get nearbyProfile => 'Nearby profile';

  @override
  String get selfLabel => 'Me';

  @override
  String get pausedResumeBody => 'Paused · resumes automatically';

  @override
  String get post => 'Post';

  @override
  String get postDescription => 'Share a moment with your followers';

  @override
  String get mockFeedNotice => 'Prototype · sample posts only';

  @override
  String get samplePhoto => 'Sample photo';

  @override
  String get like => 'Like';

  @override
  String get unlike => 'Unlike';

  @override
  String get moreOptions => 'More options';

  @override
  String get samplePostMenu =>
      'Post options are sample-only in this prototype.';

  @override
  String get comments => 'Comments';

  @override
  String get commentsPrototypeNotice =>
      'Comments are not connected in this prototype.';

  @override
  String get sharingPrototypeNotice =>
      'Sharing is not connected in this prototype.';

  @override
  String likeCount(int count) {
    return '$count likes';
  }

  @override
  String get myProfile => 'My profile';

  @override
  String get settingsLabel => 'Settings';

  @override
  String get sampleProfileMenu =>
      'Profile options are sample-only in this prototype.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get shareProfile => 'Share profile';

  @override
  String get followers => 'Followers';

  @override
  String get postsTab => 'Posts';

  @override
  String get emptyProfilePosts => 'Share your first post';

  @override
  String get emptyProfilePostsBody => 'Show people who you are.';

  @override
  String get createPostAction => 'Create post';

  @override
  String get createPostPrototypeNotice =>
      'Post creation is not connected in this prototype.';

  @override
  String get followPrototypeNotice =>
      'Follow actions are sample-only in this prototype.';

  @override
  String get friendRequestPrototypeNotice =>
      'Friend requests are sample-only in this prototype.';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get story => 'Story';

  @override
  String get storyDescription => 'Share something for 24 hours';

  @override
  String get reel => 'Reel';

  @override
  String get reelDescription => 'Create a short video';

  @override
  String get poll => 'Poll';

  @override
  String get pollDescription => 'Ask your community';

  @override
  String get prototypePlaceholder =>
      'This part of the prototype is not implemented yet.';

  @override
  String get interestMusic => 'Music';

  @override
  String get interestSportOutdoors => 'Sport & outdoors';

  @override
  String get interestFoodDrink => 'Food & drink';

  @override
  String get interestTechnology => 'Technology';

  @override
  String get interestArtDesign => 'Art & design';

  @override
  String get interestTravel => 'Travel';

  @override
  String get interestGames => 'Games';

  @override
  String get interestBooksLearning => 'Books & learning';

  @override
  String get interestFitnessWellbeing => 'Fitness & wellbeing';

  @override
  String get interestBusiness => 'Business';

  @override
  String get interestCultureFaith => 'Culture & faith';

  @override
  String get interestNaturePets => 'Nature & pets';

  @override
  String get interestSocialCauses => 'Social causes';

  @override
  String get occupationStudent => 'Student';

  @override
  String get occupationDesigner => 'Designer';

  @override
  String get occupationEngineer => 'Engineer';

  @override
  String get occupationFounder => 'Founder';

  @override
  String get occupationCreator => 'Creator';

  @override
  String get occupationHealthcare => 'Healthcare';

  @override
  String get occupationTeacher => 'Teacher';

  @override
  String get occupationFreelancer => 'Freelancer';

  @override
  String get occupationArtist => 'Artist';

  @override
  String get occupationMarketing => 'Marketing';

  @override
  String get occupationFinance => 'Finance';

  @override
  String get occupationHospitality => 'Hospitality';

  @override
  String get occupationOther => 'Other';

  @override
  String get pause15Minutes => '15 min';

  @override
  String get pauseOneHour => '1 hour';

  @override
  String get pauseFourHours => '4 hours';

  @override
  String get pauseUntilTomorrow => 'Until tomorrow 6 AM';

  @override
  String get pauseUntilManual => 'Until I turn it on';
}
