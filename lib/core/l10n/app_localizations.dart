import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'NearBee'**
  String get appTitle;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover people nearby.'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connect beyond proximity.'**
  String get welcomeSubtitle;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @adultNotice.
  ///
  /// In en, this message translates to:
  /// **'NearBee is for adults 18+. By continuing you agree to the Terms and Privacy Policy.'**
  String get adultNotice;

  /// No description provided for @nearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearby;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @invisible.
  ///
  /// In en, this message translates to:
  /// **'Invisible'**
  String get invisible;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @nearbyNow.
  ///
  /// In en, this message translates to:
  /// **'Nearby now'**
  String get nearbyNow;

  /// No description provided for @nearbyPeople.
  ///
  /// In en, this message translates to:
  /// **'Nearby · {count} people'**
  String nearbyPeople(int count);

  /// No description provided for @noOneNearby.
  ///
  /// In en, this message translates to:
  /// **'No one nearby right now'**
  String get noOneNearby;

  /// No description provided for @noOneNearbyBody.
  ///
  /// In en, this message translates to:
  /// **'No one is showing as nearby right now. Check back soon.'**
  String get noOneNearbyBody;

  /// No description provided for @recentlyNearby.
  ///
  /// In en, this message translates to:
  /// **'Recently nearby'**
  String get recentlyNearby;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @locationOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off'**
  String get locationOff;

  /// No description provided for @locationOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on location access to discover people nearby. Others never see where you are.'**
  String get locationOffBody;

  /// No description provided for @preciseLocationRequired.
  ///
  /// In en, this message translates to:
  /// **'Turn on location access to discover people nearby.'**
  String get preciseLocationRequired;

  /// No description provided for @goAvailable.
  ///
  /// In en, this message translates to:
  /// **'Go Available'**
  String get goAvailable;

  /// No description provided for @resumeNow.
  ///
  /// In en, this message translates to:
  /// **'Resume now'**
  String get resumeNow;

  /// No description provided for @invisibleBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re invisible. You won\'t appear and you won\'t see others.'**
  String get invisibleBody;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline — some things may not load.'**
  String get offlineBanner;

  /// No description provided for @discoverError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t look for people nearby'**
  String get discoverError;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @howNearbyWorks.
  ///
  /// In en, this message translates to:
  /// **'How Nearby works'**
  String get howNearbyWorks;

  /// No description provided for @onlyAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Only while you\'re Available'**
  String get onlyAvailableTitle;

  /// No description provided for @onlyAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'We look for people nearby while the app is open and you\'re set to Available.'**
  String get onlyAvailableBody;

  /// No description provided for @neverYourLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Never your location'**
  String get neverYourLocationTitle;

  /// No description provided for @neverYourLocationBody.
  ///
  /// In en, this message translates to:
  /// **'People see your profile photo in their Nearby circle. No map or pinpoint is shown.'**
  String get neverYourLocationBody;

  /// No description provided for @inControlTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re in control'**
  String get inControlTitle;

  /// No description provided for @inControlBody.
  ///
  /// In en, this message translates to:
  /// **'Go Invisible or pause any time. Blocking someone hides you from each other everywhere.'**
  String get inControlBody;

  /// No description provided for @noTrailTitle.
  ///
  /// In en, this message translates to:
  /// **'We don\'t keep a trail'**
  String get noTrailTitle;

  /// No description provided for @noTrailBody.
  ///
  /// In en, this message translates to:
  /// **'Your position is used for matching and then discarded. We keep only a list of who you were near, by day, for 30 days — and you can clear it.'**
  String get noTrailBody;

  /// No description provided for @othersSeeNearby.
  ///
  /// In en, this message translates to:
  /// **'Others can see that you\'re nearby — never where.'**
  String get othersSeeNearby;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @addFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get addFriend;

  /// No description provided for @viewFullProfile.
  ///
  /// In en, this message translates to:
  /// **'View full profile'**
  String get viewFullProfile;

  /// No description provided for @profileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This profile isn\'t available.'**
  String get profileUnavailable;

  /// No description provided for @discoverTab.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverTab;

  /// No description provided for @feedTab.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get feedTab;

  /// No description provided for @createTab.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createTab;

  /// No description provided for @notificationsTab.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTab;

  /// No description provided for @profileTab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTab;

  /// No description provided for @detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get detailsTitle;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dateOfBirth;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @interestsTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you into?'**
  String get interestsTitle;

  /// No description provided for @interestsBody.
  ///
  /// In en, this message translates to:
  /// **'Pick at least 3. We use these to find people and posts you\'ll like.'**
  String get interestsBody;

  /// No description provided for @occupationTitle.
  ///
  /// In en, this message translates to:
  /// **'What do you do?'**
  String get occupationTitle;

  /// No description provided for @skipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipForNow;

  /// No description provided for @profileSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile'**
  String get profileSetupTitle;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @locationPrimingTitle.
  ///
  /// In en, this message translates to:
  /// **'Find people nearby'**
  String get locationPrimingTitle;

  /// No description provided for @locationPrimingBody.
  ///
  /// In en, this message translates to:
  /// **'NearBee uses your location only to discover people nearby. Others never see where you are.'**
  String get locationPrimingBody;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @permissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay in the loop'**
  String get permissionsTitle;

  /// No description provided for @permissionsBody.
  ///
  /// In en, this message translates to:
  /// **'Get notified about follows, friend requests and messages.'**
  String get permissionsBody;

  /// No description provided for @verifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get verifyTitle;

  /// No description provided for @verifyBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code we sent to your email address.'**
  String get verifyBody;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters.'**
  String get passwordHint;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @signInApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get signInApple;

  /// No description provided for @signInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInGoogle;

  /// No description provided for @availabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Your availability'**
  String get availabilityTitle;

  /// No description provided for @availableDescription.
  ///
  /// In en, this message translates to:
  /// **'People nearby can see you while the app is open.'**
  String get availableDescription;

  /// No description provided for @invisibleDescription.
  ///
  /// In en, this message translates to:
  /// **'You won\'t appear and you won\'t see others.'**
  String get invisibleDescription;

  /// No description provided for @pausedDescription.
  ///
  /// In en, this message translates to:
  /// **'Take a break. Resume automatically.'**
  String get pausedDescription;

  /// No description provided for @pauseFor.
  ///
  /// In en, this message translates to:
  /// **'Pause for'**
  String get pauseFor;

  /// No description provided for @fifteenMinutes.
  ///
  /// In en, this message translates to:
  /// **'15 min'**
  String get fifteenMinutes;

  /// No description provided for @oneHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get oneHour;

  /// No description provided for @fourHours.
  ///
  /// In en, this message translates to:
  /// **'4 hours'**
  String get fourHours;

  /// No description provided for @untilTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Until tomorrow 6 AM'**
  String get untilTomorrow;

  /// No description provided for @untilTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Until I turn it on'**
  String get untilTurnOn;

  /// No description provided for @nearbyListTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearbyListTitle;

  /// No description provided for @emptyRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'No one yet'**
  String get emptyRecentTitle;

  /// No description provided for @emptyRecentBody.
  ///
  /// In en, this message translates to:
  /// **'People you\'ve been near in the last 30 days will appear here.'**
  String get emptyRecentBody;

  /// No description provided for @mockDataNotice.
  ///
  /// In en, this message translates to:
  /// **'Prototype · sample profiles only'**
  String get mockDataNotice;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @discoverErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get discoverErrorBody;

  /// No description provided for @previewState.
  ///
  /// In en, this message translates to:
  /// **'Preview state'**
  String get previewState;

  /// No description provided for @sampleProfiles.
  ///
  /// In en, this message translates to:
  /// **'Sample profiles'**
  String get sampleProfiles;

  /// No description provided for @loadingState.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingState;

  /// No description provided for @emptyState.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get emptyState;

  /// No description provided for @errorState.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get errorState;

  /// No description provided for @offlineState.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineState;

  /// No description provided for @locationOffState.
  ///
  /// In en, this message translates to:
  /// **'Location off'**
  String get locationOffState;

  /// No description provided for @searchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchLabel;

  /// No description provided for @messagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messagesLabel;

  /// No description provided for @availabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Availability: {label}'**
  String availabilityLabel(Object label);

  /// No description provided for @sharedInterests.
  ///
  /// In en, this message translates to:
  /// **'{count} shared interests'**
  String sharedInterests(int count);

  /// No description provided for @following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get following;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get requestSent;

  /// No description provided for @profileUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'This profile isn\'t available.'**
  String get profileUnavailableTitle;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @passwordResetMock.
  ///
  /// In en, this message translates to:
  /// **'Password reset is not connected in this mock.'**
  String get passwordResetMock;

  /// No description provided for @newHereCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'New here? Create account'**
  String get newHereCreateAccount;

  /// No description provided for @underageTitle.
  ///
  /// In en, this message translates to:
  /// **'NearBee is for people 18 and over.'**
  String get underageTitle;

  /// No description provided for @underageBody.
  ///
  /// In en, this message translates to:
  /// **'You can try creating an account again after 24 hours.'**
  String get underageBody;

  /// No description provided for @backToWelcome.
  ///
  /// In en, this message translates to:
  /// **'Back to welcome'**
  String get backToWelcome;

  /// No description provided for @verificationCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get verificationCode;

  /// No description provided for @invalidVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get invalidVerificationCode;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @usernameExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. maya.rahman'**
  String get usernameExample;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @invalidDetails.
  ///
  /// In en, this message translates to:
  /// **'Add your name, a valid username and date of birth.'**
  String get invalidDetails;

  /// No description provided for @genderOptional.
  ///
  /// In en, this message translates to:
  /// **'Gender (optional)'**
  String get genderOptional;

  /// No description provided for @woman.
  ///
  /// In en, this message translates to:
  /// **'Woman'**
  String get woman;

  /// No description provided for @man.
  ///
  /// In en, this message translates to:
  /// **'Man'**
  String get man;

  /// No description provided for @nonBinary.
  ///
  /// In en, this message translates to:
  /// **'Non-binary'**
  String get nonBinary;

  /// No description provided for @preferNotToSay.
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get preferNotToSay;

  /// No description provided for @maxInterestsReached.
  ///
  /// In en, this message translates to:
  /// **'Choose up to 10 interests.'**
  String get maxInterestsReached;

  /// No description provided for @occupationCustom.
  ///
  /// In en, this message translates to:
  /// **'Or type it'**
  String get occupationCustom;

  /// No description provided for @bioOptional.
  ///
  /// In en, this message translates to:
  /// **'Bio (optional)'**
  String get bioOptional;

  /// No description provided for @bioHint.
  ///
  /// In en, this message translates to:
  /// **'A little about you'**
  String get bioHint;

  /// No description provided for @socialsOptional.
  ///
  /// In en, this message translates to:
  /// **'Add your socials (optional)'**
  String get socialsOptional;

  /// No description provided for @socialUsername.
  ///
  /// In en, this message translates to:
  /// **'username'**
  String get socialUsername;

  /// No description provided for @instagram.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get instagram;

  /// No description provided for @tiktok.
  ///
  /// In en, this message translates to:
  /// **'TikTok'**
  String get tiktok;

  /// No description provided for @facebook.
  ///
  /// In en, this message translates to:
  /// **'Facebook'**
  String get facebook;

  /// No description provided for @xSocial.
  ///
  /// In en, this message translates to:
  /// **'X'**
  String get xSocial;

  /// No description provided for @samplePhotoSelected.
  ///
  /// In en, this message translates to:
  /// **'Sample profile photo selected'**
  String get samplePhotoSelected;

  /// No description provided for @addProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a profile photo'**
  String get addProfilePhoto;

  /// No description provided for @samplePhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Sample photo added'**
  String get samplePhotoAdded;

  /// No description provided for @profilePhotoRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a profile photo to appear in Discover'**
  String get profilePhotoRequired;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardingStep(int step, int total);

  /// No description provided for @nearbyProfile.
  ///
  /// In en, this message translates to:
  /// **'Nearby profile'**
  String get nearbyProfile;

  /// No description provided for @selfLabel.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get selfLabel;

  /// No description provided for @pausedResumeBody.
  ///
  /// In en, this message translates to:
  /// **'Paused · resumes automatically'**
  String get pausedResumeBody;

  /// No description provided for @post.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get post;

  /// No description provided for @postDescription.
  ///
  /// In en, this message translates to:
  /// **'Share a moment with your followers'**
  String get postDescription;

  /// No description provided for @mockFeedNotice.
  ///
  /// In en, this message translates to:
  /// **'Prototype · sample posts only'**
  String get mockFeedNotice;

  /// No description provided for @samplePhoto.
  ///
  /// In en, this message translates to:
  /// **'Sample photo'**
  String get samplePhoto;

  /// No description provided for @like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// No description provided for @unlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get unlike;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @samplePostMenu.
  ///
  /// In en, this message translates to:
  /// **'Post options are sample-only in this prototype.'**
  String get samplePostMenu;

  /// No description provided for @comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get comments;

  /// No description provided for @commentsPrototypeNotice.
  ///
  /// In en, this message translates to:
  /// **'Comments are not connected in this prototype.'**
  String get commentsPrototypeNotice;

  /// No description provided for @sharingPrototypeNotice.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not connected in this prototype.'**
  String get sharingPrototypeNotice;

  /// No description provided for @likeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} likes'**
  String likeCount(int count);

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @settingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsLabel;

  /// No description provided for @sampleProfileMenu.
  ///
  /// In en, this message translates to:
  /// **'Profile options are sample-only in this prototype.'**
  String get sampleProfileMenu;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @shareProfile.
  ///
  /// In en, this message translates to:
  /// **'Share profile'**
  String get shareProfile;

  /// No description provided for @followers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get followers;

  /// No description provided for @postsTab.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get postsTab;

  /// No description provided for @emptyProfilePosts.
  ///
  /// In en, this message translates to:
  /// **'Share your first post'**
  String get emptyProfilePosts;

  /// No description provided for @emptyProfilePostsBody.
  ///
  /// In en, this message translates to:
  /// **'Show people who you are.'**
  String get emptyProfilePostsBody;

  /// No description provided for @createPostAction.
  ///
  /// In en, this message translates to:
  /// **'Create post'**
  String get createPostAction;

  /// No description provided for @createPostPrototypeNotice.
  ///
  /// In en, this message translates to:
  /// **'Post creation is not connected in this prototype.'**
  String get createPostPrototypeNotice;

  /// No description provided for @followPrototypeNotice.
  ///
  /// In en, this message translates to:
  /// **'Follow actions are sample-only in this prototype.'**
  String get followPrototypeNotice;

  /// No description provided for @friendRequestPrototypeNotice.
  ///
  /// In en, this message translates to:
  /// **'Friend requests are sample-only in this prototype.'**
  String get friendRequestPrototypeNotice;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @story.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get story;

  /// No description provided for @storyDescription.
  ///
  /// In en, this message translates to:
  /// **'Share something for 24 hours'**
  String get storyDescription;

  /// No description provided for @reel.
  ///
  /// In en, this message translates to:
  /// **'Reel'**
  String get reel;

  /// No description provided for @reelDescription.
  ///
  /// In en, this message translates to:
  /// **'Create a short video'**
  String get reelDescription;

  /// No description provided for @poll.
  ///
  /// In en, this message translates to:
  /// **'Poll'**
  String get poll;

  /// No description provided for @pollDescription.
  ///
  /// In en, this message translates to:
  /// **'Ask your community'**
  String get pollDescription;

  /// No description provided for @prototypePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'This part of the prototype is not implemented yet.'**
  String get prototypePlaceholder;

  /// No description provided for @interestMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get interestMusic;

  /// No description provided for @interestSportOutdoors.
  ///
  /// In en, this message translates to:
  /// **'Sport & outdoors'**
  String get interestSportOutdoors;

  /// No description provided for @interestFoodDrink.
  ///
  /// In en, this message translates to:
  /// **'Food & drink'**
  String get interestFoodDrink;

  /// No description provided for @interestTechnology.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get interestTechnology;

  /// No description provided for @interestArtDesign.
  ///
  /// In en, this message translates to:
  /// **'Art & design'**
  String get interestArtDesign;

  /// No description provided for @interestTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get interestTravel;

  /// No description provided for @interestGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get interestGames;

  /// No description provided for @interestBooksLearning.
  ///
  /// In en, this message translates to:
  /// **'Books & learning'**
  String get interestBooksLearning;

  /// No description provided for @interestFitnessWellbeing.
  ///
  /// In en, this message translates to:
  /// **'Fitness & wellbeing'**
  String get interestFitnessWellbeing;

  /// No description provided for @interestBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get interestBusiness;

  /// No description provided for @interestCultureFaith.
  ///
  /// In en, this message translates to:
  /// **'Culture & faith'**
  String get interestCultureFaith;

  /// No description provided for @interestNaturePets.
  ///
  /// In en, this message translates to:
  /// **'Nature & pets'**
  String get interestNaturePets;

  /// No description provided for @interestSocialCauses.
  ///
  /// In en, this message translates to:
  /// **'Social causes'**
  String get interestSocialCauses;

  /// No description provided for @occupationStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get occupationStudent;

  /// No description provided for @occupationDesigner.
  ///
  /// In en, this message translates to:
  /// **'Designer'**
  String get occupationDesigner;

  /// No description provided for @occupationEngineer.
  ///
  /// In en, this message translates to:
  /// **'Engineer'**
  String get occupationEngineer;

  /// No description provided for @occupationFounder.
  ///
  /// In en, this message translates to:
  /// **'Founder'**
  String get occupationFounder;

  /// No description provided for @occupationCreator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get occupationCreator;

  /// No description provided for @occupationHealthcare.
  ///
  /// In en, this message translates to:
  /// **'Healthcare'**
  String get occupationHealthcare;

  /// No description provided for @occupationTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get occupationTeacher;

  /// No description provided for @occupationFreelancer.
  ///
  /// In en, this message translates to:
  /// **'Freelancer'**
  String get occupationFreelancer;

  /// No description provided for @occupationArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get occupationArtist;

  /// No description provided for @occupationMarketing.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get occupationMarketing;

  /// No description provided for @occupationFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get occupationFinance;

  /// No description provided for @occupationHospitality.
  ///
  /// In en, this message translates to:
  /// **'Hospitality'**
  String get occupationHospitality;

  /// No description provided for @occupationOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get occupationOther;

  /// No description provided for @pause15Minutes.
  ///
  /// In en, this message translates to:
  /// **'15 min'**
  String get pause15Minutes;

  /// No description provided for @pauseOneHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get pauseOneHour;

  /// No description provided for @pauseFourHours.
  ///
  /// In en, this message translates to:
  /// **'4 hours'**
  String get pauseFourHours;

  /// No description provided for @pauseUntilTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Until tomorrow 6 AM'**
  String get pauseUntilTomorrow;

  /// No description provided for @pauseUntilManual.
  ///
  /// In en, this message translates to:
  /// **'Until I turn it on'**
  String get pauseUntilManual;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
