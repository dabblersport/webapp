import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @games_browse_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No public games yet'**
  String get games_browse_empty_title;

  /// No description provided for @games_browse_empty_desc.
  ///
  /// In en, this message translates to:
  /// **'Check back later.'**
  String get games_browse_empty_desc;

  /// No description provided for @games_browse_error.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load public games.'**
  String get games_browse_error;

  /// No description provided for @my_games_empty_title.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t joined any games yet'**
  String get my_games_empty_title;

  /// No description provided for @my_games_empty_desc.
  ///
  /// In en, this message translates to:
  /// **'Join a public game to see it here.'**
  String get my_games_empty_desc;

  /// No description provided for @error_generic.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get error_generic;

  /// No description provided for @bootstrap_error_title.
  ///
  /// In en, this message translates to:
  /// **'Dabbler couldn\'t start'**
  String get bootstrap_error_title;

  /// No description provided for @bootstrap_error_message.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while starting the app. Check your connection and open the app again.'**
  String get bootstrap_error_message;

  /// No description provided for @game_full.
  ///
  /// In en, this message translates to:
  /// **'Game is full'**
  String get game_full;

  /// No description provided for @game_waitlisted.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist'**
  String get game_waitlisted;

  /// No description provided for @pull_to_refresh.
  ///
  /// In en, this message translates to:
  /// **'Pull to refresh'**
  String get pull_to_refresh;

  /// No description provided for @rating_thanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your rating!'**
  String get rating_thanks;

  /// No description provided for @rating_submit_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t submit rating.'**
  String get rating_submit_error;

  /// No description provided for @venues_search_disabled_mvp.
  ///
  /// In en, this message translates to:
  /// **'Search is disabled in the MVP'**
  String get venues_search_disabled_mvp;

  /// No description provided for @tab_most_recent.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get tab_most_recent;

  /// No description provided for @tab_following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get tab_following;

  /// No description provided for @tab_nearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get tab_nearby;

  /// No description provided for @tab_active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get tab_active;

  /// No description provided for @tab_news.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get tab_news;

  /// No description provided for @feed_empty_no_posts.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get feed_empty_no_posts;

  /// No description provided for @feed_empty_no_posts_hint.
  ///
  /// In en, this message translates to:
  /// **'Share moments, dabs, and kick-ins with your community.'**
  String get feed_empty_no_posts_hint;

  /// KAN-960 Home Following tab empty state title; Following shows posts from followed people only.
  ///
  /// In en, this message translates to:
  /// **'No posts from people you follow yet'**
  String get feed_following_empty_title;

  /// KAN-955 Home Following tab empty state hint.
  ///
  /// In en, this message translates to:
  /// **'Follow players to see their posts here.'**
  String get feed_following_empty_hint;

  /// No description provided for @feed_could_not_load.
  ///
  /// In en, this message translates to:
  /// **'Could not load feed'**
  String get feed_could_not_load;

  /// No description provided for @feed_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get feed_retry;

  /// KAN-956 Subtle centred row at the end of a Home feed list once there are no more pages.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get feed_all_caught_up;

  /// No description provided for @news_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No news right now.'**
  String get news_empty_title;

  /// No description provided for @news_empty_hint.
  ///
  /// In en, this message translates to:
  /// **'Check back later for updates from the Dabbler team.'**
  String get news_empty_hint;

  /// No description provided for @news_hide_sheet_title.
  ///
  /// In en, this message translates to:
  /// **'Hide news from feed?'**
  String get news_hide_sheet_title;

  /// No description provided for @news_hide_sheet_body.
  ///
  /// In en, this message translates to:
  /// **'News cards will no longer appear in For you. You can still read all news in the News tab.'**
  String get news_hide_sheet_body;

  /// No description provided for @news_hide_confirm.
  ///
  /// In en, this message translates to:
  /// **'Hide news'**
  String get news_hide_confirm;

  /// No description provided for @news_hide_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get news_hide_cancel;

  /// No description provided for @news_hidden_snack.
  ///
  /// In en, this message translates to:
  /// **'News hidden from For you'**
  String get news_hidden_snack;

  /// No description provided for @news_resubscribed_snack.
  ///
  /// In en, this message translates to:
  /// **'News will now appear in For you'**
  String get news_resubscribed_snack;

  /// No description provided for @news_resubscribe_banner.
  ///
  /// In en, this message translates to:
  /// **'News is hidden from For you.'**
  String get news_resubscribe_banner;

  /// No description provided for @news_resubscribe_action.
  ///
  /// In en, this message translates to:
  /// **'Show again'**
  String get news_resubscribe_action;

  /// No description provided for @auth_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get auth_welcome_title;

  /// No description provided for @auth_welcome_subtitle.
  ///
  /// In en, this message translates to:
  /// **'We are stoked to have you join us. Create an account and start dabbing in local sports.'**
  String get auth_welcome_subtitle;

  /// No description provided for @auth_welcome_trust_heading.
  ///
  /// In en, this message translates to:
  /// **'Built for trust'**
  String get auth_welcome_trust_heading;

  /// No description provided for @auth_welcome_trust_verified.
  ///
  /// In en, this message translates to:
  /// **'Reviewed players, verified memberships and rated venues'**
  String get auth_welcome_trust_verified;

  /// No description provided for @auth_welcome_trust_personalised.
  ///
  /// In en, this message translates to:
  /// **'Connections and recommendations personalised to your sports'**
  String get auth_welcome_trust_personalised;

  /// No description provided for @auth_welcome_trust_privacy.
  ///
  /// In en, this message translates to:
  /// **'We do not sell your data — privacy-first by design'**
  String get auth_welcome_trust_privacy;

  /// No description provided for @auth_welcome_get_started.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get auth_welcome_get_started;

  /// No description provided for @auth_welcome_get_started_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Create an account or log in'**
  String get auth_welcome_get_started_subtitle;

  /// No description provided for @auth_welcome_btn_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get auth_welcome_btn_google;

  /// No description provided for @auth_welcome_btn_apple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get auth_welcome_btn_apple;

  /// No description provided for @auth_welcome_btn_email.
  ///
  /// In en, this message translates to:
  /// **'Continue with Email'**
  String get auth_welcome_btn_email;

  /// No description provided for @auth_welcome_btn_login.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get auth_welcome_btn_login;

  /// No description provided for @auth_welcome_google_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in with Google. Try again.'**
  String get auth_welcome_google_error;

  /// No description provided for @auth_welcome_country_picker_title.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get auth_welcome_country_picker_title;

  /// No description provided for @auth_welcome_language_picker_title.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get auth_welcome_language_picker_title;

  /// No description provided for @landing_quote1.
  ///
  /// In en, this message translates to:
  /// **'I promised myself I\'d play at least twice a week.'**
  String get landing_quote1;

  /// No description provided for @landing_quote2.
  ///
  /// In en, this message translates to:
  /// **'Between work and life finding a game feels harder than a 90-minute run.'**
  String get landing_quote2;

  /// No description provided for @landing_tagline.
  ///
  /// In en, this message translates to:
  /// **'Dabbler connects players, captains, and venues so you can stop searching and start playing'**
  String get landing_tagline;

  /// No description provided for @landing_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get landing_continue;

  /// No description provided for @landing_choose_language.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get landing_choose_language;

  /// No description provided for @auth_already_have_account.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get auth_already_have_account;

  /// No description provided for @auth_log_in.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get auth_log_in;

  /// No description provided for @auth_new_here.
  ///
  /// In en, this message translates to:
  /// **'New here?'**
  String get auth_new_here;

  /// No description provided for @auth_create_account.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get auth_create_account;

  /// No description provided for @auth_sheet_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get auth_sheet_done;

  /// No description provided for @auth_sheet_got_it.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get auth_sheet_got_it;

  /// No description provided for @auth_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get auth_back;

  /// No description provided for @landing_dc_tagline.
  ///
  /// In en, this message translates to:
  /// **'Dabbler connects players, organisers and venues, so you can stop searching and start playing.'**
  String get landing_dc_tagline;

  /// No description provided for @landing_dc_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get landing_dc_continue;

  /// No description provided for @landing_vignette_marcus_quote.
  ///
  /// In en, this message translates to:
  /// **'Half the group chat’s flaky. The other half changes their mind by Friday.'**
  String get landing_vignette_marcus_quote;

  /// No description provided for @landing_vignette_marcus_want.
  ///
  /// In en, this message translates to:
  /// **'I just want one place to organise a 5-a-side and stop chasing replies.'**
  String get landing_vignette_marcus_want;

  /// No description provided for @landing_vignette_aisha_quote.
  ///
  /// In en, this message translates to:
  /// **'New city, decent left foot, nobody to pass to.'**
  String get landing_vignette_aisha_quote;

  /// No description provided for @landing_vignette_aisha_want.
  ///
  /// In en, this message translates to:
  /// **'I want a game this week, not a group chat about a game.'**
  String get landing_vignette_aisha_want;

  /// No description provided for @landing_vignette_priya_quote.
  ///
  /// In en, this message translates to:
  /// **'I follow more padel than I’ve ever actually played.'**
  String get landing_vignette_priya_quote;

  /// No description provided for @landing_vignette_priya_want.
  ///
  /// In en, this message translates to:
  /// **'Show me who’s playing near me and I’ll find my way in.'**
  String get landing_vignette_priya_want;

  /// No description provided for @landing_vignette_sevens_quote.
  ///
  /// In en, this message translates to:
  /// **'Three pitches free at 9pm and nobody knows about it.'**
  String get landing_vignette_sevens_quote;

  /// No description provided for @landing_vignette_sevens_want.
  ///
  /// In en, this message translates to:
  /// **'Put my courts in front of players already looking for one.'**
  String get landing_vignette_sevens_want;

  /// No description provided for @auth_entry_title.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get you playing'**
  String get auth_entry_title;

  /// No description provided for @auth_entry_subtitle.
  ///
  /// In en, this message translates to:
  /// **'One account for games, squads and venues.'**
  String get auth_entry_subtitle;

  /// No description provided for @auth_entry_trust_verified.
  ///
  /// In en, this message translates to:
  /// **'Reviewed players, verified venues, rated games'**
  String get auth_entry_trust_verified;

  /// No description provided for @auth_entry_trust_personalised.
  ///
  /// In en, this message translates to:
  /// **'Games and people picked around your sports'**
  String get auth_entry_trust_personalised;

  /// No description provided for @auth_entry_trust_privacy.
  ///
  /// In en, this message translates to:
  /// **'We don’t sell your data. Privacy-first by design'**
  String get auth_entry_trust_privacy;

  /// No description provided for @auth_entry_continue_email.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get auth_entry_continue_email;

  /// No description provided for @auth_entry_continue_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get auth_entry_continue_google;

  /// No description provided for @auth_entry_continue_apple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get auth_entry_continue_apple;

  /// No description provided for @auth_legal_prefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to our '**
  String get auth_legal_prefix;

  /// No description provided for @auth_legal_terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get auth_legal_terms;

  /// No description provided for @auth_legal_and.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get auth_legal_and;

  /// No description provided for @auth_legal_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get auth_legal_privacy;

  /// No description provided for @auth_sheet_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get auth_sheet_language;

  /// No description provided for @auth_sheet_region.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get auth_sheet_region;

  /// No description provided for @auth_email_title.
  ///
  /// In en, this message translates to:
  /// **'What\'s your email?'**
  String get auth_email_title;

  /// No description provided for @auth_email_subtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a code. If you\'ve been here before, we\'ll pick up where you left off.'**
  String get auth_email_subtitle;

  /// No description provided for @auth_email_label.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get auth_email_label;

  /// No description provided for @auth_email_placeholder.
  ///
  /// In en, this message translates to:
  /// **'you@email.com'**
  String get auth_email_placeholder;

  /// No description provided for @auth_email_marketing.
  ///
  /// In en, this message translates to:
  /// **'Keep me posted on games and features near me'**
  String get auth_email_marketing;

  /// No description provided for @auth_email_send_code.
  ///
  /// In en, this message translates to:
  /// **'Send me a code'**
  String get auth_email_send_code;

  /// No description provided for @auth_email_invalid.
  ///
  /// In en, this message translates to:
  /// **'That does not look like an email address.'**
  String get auth_email_invalid;

  /// No description provided for @auth_login_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get auth_login_title;

  /// No description provided for @auth_login_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in your way — password, a one-time code, or a connected account.'**
  String get auth_login_subtitle;

  /// No description provided for @auth_login_password_label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get auth_login_password_label;

  /// No description provided for @auth_login_password_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get auth_login_password_placeholder;

  /// No description provided for @auth_login_button.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get auth_login_button;

  /// No description provided for @auth_login_email_code.
  ///
  /// In en, this message translates to:
  /// **'Email me a code instead'**
  String get auth_login_email_code;

  /// No description provided for @auth_login_password_wrong.
  ///
  /// In en, this message translates to:
  /// **'That password does not match. Try again, or email yourself a code.'**
  String get auth_login_password_wrong;

  /// No description provided for @auth_otp_title.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get auth_otp_title;

  /// No description provided for @auth_otp_subtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to your email.'**
  String get auth_otp_subtitle;

  /// No description provided for @auth_otp_change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get auth_otp_change;

  /// No description provided for @auth_otp_invalid.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Check the email and try again.'**
  String get auth_otp_invalid;

  /// No description provided for @auth_otp_expired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Send a new one.'**
  String get auth_otp_expired;

  /// No description provided for @auth_otp_resend.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get auth_otp_resend;

  /// No description provided for @auth_otp_resend_in.
  ///
  /// In en, this message translates to:
  /// **'Send a new code in {seconds}s'**
  String auth_otp_resend_in(int seconds);

  /// No description provided for @auth_otp_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get auth_otp_continue;

  /// No description provided for @auth_welcome_back_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}'**
  String auth_welcome_back_title(String name);

  /// No description provided for @auth_welcome_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get auth_welcome_continue;

  /// No description provided for @auth_welcome_list_title.
  ///
  /// In en, this message translates to:
  /// **'Don’t forget'**
  String get auth_welcome_list_title;

  /// No description provided for @persona_player_headline.
  ///
  /// In en, this message translates to:
  /// **'You’re in. Let’s play.'**
  String get persona_player_headline;

  /// No description provided for @persona_player_principle.
  ///
  /// In en, this message translates to:
  /// **'Show up, play fair, build your rep.'**
  String get persona_player_principle;

  /// No description provided for @persona_player_list_title.
  ///
  /// In en, this message translates to:
  /// **'Don’t forget'**
  String get persona_player_list_title;

  /// No description provided for @persona_player_item1.
  ///
  /// In en, this message translates to:
  /// **'Only confirm when you know you can play.'**
  String get persona_player_item1;

  /// No description provided for @persona_player_item2.
  ///
  /// In en, this message translates to:
  /// **'Respect the organiser’s rules and kickoff time.'**
  String get persona_player_item2;

  /// No description provided for @persona_player_item3.
  ///
  /// In en, this message translates to:
  /// **'Turning up is what builds your reputation.'**
  String get persona_player_item3;

  /// No description provided for @persona_player_cta.
  ///
  /// In en, this message translates to:
  /// **'Find my first game'**
  String get persona_player_cta;

  /// No description provided for @persona_label_contributor.
  ///
  /// In en, this message translates to:
  /// **'Contributor'**
  String get persona_label_contributor;

  /// No description provided for @persona_label_partner.
  ///
  /// In en, this message translates to:
  /// **'Partner'**
  String get persona_label_partner;

  /// No description provided for @persona_contributor_name.
  ///
  /// In en, this message translates to:
  /// **'Contributor'**
  String get persona_contributor_name;

  /// No description provided for @persona_contributor_headline.
  ///
  /// In en, this message translates to:
  /// **'You’re in. Let’s play.'**
  String get persona_contributor_headline;

  /// No description provided for @persona_contributor_principle.
  ///
  /// In en, this message translates to:
  /// **'Join a game this week, or start one of your own.'**
  String get persona_contributor_principle;

  /// No description provided for @persona_contributor_list_title.
  ///
  /// In en, this message translates to:
  /// **'Don’t forget'**
  String get persona_contributor_list_title;

  /// No description provided for @persona_contributor_item1.
  ///
  /// In en, this message translates to:
  /// **'Only confirm when you know you can play.'**
  String get persona_contributor_item1;

  /// No description provided for @persona_contributor_item2.
  ///
  /// In en, this message translates to:
  /// **'Respect the organiser’s rules and kickoff time.'**
  String get persona_contributor_item2;

  /// No description provided for @persona_contributor_item3.
  ///
  /// In en, this message translates to:
  /// **'When you organise, share details early and accurately.'**
  String get persona_contributor_item3;

  /// No description provided for @persona_contributor_cta.
  ///
  /// In en, this message translates to:
  /// **'Find my first game'**
  String get persona_contributor_cta;

  /// KAN-681 design Contributor welcome variant (connect), from Auth and Onboarding.dc.html INTENTIONS.
  ///
  /// In en, this message translates to:
  /// **'Your sports circle starts here.'**
  String get persona_contributor_connect_headline;

  /// No description provided for @persona_contributor_connect_principle.
  ///
  /// In en, this message translates to:
  /// **'Follow what you love, meet your people, join when it feels right.'**
  String get persona_contributor_connect_principle;

  /// No description provided for @persona_contributor_connect_list_title.
  ///
  /// In en, this message translates to:
  /// **'How this works'**
  String get persona_contributor_connect_list_title;

  /// No description provided for @persona_contributor_connect_item1.
  ///
  /// In en, this message translates to:
  /// **'Follow the sports and people you care about.'**
  String get persona_contributor_connect_item1;

  /// No description provided for @persona_contributor_connect_item2.
  ///
  /// In en, this message translates to:
  /// **'Join the conversation, then join the game.'**
  String get persona_contributor_connect_item2;

  /// No description provided for @persona_contributor_connect_item3.
  ///
  /// In en, this message translates to:
  /// **'Keep it friendly — everyone here is someone’s teammate.'**
  String get persona_contributor_connect_item3;

  /// No description provided for @persona_contributor_connect_cta.
  ///
  /// In en, this message translates to:
  /// **'Start exploring'**
  String get persona_contributor_connect_cta;

  /// KAN-681 design Contributor welcome variant (organise), from Auth and Onboarding.dc.html INTENTIONS.
  ///
  /// In en, this message translates to:
  /// **'Time to bring the game together.'**
  String get persona_contributor_organise_headline;

  /// No description provided for @persona_contributor_organise_principle.
  ///
  /// In en, this message translates to:
  /// **'Good games start with good organisation.'**
  String get persona_contributor_organise_principle;

  /// No description provided for @persona_contributor_organise_list_title.
  ///
  /// In en, this message translates to:
  /// **'What players expect'**
  String get persona_contributor_organise_list_title;

  /// No description provided for @persona_contributor_organise_item1.
  ///
  /// In en, this message translates to:
  /// **'Accurate details — venue, time, level, price.'**
  String get persona_contributor_organise_item1;

  /// No description provided for @persona_contributor_organise_item2.
  ///
  /// In en, this message translates to:
  /// **'Changes shared early, not at kickoff.'**
  String get persona_contributor_organise_item2;

  /// No description provided for @persona_contributor_organise_item3.
  ///
  /// In en, this message translates to:
  /// **'Attendance managed fairly, every time.'**
  String get persona_contributor_organise_item3;

  /// No description provided for @persona_contributor_organise_cta.
  ///
  /// In en, this message translates to:
  /// **'Create my first game'**
  String get persona_contributor_organise_cta;

  /// No description provided for @persona_organiser_headline.
  ///
  /// In en, this message translates to:
  /// **'Time to bring the game together.'**
  String get persona_organiser_headline;

  /// No description provided for @persona_organiser_principle.
  ///
  /// In en, this message translates to:
  /// **'Good games start with good organisation.'**
  String get persona_organiser_principle;

  /// No description provided for @persona_organiser_list_title.
  ///
  /// In en, this message translates to:
  /// **'What players expect'**
  String get persona_organiser_list_title;

  /// No description provided for @persona_organiser_item1.
  ///
  /// In en, this message translates to:
  /// **'Accurate details — venue, time, level, price.'**
  String get persona_organiser_item1;

  /// No description provided for @persona_organiser_item2.
  ///
  /// In en, this message translates to:
  /// **'Changes shared early, not at kickoff.'**
  String get persona_organiser_item2;

  /// No description provided for @persona_organiser_item3.
  ///
  /// In en, this message translates to:
  /// **'Attendance managed fairly, every time.'**
  String get persona_organiser_item3;

  /// No description provided for @persona_organiser_cta.
  ///
  /// In en, this message translates to:
  /// **'Create my first game'**
  String get persona_organiser_cta;

  /// No description provided for @persona_host_name.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get persona_host_name;

  /// No description provided for @persona_host_headline.
  ///
  /// In en, this message translates to:
  /// **'You’re ready to host and coach.'**
  String get persona_host_headline;

  /// No description provided for @persona_host_principle.
  ///
  /// In en, this message translates to:
  /// **'Great hosts and coaches keep people playing.'**
  String get persona_host_principle;

  /// No description provided for @persona_host_list_title.
  ///
  /// In en, this message translates to:
  /// **'What players expect'**
  String get persona_host_list_title;

  /// No description provided for @persona_host_item1.
  ///
  /// In en, this message translates to:
  /// **'Times and places that match reality.'**
  String get persona_host_item1;

  /// No description provided for @persona_host_item2.
  ///
  /// In en, this message translates to:
  /// **'Clear prices and details, kept up to date.'**
  String get persona_host_item2;

  /// No description provided for @persona_host_item3.
  ///
  /// In en, this message translates to:
  /// **'Games and classes that start as promised.'**
  String get persona_host_item3;

  /// No description provided for @persona_host_cta.
  ///
  /// In en, this message translates to:
  /// **'Host your first game or class'**
  String get persona_host_cta;

  /// No description provided for @persona_socialiser_name.
  ///
  /// In en, this message translates to:
  /// **'Socialiser'**
  String get persona_socialiser_name;

  /// No description provided for @persona_socialiser_headline.
  ///
  /// In en, this message translates to:
  /// **'Your sports circle starts here.'**
  String get persona_socialiser_headline;

  /// No description provided for @persona_socialiser_principle.
  ///
  /// In en, this message translates to:
  /// **'Follow what you love, meet your people, join when it feels right.'**
  String get persona_socialiser_principle;

  /// No description provided for @persona_socialiser_list_title.
  ///
  /// In en, this message translates to:
  /// **'How this works'**
  String get persona_socialiser_list_title;

  /// No description provided for @persona_socialiser_item1.
  ///
  /// In en, this message translates to:
  /// **'Follow the sports and people you actually care about.'**
  String get persona_socialiser_item1;

  /// No description provided for @persona_socialiser_item2.
  ///
  /// In en, this message translates to:
  /// **'Join the conversation before you join the game.'**
  String get persona_socialiser_item2;

  /// No description provided for @persona_socialiser_item3.
  ///
  /// In en, this message translates to:
  /// **'Keep it friendly — everyone here is someone’s teammate.'**
  String get persona_socialiser_item3;

  /// No description provided for @persona_socialiser_cta.
  ///
  /// In en, this message translates to:
  /// **'Start exploring'**
  String get persona_socialiser_cta;

  /// No description provided for @auth_or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get auth_or;

  /// No description provided for @email_input_title.
  ///
  /// In en, this message translates to:
  /// **'Authenticate'**
  String get email_input_title;

  /// No description provided for @email_input_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email to get started'**
  String get email_input_subtitle;

  /// No description provided for @email_input_label.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email_input_label;

  /// No description provided for @email_input_hint.
  ///
  /// In en, this message translates to:
  /// **'email@domain.com'**
  String get email_input_hint;

  /// No description provided for @email_input_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get email_input_continue;

  /// No description provided for @email_input_keep_in_loop.
  ///
  /// In en, this message translates to:
  /// **'Keep me in the loop with emails about updates & more'**
  String get email_input_keep_in_loop;

  /// No description provided for @email_input_already_account.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get email_input_already_account;

  /// No description provided for @email_input_btn_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get email_input_btn_google;

  /// No description provided for @email_input_btn_apple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get email_input_btn_apple;

  /// No description provided for @email_input_terms_prefix.
  ///
  /// In en, this message translates to:
  /// **'By clicking Continue, you are indicating that you have read and agree to the '**
  String get email_input_terms_prefix;

  /// No description provided for @email_input_terms_link.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get email_input_terms_link;

  /// No description provided for @email_input_terms_and.
  ///
  /// In en, this message translates to:
  /// **' & '**
  String get email_input_terms_and;

  /// No description provided for @email_input_privacy_link.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get email_input_privacy_link;

  /// No description provided for @email_input_validate_required.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get email_input_validate_required;

  /// No description provided for @email_input_validate_invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get email_input_validate_invalid;

  /// No description provided for @email_input_error_generic.
  ///
  /// In en, this message translates to:
  /// **'An error occurred. Please try again.'**
  String get email_input_error_generic;

  /// No description provided for @email_input_google_failed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed. Please try again.'**
  String get email_input_google_failed;

  /// No description provided for @email_password_title.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get email_password_title;

  /// No description provided for @email_password_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and password\nor login using OTP'**
  String get email_password_subtitle;

  /// No description provided for @email_password_forgot.
  ///
  /// In en, this message translates to:
  /// **'Forget password?'**
  String get email_password_forgot;

  /// No description provided for @email_password_send_otp.
  ///
  /// In en, this message translates to:
  /// **'Send email OTP'**
  String get email_password_send_otp;

  /// No description provided for @email_password_login_btn.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get email_password_login_btn;

  /// No description provided for @email_password_btn_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get email_password_btn_google;

  /// No description provided for @email_password_btn_apple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get email_password_btn_apple;

  /// No description provided for @email_password_hint_email.
  ///
  /// In en, this message translates to:
  /// **'email@domain.com'**
  String get email_password_hint_email;

  /// No description provided for @email_password_hint_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get email_password_hint_password;

  /// No description provided for @email_password_show_password.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get email_password_show_password;

  /// No description provided for @email_password_hide_password.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get email_password_hide_password;

  /// No description provided for @email_password_validate_email_required.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get email_password_validate_email_required;

  /// No description provided for @email_password_validate_email_invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get email_password_validate_email_invalid;

  /// No description provided for @email_password_validate_password_required.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get email_password_validate_password_required;

  /// No description provided for @email_password_error_invalid_creds.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password'**
  String get email_password_error_invalid_creds;

  /// No description provided for @email_password_error_login_failed.
  ///
  /// In en, this message translates to:
  /// **'Login failed.'**
  String get email_password_error_login_failed;

  /// No description provided for @email_password_error_otp_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send OTP. Please try again.'**
  String get email_password_error_otp_failed;

  /// No description provided for @email_password_google_failed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed.'**
  String get email_password_google_failed;

  /// No description provided for @email_password_validate_email_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get email_password_validate_email_hint;

  /// No description provided for @email_verify_appbar.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email'**
  String get email_verify_appbar;

  /// No description provided for @email_verify_title.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get email_verify_title;

  /// No description provided for @email_verify_body_with_email.
  ///
  /// In en, this message translates to:
  /// **'We\'ve sent a confirmation link to {email}.\n\nPlease confirm your email to finish setting up your account.'**
  String email_verify_body_with_email(String email);

  /// No description provided for @email_verify_body_no_email.
  ///
  /// In en, this message translates to:
  /// **'We\'ve sent a confirmation link to your email.\n\nPlease confirm your email to finish setting up your account.'**
  String get email_verify_body_no_email;

  /// No description provided for @email_verify_instruction.
  ///
  /// In en, this message translates to:
  /// **'After confirming your email, come back to the app and tap \"I\'ve confirmed my email\" to continue.'**
  String get email_verify_instruction;

  /// No description provided for @email_verify_confirmed_btn.
  ///
  /// In en, this message translates to:
  /// **'I\'ve confirmed my email'**
  String get email_verify_confirmed_btn;

  /// No description provided for @email_verify_resend_btn.
  ///
  /// In en, this message translates to:
  /// **'Resend confirmation email'**
  String get email_verify_resend_btn;

  /// No description provided for @email_verify_different_account.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get email_verify_different_account;

  /// No description provided for @email_verify_no_email_error.
  ///
  /// In en, this message translates to:
  /// **'No email found for the current user.'**
  String get email_verify_no_email_error;

  /// No description provided for @email_verify_spam_note.
  ///
  /// In en, this message translates to:
  /// **'If you don\'t see the email, please check your spam folder or request a new link from the sign-in screen.'**
  String get email_verify_spam_note;

  /// No description provided for @forgot_password_title.
  ///
  /// In en, this message translates to:
  /// **'Reset Your Password'**
  String get forgot_password_title;

  /// No description provided for @forgot_password_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we\'ll send you a link to reset your password.'**
  String get forgot_password_subtitle;

  /// No description provided for @forgot_password_email_hint.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get forgot_password_email_hint;

  /// No description provided for @forgot_password_send_btn.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get forgot_password_send_btn;

  /// No description provided for @forgot_password_sent_msg.
  ///
  /// In en, this message translates to:
  /// **'Reset link sent! Check your email inbox and spam folder for instructions to reset your password.'**
  String get forgot_password_sent_msg;

  /// No description provided for @forgot_password_back_to_signin.
  ///
  /// In en, this message translates to:
  /// **'Back to Sign In'**
  String get forgot_password_back_to_signin;

  /// No description provided for @forgot_password_validate_email.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get forgot_password_validate_email;

  /// No description provided for @otp_verify_title_email.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get otp_verify_title_email;

  /// No description provided for @otp_verify_title_phone.
  ///
  /// In en, this message translates to:
  /// **'Verify phone'**
  String get otp_verify_title_phone;

  /// No description provided for @otp_verify_subtitle_email.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6 digits we\'ve sent to your email'**
  String get otp_verify_subtitle_email;

  /// No description provided for @otp_verify_subtitle_phone.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6 digits we\'ve sent to your phone'**
  String get otp_verify_subtitle_phone;

  /// No description provided for @otp_verify_change_email.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get otp_verify_change_email;

  /// No description provided for @otp_verify_change_phone.
  ///
  /// In en, this message translates to:
  /// **'Change phone'**
  String get otp_verify_change_phone;

  /// No description provided for @otp_verify_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get otp_verify_continue;

  /// No description provided for @otp_verify_didnt_get.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get a code? '**
  String get otp_verify_didnt_get;

  /// No description provided for @otp_verify_resend_countdown.
  ///
  /// In en, this message translates to:
  /// **'Resend code ({seconds}s)'**
  String otp_verify_resend_countdown(int seconds);

  /// No description provided for @otp_verify_resend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otp_verify_resend;

  /// No description provided for @otp_verify_sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get otp_verify_sending;

  /// No description provided for @otp_verify_sent_email.
  ///
  /// In en, this message translates to:
  /// **'OTP sent successfully to your email'**
  String get otp_verify_sent_email;

  /// No description provided for @otp_verify_sent_phone.
  ///
  /// In en, this message translates to:
  /// **'OTP sent successfully to your phone'**
  String get otp_verify_sent_phone;

  /// No description provided for @reset_password_title.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get reset_password_title;

  /// No description provided for @reset_password_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new password for your account'**
  String get reset_password_subtitle;

  /// No description provided for @reset_password_new_label.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get reset_password_new_label;

  /// No description provided for @reset_password_confirm_label.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get reset_password_confirm_label;

  /// No description provided for @reset_password_update_btn.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get reset_password_update_btn;

  /// No description provided for @reset_password_validate_enter.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get reset_password_validate_enter;

  /// No description provided for @reset_password_validate_min.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get reset_password_validate_min;

  /// No description provided for @reset_password_validate_confirm.
  ///
  /// In en, this message translates to:
  /// **'Re-enter the password'**
  String get reset_password_validate_confirm;

  /// No description provided for @reset_password_validate_match.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get reset_password_validate_match;

  /// No description provided for @set_password_title.
  ///
  /// In en, this message translates to:
  /// **'Create Your Account'**
  String get set_password_title;

  /// No description provided for @set_password_email_prefix.
  ///
  /// In en, this message translates to:
  /// **'Email: {email}'**
  String set_password_email_prefix(String email);

  /// No description provided for @set_password_username_label.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get set_password_username_label;

  /// No description provided for @set_password_username_hint.
  ///
  /// In en, this message translates to:
  /// **'Choose a unique username'**
  String get set_password_username_hint;

  /// No description provided for @set_password_password_label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get set_password_password_label;

  /// No description provided for @set_password_password_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter a strong password'**
  String get set_password_password_hint;

  /// No description provided for @set_password_confirm_label.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get set_password_confirm_label;

  /// No description provided for @set_password_confirm_hint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter your password'**
  String get set_password_confirm_hint;

  /// No description provided for @set_password_create_btn.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get set_password_create_btn;

  /// No description provided for @set_password_creating_btn.
  ///
  /// In en, this message translates to:
  /// **'Creating account...'**
  String get set_password_creating_btn;

  /// No description provided for @set_password_wait_btn.
  ///
  /// In en, this message translates to:
  /// **'Wait {seconds} s'**
  String set_password_wait_btn(int seconds);

  /// No description provided for @set_password_validate_username_required.
  ///
  /// In en, this message translates to:
  /// **'Username is required'**
  String get set_password_validate_username_required;

  /// No description provided for @set_password_validate_username_min.
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters'**
  String get set_password_validate_username_min;

  /// No description provided for @set_password_validate_username_max.
  ///
  /// In en, this message translates to:
  /// **'Username must be 20 characters or less'**
  String get set_password_validate_username_max;

  /// No description provided for @set_password_validate_username_chars.
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers, and underscores allowed'**
  String get set_password_validate_username_chars;

  /// No description provided for @set_password_validate_username_taken.
  ///
  /// In en, this message translates to:
  /// **'Username is already taken'**
  String get set_password_validate_username_taken;

  /// No description provided for @set_password_validate_username_checking.
  ///
  /// In en, this message translates to:
  /// **'Error checking username'**
  String get set_password_validate_username_checking;

  /// No description provided for @set_password_validate_password_required.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get set_password_validate_password_required;

  /// No description provided for @set_password_validate_confirm_required.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get set_password_validate_confirm_required;

  /// No description provided for @set_password_validate_confirm_match.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get set_password_validate_confirm_match;

  /// No description provided for @set_password_wait_validation.
  ///
  /// In en, this message translates to:
  /// **'Please wait for username validation'**
  String get set_password_wait_validation;

  /// No description provided for @set_password_account_exists.
  ///
  /// In en, this message translates to:
  /// **'Account already exists. Please sign in with your password.'**
  String get set_password_account_exists;

  /// No description provided for @set_password_rate_limit.
  ///
  /// In en, this message translates to:
  /// **'Please wait a few seconds before trying again.'**
  String get set_password_rate_limit;

  /// No description provided for @create_info_title.
  ///
  /// In en, this message translates to:
  /// **'Tell us a bit about you'**
  String get create_info_title;

  /// No description provided for @create_info_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your age, you have to be 16+ to use dabbler'**
  String get create_info_subtitle;

  /// No description provided for @create_info_birth_date.
  ///
  /// In en, this message translates to:
  /// **'Birth Date'**
  String get create_info_birth_date;

  /// No description provided for @create_info_birth_date_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Select your birth date'**
  String get create_info_birth_date_placeholder;

  /// No description provided for @create_info_age_display.
  ///
  /// In en, this message translates to:
  /// **'{age} years old'**
  String create_info_age_display(int age);

  /// No description provided for @create_info_gender.
  ///
  /// In en, this message translates to:
  /// **'Gender (optional)'**
  String get create_info_gender;

  /// No description provided for @create_info_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get create_info_continue;

  /// No description provided for @create_info_error_fill_required.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all required fields correctly'**
  String get create_info_error_fill_required;

  /// No description provided for @create_info_error_select_birth.
  ///
  /// In en, this message translates to:
  /// **'Please select your birth date'**
  String get create_info_error_select_birth;

  /// No description provided for @create_info_error_min_age.
  ///
  /// In en, this message translates to:
  /// **'You must be at least 16 years old to register'**
  String get create_info_error_min_age;

  /// No description provided for @create_info_error_max_age.
  ///
  /// In en, this message translates to:
  /// **'Age must be between 16 and {max} years'**
  String create_info_error_max_age(int max);

  /// No description provided for @create_info_error_select_gender.
  ///
  /// In en, this message translates to:
  /// **'Please select your gender'**
  String get create_info_error_select_gender;

  /// No description provided for @set_username_title_onboarding.
  ///
  /// In en, this message translates to:
  /// **'Identify yourself'**
  String get set_username_title_onboarding;

  /// No description provided for @set_username_title_conversion.
  ///
  /// In en, this message translates to:
  /// **'Complete Your Conversion'**
  String get set_username_title_conversion;

  /// No description provided for @set_username_title_new_profile.
  ///
  /// In en, this message translates to:
  /// **'Complete Your New Profile'**
  String get set_username_title_new_profile;

  /// No description provided for @set_username_subtitle_onboarding.
  ///
  /// In en, this message translates to:
  /// **'Choose how others should call you and set a username'**
  String get set_username_subtitle_onboarding;

  /// No description provided for @set_username_subtitle_persona.
  ///
  /// In en, this message translates to:
  /// **'Choose a display name and username for your {persona} profile'**
  String set_username_subtitle_persona(String persona);

  /// No description provided for @set_username_display_name_label.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get set_username_display_name_label;

  /// No description provided for @set_username_display_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter your display name'**
  String get set_username_display_name_hint;

  /// No description provided for @set_username_username_label.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get set_username_username_label;

  /// No description provided for @set_username_username_hint.
  ///
  /// In en, this message translates to:
  /// **'Choose a unique username'**
  String get set_username_username_hint;

  /// No description provided for @set_username_suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get set_username_suggestions;

  /// No description provided for @set_username_btn_complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get set_username_btn_complete;

  /// No description provided for @set_username_btn_create_profile.
  ///
  /// In en, this message translates to:
  /// **'Create Profile'**
  String get set_username_btn_create_profile;

  /// No description provided for @set_username_btn_complete_conversion.
  ///
  /// In en, this message translates to:
  /// **'Complete Conversion'**
  String get set_username_btn_complete_conversion;

  /// No description provided for @set_username_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get set_username_back;

  /// No description provided for @set_username_converting_to.
  ///
  /// In en, this message translates to:
  /// **'Converting to {persona}'**
  String set_username_converting_to(String persona);

  /// No description provided for @set_username_adding_profile.
  ///
  /// In en, this message translates to:
  /// **'Adding {persona} profile'**
  String set_username_adding_profile(String persona);

  /// No description provided for @set_username_validate_display_required.
  ///
  /// In en, this message translates to:
  /// **'Display name is required'**
  String get set_username_validate_display_required;

  /// No description provided for @set_username_validate_display_min.
  ///
  /// In en, this message translates to:
  /// **'Display name must be at least 2 characters'**
  String get set_username_validate_display_min;

  /// No description provided for @set_username_validate_username_required.
  ///
  /// In en, this message translates to:
  /// **'Username is required'**
  String get set_username_validate_username_required;

  /// No description provided for @set_username_validate_username_min.
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters'**
  String get set_username_validate_username_min;

  /// No description provided for @set_username_validate_username_chars.
  ///
  /// In en, this message translates to:
  /// **'Only letters, numbers, and underscores'**
  String get set_username_validate_username_chars;

  /// No description provided for @set_username_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Username unavailable'**
  String get set_username_unavailable;

  /// No description provided for @set_username_check_error.
  ///
  /// In en, this message translates to:
  /// **'Error checking username'**
  String get set_username_check_error;

  /// No description provided for @set_username_missing_onboarding.
  ///
  /// In en, this message translates to:
  /// **'Missing onboarding data. Please start over.'**
  String get set_username_missing_onboarding;

  /// No description provided for @set_username_missing_steps.
  ///
  /// In en, this message translates to:
  /// **'Missing required information. Please complete all steps.'**
  String get set_username_missing_steps;

  /// No description provided for @set_username_session_expired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please verify your phone number again.'**
  String get set_username_session_expired;

  /// No description provided for @set_username_missing_persona_data.
  ///
  /// In en, this message translates to:
  /// **'Missing data. Please start over.'**
  String get set_username_missing_persona_data;

  /// No description provided for @intent_title.
  ///
  /// In en, this message translates to:
  /// **'What brings you here?'**
  String get intent_title;

  /// No description provided for @intent_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Help us tailor Dabbler'**
  String get intent_subtitle;

  /// No description provided for @intent_compete_title.
  ///
  /// In en, this message translates to:
  /// **'Compete'**
  String get intent_compete_title;

  /// No description provided for @intent_compete_desc.
  ///
  /// In en, this message translates to:
  /// **'Join games, track your level, play regularly'**
  String get intent_compete_desc;

  /// No description provided for @intent_organise_title.
  ///
  /// In en, this message translates to:
  /// **'Organise'**
  String get intent_organise_title;

  /// No description provided for @intent_organise_desc.
  ///
  /// In en, this message translates to:
  /// **'Create games, set rules, manage players'**
  String get intent_organise_desc;

  /// No description provided for @intent_host_title.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get intent_host_title;

  /// No description provided for @intent_host_desc.
  ///
  /// In en, this message translates to:
  /// **'Manage venues, availability, and bookings'**
  String get intent_host_desc;

  /// No description provided for @intent_socialise_title.
  ///
  /// In en, this message translates to:
  /// **'Socialise'**
  String get intent_socialise_title;

  /// No description provided for @intent_socialise_desc.
  ///
  /// In en, this message translates to:
  /// **'Follow sports, people, and communities'**
  String get intent_socialise_desc;

  /// No description provided for @intent_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get intent_continue;

  /// No description provided for @intent_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get intent_back;

  /// No description provided for @intent_select_role.
  ///
  /// In en, this message translates to:
  /// **'Please select your role'**
  String get intent_select_role;

  /// No description provided for @interests_title_player.
  ///
  /// In en, this message translates to:
  /// **'What do you regularly practice?'**
  String get interests_title_player;

  /// No description provided for @interests_title_organiser.
  ///
  /// In en, this message translates to:
  /// **'What do you intend to organise?'**
  String get interests_title_organiser;

  /// No description provided for @interests_title_host.
  ///
  /// In en, this message translates to:
  /// **'Which sports do you host?'**
  String get interests_title_host;

  /// No description provided for @interests_title_socialiser.
  ///
  /// In en, this message translates to:
  /// **'Which sports are you interested in?'**
  String get interests_title_socialiser;

  /// No description provided for @interests_title_default.
  ///
  /// In en, this message translates to:
  /// **'What do you regularly practice?'**
  String get interests_title_default;

  /// No description provided for @interests_subtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change and add more sports later'**
  String get interests_subtitle;

  /// No description provided for @interests_available_sports.
  ///
  /// In en, this message translates to:
  /// **'Available sports'**
  String get interests_available_sports;

  /// No description provided for @interests_selected_count_one.
  ///
  /// In en, this message translates to:
  /// **'{count} sport selected'**
  String interests_selected_count_one(int count);

  /// No description provided for @interests_selected_count_many.
  ///
  /// In en, this message translates to:
  /// **'{count} sports selected'**
  String interests_selected_count_many(int count);

  /// No description provided for @interests_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get interests_continue;

  /// No description provided for @interests_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get interests_back;

  /// No description provided for @interests_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get interests_cancel;

  /// No description provided for @interests_select_one.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one sport'**
  String get interests_select_one;

  /// No description provided for @interests_failed_load.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sports'**
  String get interests_failed_load;

  /// No description provided for @interests_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get interests_retry;

  /// No description provided for @primary_sport_title.
  ///
  /// In en, this message translates to:
  /// **'Choose your primary sport'**
  String get primary_sport_title;

  /// No description provided for @primary_sport_subtitle.
  ///
  /// In en, this message translates to:
  /// **'This sport will appear on your profile and be used by default.'**
  String get primary_sport_subtitle;

  /// No description provided for @primary_sport_helper.
  ///
  /// In en, this message translates to:
  /// **'You can change it later.'**
  String get primary_sport_helper;

  /// No description provided for @primary_sport_badge.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get primary_sport_badge;

  /// No description provided for @primary_sport_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get primary_sport_continue;

  /// No description provided for @primary_sport_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get primary_sport_back;

  /// No description provided for @primary_sport_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get primary_sport_cancel;

  /// No description provided for @primary_sport_select_error.
  ///
  /// In en, this message translates to:
  /// **'Please select your primary sport'**
  String get primary_sport_select_error;

  /// No description provided for @primary_sport_failed_load.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sports'**
  String get primary_sport_failed_load;

  /// No description provided for @primary_sport_no_sports.
  ///
  /// In en, this message translates to:
  /// **'No sports selected. Please go back.'**
  String get primary_sport_no_sports;

  /// No description provided for @onb_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onb_back;

  /// No description provided for @onb_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onb_continue;

  /// No description provided for @onb_step_label.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onb_step_label(int current, int total);

  /// No description provided for @onb_dob_title.
  ///
  /// In en, this message translates to:
  /// **'Tell us a bit about you'**
  String get onb_dob_title;

  /// No description provided for @onb_dob_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your age keeps games and communities age-appropriate. It stays off your profile.'**
  String get onb_dob_subtitle;

  /// No description provided for @onb_dob_label.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get onb_dob_label;

  /// No description provided for @onb_dob_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Select your date of birth'**
  String get onb_dob_placeholder;

  /// No description provided for @onb_dob_helper_min.
  ///
  /// In en, this message translates to:
  /// **'You need to be {min} or over to use Dabbler.'**
  String onb_dob_helper_min(int min);

  /// No description provided for @onb_dob_helper_ok.
  ///
  /// In en, this message translates to:
  /// **'Age {age}. You are all set.'**
  String onb_dob_helper_ok(int age);

  /// No description provided for @onb_dob_error_min.
  ///
  /// In en, this message translates to:
  /// **'You need to be {min} or over.'**
  String onb_dob_error_min(int min);

  /// No description provided for @onb_dob_error_max.
  ///
  /// In en, this message translates to:
  /// **'Age must be between {min} and {max}.'**
  String onb_dob_error_max(int min, int max);

  /// No description provided for @onb_gender_label.
  ///
  /// In en, this message translates to:
  /// **'Gender (optional)'**
  String get onb_gender_label;

  /// No description provided for @onb_gender_male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get onb_gender_male;

  /// No description provided for @onb_gender_female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get onb_gender_female;

  /// No description provided for @onb_dob_sheet_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get onb_dob_sheet_confirm;

  /// No description provided for @onb_dob_sheet_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get onb_dob_sheet_cancel;

  /// No description provided for @onb_day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get onb_day;

  /// No description provided for @onb_month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get onb_month;

  /// No description provided for @onb_year.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get onb_year;

  /// No description provided for @onb_month_1.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get onb_month_1;

  /// No description provided for @onb_month_2.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get onb_month_2;

  /// No description provided for @onb_month_3.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get onb_month_3;

  /// No description provided for @onb_month_4.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get onb_month_4;

  /// No description provided for @onb_month_5.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get onb_month_5;

  /// No description provided for @onb_month_6.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get onb_month_6;

  /// No description provided for @onb_month_7.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get onb_month_7;

  /// No description provided for @onb_month_8.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get onb_month_8;

  /// No description provided for @onb_month_9.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get onb_month_9;

  /// No description provided for @onb_month_10.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get onb_month_10;

  /// No description provided for @onb_month_11.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get onb_month_11;

  /// No description provided for @onb_month_12.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get onb_month_12;

  /// No description provided for @onb_persona_title.
  ///
  /// In en, this message translates to:
  /// **'Why are you here?'**
  String get onb_persona_title;

  /// No description provided for @onb_persona_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the one that fits best today. You can add another later.'**
  String get onb_persona_subtitle;

  /// No description provided for @onb_persona_footnote.
  ///
  /// In en, this message translates to:
  /// **'You can add another way to use Dabbler later in settings.'**
  String get onb_persona_footnote;

  /// No description provided for @onb_persona_socialiser_name.
  ///
  /// In en, this message translates to:
  /// **'Socialiser'**
  String get onb_persona_socialiser_name;

  /// No description provided for @onb_persona_socialiser_hook.
  ///
  /// In en, this message translates to:
  /// **'Find your people'**
  String get onb_persona_socialiser_hook;

  /// No description provided for @onb_persona_socialiser_body.
  ///
  /// In en, this message translates to:
  /// **'Follow sports, discover communities, and stay in the loop.'**
  String get onb_persona_socialiser_body;

  /// No description provided for @onb_sports_title_socialiser.
  ///
  /// In en, this message translates to:
  /// **'What are you into?'**
  String get onb_sports_title_socialiser;

  /// No description provided for @onb_sports_subtitle_socialiser.
  ///
  /// In en, this message translates to:
  /// **'Pick the sports you want to see more of.'**
  String get onb_sports_subtitle_socialiser;

  /// No description provided for @onb_primary_title_socialiser.
  ///
  /// In en, this message translates to:
  /// **'What is your favourite sport?'**
  String get onb_primary_title_socialiser;

  /// No description provided for @onb_primary_subtitle_socialiser.
  ///
  /// In en, this message translates to:
  /// **'We will show more communities, people and activity around it.'**
  String get onb_primary_subtitle_socialiser;

  /// No description provided for @onb_persona_player_name.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get onb_persona_player_name;

  /// No description provided for @onb_persona_player_hook.
  ///
  /// In en, this message translates to:
  /// **'Get in the game'**
  String get onb_persona_player_hook;

  /// No description provided for @onb_persona_player_body.
  ///
  /// In en, this message translates to:
  /// **'Join matches, build your level, and play more often.'**
  String get onb_persona_player_body;

  /// No description provided for @onb_sports_title_player.
  ///
  /// In en, this message translates to:
  /// **'What do you play?'**
  String get onb_sports_title_player;

  /// No description provided for @onb_sports_subtitle_player.
  ///
  /// In en, this message translates to:
  /// **'Pick the sports you’re into. You can change these anytime.'**
  String get onb_sports_subtitle_player;

  /// No description provided for @onb_primary_title_player.
  ///
  /// In en, this message translates to:
  /// **'What’s your go-to sport?'**
  String get onb_primary_title_player;

  /// No description provided for @onb_primary_subtitle_player.
  ///
  /// In en, this message translates to:
  /// **'We’ll make it your default and build your main sport profile around it.'**
  String get onb_primary_subtitle_player;

  /// No description provided for @onb_persona_organiser_name.
  ///
  /// In en, this message translates to:
  /// **'Organiser'**
  String get onb_persona_organiser_name;

  /// No description provided for @onb_persona_organiser_hook.
  ///
  /// In en, this message translates to:
  /// **'Bring the game together'**
  String get onb_persona_organiser_hook;

  /// No description provided for @onb_persona_organiser_body.
  ///
  /// In en, this message translates to:
  /// **'Create sessions, manage players, and keep everything organised.'**
  String get onb_persona_organiser_body;

  /// No description provided for @onb_sports_title_organiser.
  ///
  /// In en, this message translates to:
  /// **'What do you organise?'**
  String get onb_sports_title_organiser;

  /// No description provided for @onb_sports_subtitle_organiser.
  ///
  /// In en, this message translates to:
  /// **'Choose the sports you usually create games for.'**
  String get onb_sports_subtitle_organiser;

  /// No description provided for @onb_primary_title_organiser.
  ///
  /// In en, this message translates to:
  /// **'What do you organise most?'**
  String get onb_primary_title_organiser;

  /// No description provided for @onb_primary_subtitle_organiser.
  ///
  /// In en, this message translates to:
  /// **'We’ll use it as the default when you create games and events.'**
  String get onb_primary_subtitle_organiser;

  /// No description provided for @onb_persona_host_name.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get onb_persona_host_name;

  /// No description provided for @onb_persona_host_hook.
  ///
  /// In en, this message translates to:
  /// **'Fill your venue'**
  String get onb_persona_host_hook;

  /// No description provided for @onb_persona_host_body.
  ///
  /// In en, this message translates to:
  /// **'Show your spaces, reach players, and manage bookings.'**
  String get onb_persona_host_body;

  /// No description provided for @onb_sports_title_host.
  ///
  /// In en, this message translates to:
  /// **'What can people play at your venue?'**
  String get onb_sports_title_host;

  /// No description provided for @onb_sports_subtitle_host.
  ///
  /// In en, this message translates to:
  /// **'Select the sports your spaces can host.'**
  String get onb_sports_subtitle_host;

  /// No description provided for @onb_primary_title_host.
  ///
  /// In en, this message translates to:
  /// **'What’s your venue known for?'**
  String get onb_primary_title_host;

  /// No description provided for @onb_primary_subtitle_host.
  ///
  /// In en, this message translates to:
  /// **'We’ll make it the primary sport on your venue profile.'**
  String get onb_primary_subtitle_host;

  /// No description provided for @onb_sports_title_contributor.
  ///
  /// In en, this message translates to:
  /// **'What sports are you into?'**
  String get onb_sports_title_contributor;

  /// No description provided for @onb_sports_subtitle_contributor.
  ///
  /// In en, this message translates to:
  /// **'Pick the sports you follow, play or organise. You can change these anytime.'**
  String get onb_sports_subtitle_contributor;

  /// No description provided for @onb_primary_title_contributor.
  ///
  /// In en, this message translates to:
  /// **'What’s your main sport?'**
  String get onb_primary_title_contributor;

  /// No description provided for @onb_primary_subtitle_contributor.
  ///
  /// In en, this message translates to:
  /// **'We’ll put it first across your feed, games and profile.'**
  String get onb_primary_subtitle_contributor;

  /// No description provided for @onb_sports_search.
  ///
  /// In en, this message translates to:
  /// **'Search sports'**
  String get onb_sports_search;

  /// No description provided for @onb_sports_none.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that. Try another name.'**
  String get onb_sports_none;

  /// No description provided for @onb_sports_count_zero.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one to continue.'**
  String get onb_sports_count_zero;

  /// No description provided for @onb_sports_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sport selected} other{{count} sports selected}}'**
  String onb_sports_count(int count);

  /// No description provided for @onb_primary_more.
  ///
  /// In en, this message translates to:
  /// **'Add more sports'**
  String get onb_primary_more;

  /// No description provided for @onb_identity_title.
  ///
  /// In en, this message translates to:
  /// **'What should people call you?'**
  String get onb_identity_title;

  /// No description provided for @onb_identity_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Set the name and username people will see around Dabbler.'**
  String get onb_identity_subtitle;

  /// No description provided for @onb_display_name_label.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get onb_display_name_label;

  /// No description provided for @onb_display_name_helper.
  ///
  /// In en, this message translates to:
  /// **'This is the name people see around Dabbler.'**
  String get onb_display_name_helper;

  /// No description provided for @onb_suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get onb_suggestions;

  /// No description provided for @onb_username_label.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get onb_username_label;

  /// No description provided for @onb_username_placeholder.
  ///
  /// In en, this message translates to:
  /// **'@yourname'**
  String get onb_username_placeholder;

  /// No description provided for @onb_username_helper.
  ///
  /// In en, this message translates to:
  /// **'Letters, numbers and underscores.'**
  String get onb_username_helper;

  /// No description provided for @onb_username_short.
  ///
  /// In en, this message translates to:
  /// **'A username needs at least 3 characters.'**
  String get onb_username_short;

  /// No description provided for @onb_username_invalid.
  ///
  /// In en, this message translates to:
  /// **'Letters, numbers and underscores only.'**
  String get onb_username_invalid;

  /// No description provided for @onb_username_checking.
  ///
  /// In en, this message translates to:
  /// **'Checking availability…'**
  String get onb_username_checking;

  /// No description provided for @onb_username_taken.
  ///
  /// In en, this message translates to:
  /// **'That one is taken. Try another.'**
  String get onb_username_taken;

  /// No description provided for @onb_username_available.
  ///
  /// In en, this message translates to:
  /// **'Available — this one is yours.'**
  String get onb_username_available;

  /// No description provided for @onb_username_check_error.
  ///
  /// In en, this message translates to:
  /// **'We could not check that username. Try again.'**
  String get onb_username_check_error;

  /// No description provided for @onb_create_account.
  ///
  /// In en, this message translates to:
  /// **'Create my account'**
  String get onb_create_account;

  /// No description provided for @onb_setup_title.
  ///
  /// In en, this message translates to:
  /// **'Setting up your account'**
  String get onb_setup_title;

  /// No description provided for @onb_setup_subtitle.
  ///
  /// In en, this message translates to:
  /// **'This only takes a moment.'**
  String get onb_setup_subtitle;

  /// No description provided for @onb_setup_stage_profile.
  ///
  /// In en, this message translates to:
  /// **'Creating your profile'**
  String get onb_setup_stage_profile;

  /// No description provided for @onb_setup_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Setup did not finish'**
  String get onb_setup_failed_title;

  /// No description provided for @primary_sport_adding.
  ///
  /// In en, this message translates to:
  /// **'Adding {label} Profile'**
  String primary_sport_adding(String label);

  /// No description provided for @identity_verify_title.
  ///
  /// In en, this message translates to:
  /// **'Identity verification'**
  String get identity_verify_title;

  /// No description provided for @identity_verify_email_label.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get identity_verify_email_label;

  /// No description provided for @identity_verify_email_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address'**
  String get identity_verify_email_hint;

  /// No description provided for @identity_verify_continue_sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get identity_verify_continue_sending;

  /// No description provided for @identity_verify_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get identity_verify_continue;

  /// No description provided for @identity_verify_or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get identity_verify_or;

  /// No description provided for @identity_verify_google_btn.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get identity_verify_google_btn;

  /// No description provided for @identity_verify_terms_prefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get identity_verify_terms_prefix;

  /// No description provided for @identity_verify_terms_link.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get identity_verify_terms_link;

  /// No description provided for @identity_verify_terms_and.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get identity_verify_terms_and;

  /// No description provided for @identity_verify_privacy_link.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get identity_verify_privacy_link;

  /// No description provided for @identity_verify_otp_sent_email.
  ///
  /// In en, this message translates to:
  /// **'OTP sent! Please check your email.'**
  String get identity_verify_otp_sent_email;

  /// No description provided for @identity_verify_otp_sent_phone.
  ///
  /// In en, this message translates to:
  /// **'OTP sent! Please check your phone.'**
  String get identity_verify_otp_sent_phone;

  /// No description provided for @identity_verify_phone_disabled.
  ///
  /// In en, this message translates to:
  /// **'Phone authentication is not available yet. Please use email to continue.'**
  String get identity_verify_phone_disabled;

  /// No description provided for @identity_verify_error_generic.
  ///
  /// In en, this message translates to:
  /// **'Failed to send OTP. Please try again.'**
  String get identity_verify_error_generic;

  /// No description provided for @identity_verify_use_email.
  ///
  /// In en, this message translates to:
  /// **'Please use your email address'**
  String get identity_verify_use_email;

  /// No description provided for @identity_verify_required.
  ///
  /// In en, this message translates to:
  /// **'Email or phone number is required'**
  String get identity_verify_required;

  /// No description provided for @identity_verify_google_failed.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in failed. Please try again.'**
  String get identity_verify_google_failed;

  /// No description provided for @welcome_screen_title_first_time.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Dabbler 😉'**
  String get welcome_screen_title_first_time;

  /// No description provided for @welcome_screen_title_returning.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back! 👋'**
  String get welcome_screen_title_returning;

  /// No description provided for @welcome_screen_title_conversion.
  ///
  /// In en, this message translates to:
  /// **'Conversion Complete! 🎉'**
  String get welcome_screen_title_conversion;

  /// No description provided for @welcome_screen_dont_forget.
  ///
  /// In en, this message translates to:
  /// **'Don\'t forget'**
  String get welcome_screen_dont_forget;

  /// No description provided for @welcome_screen_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get welcome_screen_continue;

  /// No description provided for @welcome_screen_chip_player.
  ///
  /// In en, this message translates to:
  /// **'Sports player'**
  String get welcome_screen_chip_player;

  /// No description provided for @welcome_screen_chip_organiser.
  ///
  /// In en, this message translates to:
  /// **'Games organiser'**
  String get welcome_screen_chip_organiser;

  /// No description provided for @welcome_screen_chip_host.
  ///
  /// In en, this message translates to:
  /// **'Venue host'**
  String get welcome_screen_chip_host;

  /// No description provided for @welcome_screen_chip_socialiser.
  ///
  /// In en, this message translates to:
  /// **'Sports socialiser'**
  String get welcome_screen_chip_socialiser;

  /// No description provided for @welcome_screen_player_guidance.
  ///
  /// In en, this message translates to:
  /// **'Join games that match your level, respect the rules set by the organiser, and confirm only when you\'re ready to play.'**
  String get welcome_screen_player_guidance;

  /// No description provided for @welcome_screen_player_philosophy.
  ///
  /// In en, this message translates to:
  /// **'Your reliability builds your reputation.'**
  String get welcome_screen_player_philosophy;

  /// No description provided for @welcome_screen_player_reminder.
  ///
  /// In en, this message translates to:
  /// **'Confirm only when you\'re sure you can play.\nRespect the rules, timing, and other players.'**
  String get welcome_screen_player_reminder;

  /// No description provided for @welcome_screen_player_emphasis.
  ///
  /// In en, this message translates to:
  /// **'Confirm only when you\'re ready to play'**
  String get welcome_screen_player_emphasis;

  /// No description provided for @welcome_screen_organiser_guidance.
  ///
  /// In en, this message translates to:
  /// **'Create games with clear rules, fair skill levels, and realistic timings.'**
  String get welcome_screen_organiser_guidance;

  /// No description provided for @welcome_screen_organiser_philosophy.
  ///
  /// In en, this message translates to:
  /// **'You set the tone — great games start with great organisation.'**
  String get welcome_screen_organiser_philosophy;

  /// No description provided for @welcome_screen_organiser_reminder.
  ///
  /// In en, this message translates to:
  /// **'Set clear rules and realistic timings.\nCommunicate changes early and clearly.'**
  String get welcome_screen_organiser_reminder;

  /// No description provided for @welcome_screen_organiser_emphasis.
  ///
  /// In en, this message translates to:
  /// **'Continue only when you\'re ready!'**
  String get welcome_screen_organiser_emphasis;

  /// No description provided for @welcome_screen_host_guidance.
  ///
  /// In en, this message translates to:
  /// **'Help players feel welcome by keeping information accurate and spaces ready.'**
  String get welcome_screen_host_guidance;

  /// No description provided for @welcome_screen_host_philosophy.
  ///
  /// In en, this message translates to:
  /// **'Clear availability and smooth coordination make everyone\'s experience better.'**
  String get welcome_screen_host_philosophy;

  /// No description provided for @welcome_screen_host_reminder.
  ///
  /// In en, this message translates to:
  /// **'Keep availability and details accurate.\nUpdate information as soon as things change.'**
  String get welcome_screen_host_reminder;

  /// No description provided for @welcome_screen_host_emphasis.
  ///
  /// In en, this message translates to:
  /// **'Continue only when you\'re ready!'**
  String get welcome_screen_host_emphasis;

  /// No description provided for @welcome_screen_socialiser_guidance.
  ///
  /// In en, this message translates to:
  /// **'Connect with players, spark conversations, and help games feel more human.'**
  String get welcome_screen_socialiser_guidance;

  /// No description provided for @welcome_screen_socialiser_philosophy.
  ///
  /// In en, this message translates to:
  /// **'Your presence shapes the community — friendly, inclusive, and respectful.'**
  String get welcome_screen_socialiser_philosophy;

  /// No description provided for @welcome_screen_socialiser_reminder.
  ///
  /// In en, this message translates to:
  /// **'Be respectful and inclusive.\nAdd value without disrupting the game.'**
  String get welcome_screen_socialiser_reminder;

  /// No description provided for @welcome_screen_socialiser_emphasis.
  ///
  /// In en, this message translates to:
  /// **'Continue only when you\'re ready!'**
  String get welcome_screen_socialiser_emphasis;

  /// No description provided for @onboarding_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Setting up your account'**
  String get onboarding_welcome_title;

  /// No description provided for @onboarding_welcome_subtitle.
  ///
  /// In en, this message translates to:
  /// **'This only takes a moment…'**
  String get onboarding_welcome_subtitle;

  /// No description provided for @onboarding_welcome_step_profile.
  ///
  /// In en, this message translates to:
  /// **'Creating your profile'**
  String get onboarding_welcome_step_profile;

  /// No description provided for @social_onboarding_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Social'**
  String get social_onboarding_welcome_title;

  /// No description provided for @social_onboarding_welcome_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Connect with fellow players, share your game experiences, and build your sports community.'**
  String get social_onboarding_welcome_subtitle;

  /// No description provided for @social_onboarding_welcome_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get social_onboarding_welcome_skip;

  /// No description provided for @social_onboarding_welcome_get_started.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get social_onboarding_welcome_get_started;

  /// No description provided for @social_onboarding_welcome_find_friends_title.
  ///
  /// In en, this message translates to:
  /// **'Find Friends'**
  String get social_onboarding_welcome_find_friends_title;

  /// No description provided for @social_onboarding_welcome_find_friends_desc.
  ///
  /// In en, this message translates to:
  /// **'Connect with players in your area'**
  String get social_onboarding_welcome_find_friends_desc;

  /// No description provided for @social_onboarding_welcome_chat_title.
  ///
  /// In en, this message translates to:
  /// **'Chat & Share'**
  String get social_onboarding_welcome_chat_title;

  /// No description provided for @social_onboarding_welcome_chat_desc.
  ///
  /// In en, this message translates to:
  /// **'Message friends and share game moments'**
  String get social_onboarding_welcome_chat_desc;

  /// No description provided for @social_onboarding_welcome_game_title.
  ///
  /// In en, this message translates to:
  /// **'Game Together'**
  String get social_onboarding_welcome_game_title;

  /// No description provided for @social_onboarding_welcome_game_desc.
  ///
  /// In en, this message translates to:
  /// **'Discover and join games with your network'**
  String get social_onboarding_welcome_game_desc;

  /// No description provided for @social_onboarding_friends_appbar.
  ///
  /// In en, this message translates to:
  /// **'Find Friends'**
  String get social_onboarding_friends_appbar;

  /// No description provided for @social_onboarding_friends_title.
  ///
  /// In en, this message translates to:
  /// **'Find Your Sports Community'**
  String get social_onboarding_friends_title;

  /// No description provided for @social_onboarding_friends_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Connect with friends to share game experiences and discover new opportunities.'**
  String get social_onboarding_friends_subtitle;

  /// No description provided for @social_onboarding_friends_sync_btn.
  ///
  /// In en, this message translates to:
  /// **'Sync Contacts'**
  String get social_onboarding_friends_sync_btn;

  /// No description provided for @social_onboarding_friends_syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get social_onboarding_friends_syncing;

  /// No description provided for @social_onboarding_friends_or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get social_onboarding_friends_or;

  /// No description provided for @social_onboarding_friends_suggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested for You'**
  String get social_onboarding_friends_suggested;

  /// No description provided for @social_onboarding_friends_selected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String social_onboarding_friends_selected(int count);

  /// No description provided for @social_onboarding_friends_mutual_one.
  ///
  /// In en, this message translates to:
  /// **'{count} mutual friend'**
  String social_onboarding_friends_mutual_one(int count);

  /// No description provided for @social_onboarding_friends_mutual_many.
  ///
  /// In en, this message translates to:
  /// **'{count} mutual friends'**
  String social_onboarding_friends_mutual_many(int count);

  /// No description provided for @social_onboarding_friends_add_btn.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get social_onboarding_friends_add_btn;

  /// No description provided for @social_onboarding_friends_added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get social_onboarding_friends_added;

  /// No description provided for @social_onboarding_friends_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get social_onboarding_friends_skip;

  /// No description provided for @social_onboarding_friends_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get social_onboarding_friends_continue;

  /// No description provided for @social_onboarding_friends_send_requests.
  ///
  /// In en, this message translates to:
  /// **'Send {count} Requests & Continue'**
  String social_onboarding_friends_send_requests(int count);

  /// No description provided for @social_onboarding_friends_send_request.
  ///
  /// In en, this message translates to:
  /// **'Send Request & Continue'**
  String get social_onboarding_friends_send_request;

  /// No description provided for @social_onboarding_friends_synced.
  ///
  /// In en, this message translates to:
  /// **'Contacts synced successfully!'**
  String get social_onboarding_friends_synced;

  /// No description provided for @social_onboarding_friends_sync_error.
  ///
  /// In en, this message translates to:
  /// **'Error accessing contacts. Please try again.'**
  String get social_onboarding_friends_sync_error;

  /// No description provided for @social_onboarding_friends_sent.
  ///
  /// In en, this message translates to:
  /// **'Friend requests sent to {count} people!'**
  String social_onboarding_friends_sent(int count);

  /// No description provided for @social_onboarding_notif_appbar.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get social_onboarding_notif_appbar;

  /// No description provided for @social_onboarding_notif_title.
  ///
  /// In en, this message translates to:
  /// **'Notifications Paused'**
  String get social_onboarding_notif_title;

  /// No description provided for @social_onboarding_notif_body.
  ///
  /// In en, this message translates to:
  /// **'We\'re rebuilding notification preferences. You can finish onboarding now and we\'ll add configuration options in a future update.'**
  String get social_onboarding_notif_body;

  /// No description provided for @social_onboarding_notif_finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get social_onboarding_notif_finish;

  /// No description provided for @social_onboarding_privacy_appbar.
  ///
  /// In en, this message translates to:
  /// **'Privacy Settings'**
  String get social_onboarding_privacy_appbar;

  /// No description provided for @social_onboarding_privacy_title.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Safety'**
  String get social_onboarding_privacy_title;

  /// No description provided for @social_onboarding_privacy_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Control who can see your profile and interact with you. You can always change these settings later.'**
  String get social_onboarding_privacy_subtitle;

  /// No description provided for @social_onboarding_privacy_step.
  ///
  /// In en, this message translates to:
  /// **'3 of 4'**
  String get social_onboarding_privacy_step;

  /// No description provided for @social_onboarding_privacy_profile_visible_title.
  ///
  /// In en, this message translates to:
  /// **'Profile Visible to Friends'**
  String get social_onboarding_privacy_profile_visible_title;

  /// No description provided for @social_onboarding_privacy_profile_visible_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile is visible to your friends'**
  String get social_onboarding_privacy_profile_visible_subtitle;

  /// No description provided for @social_onboarding_privacy_posts_public_title.
  ///
  /// In en, this message translates to:
  /// **'Posts Visible to Public'**
  String get social_onboarding_privacy_posts_public_title;

  /// No description provided for @social_onboarding_privacy_posts_public_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Anyone can see your posts'**
  String get social_onboarding_privacy_posts_public_subtitle;

  /// No description provided for @social_onboarding_privacy_allow_requests_title.
  ///
  /// In en, this message translates to:
  /// **'Allow Friend Requests'**
  String get social_onboarding_privacy_allow_requests_title;

  /// No description provided for @social_onboarding_privacy_allow_requests_subtitle.
  ///
  /// In en, this message translates to:
  /// **'People can send you friend requests'**
  String get social_onboarding_privacy_allow_requests_subtitle;

  /// No description provided for @social_onboarding_privacy_allow_messages_title.
  ///
  /// In en, this message translates to:
  /// **'Allow Message Requests'**
  String get social_onboarding_privacy_allow_messages_title;

  /// No description provided for @social_onboarding_privacy_allow_messages_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Non-friends can send you messages'**
  String get social_onboarding_privacy_allow_messages_subtitle;

  /// No description provided for @social_onboarding_privacy_online_status_title.
  ///
  /// In en, this message translates to:
  /// **'Show Online Status'**
  String get social_onboarding_privacy_online_status_title;

  /// No description provided for @social_onboarding_privacy_online_status_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Friends can see when you\'re online'**
  String get social_onboarding_privacy_online_status_subtitle;

  /// No description provided for @social_onboarding_privacy_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get social_onboarding_privacy_back;

  /// No description provided for @social_onboarding_privacy_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get social_onboarding_privacy_continue;

  /// No description provided for @social_onboarding_complete_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Social!'**
  String get social_onboarding_complete_title;

  /// No description provided for @social_onboarding_complete_subtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set up! Start connecting with friends, sharing your game experiences, and discovering new players in your area.'**
  String get social_onboarding_complete_subtitle;

  /// No description provided for @social_onboarding_complete_connect_title.
  ///
  /// In en, this message translates to:
  /// **'Connect with Players'**
  String get social_onboarding_complete_connect_title;

  /// No description provided for @social_onboarding_complete_connect_desc.
  ///
  /// In en, this message translates to:
  /// **'Find and add friends who love the same sports'**
  String get social_onboarding_complete_connect_desc;

  /// No description provided for @social_onboarding_complete_share_title.
  ///
  /// In en, this message translates to:
  /// **'Share Your Journey'**
  String get social_onboarding_complete_share_title;

  /// No description provided for @social_onboarding_complete_share_desc.
  ///
  /// In en, this message translates to:
  /// **'Post updates, photos, and celebrate your wins'**
  String get social_onboarding_complete_share_desc;

  /// No description provided for @social_onboarding_complete_discover_title.
  ///
  /// In en, this message translates to:
  /// **'Discover Games'**
  String get social_onboarding_complete_discover_title;

  /// No description provided for @social_onboarding_complete_discover_desc.
  ///
  /// In en, this message translates to:
  /// **'See what games your friends are playing'**
  String get social_onboarding_complete_discover_desc;

  /// No description provided for @social_onboarding_complete_explore_btn.
  ///
  /// In en, this message translates to:
  /// **'Explore Social'**
  String get social_onboarding_complete_explore_btn;

  /// No description provided for @social_onboarding_complete_home_btn.
  ///
  /// In en, this message translates to:
  /// **'Go to Home'**
  String get social_onboarding_complete_home_btn;

  /// No description provided for @social_onboarding_complete_later.
  ///
  /// In en, this message translates to:
  /// **'I\'ll explore later'**
  String get social_onboarding_complete_later;

  /// No description provided for @language_select_title.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get language_select_title;

  /// No description provided for @language_select_saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get language_select_saving;

  /// No description provided for @register_title.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register_title;

  /// No description provided for @register_btn.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register_btn;

  /// No description provided for @post_card_author_anonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get post_card_author_anonymous;

  /// No description provided for @post_card_user_fallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get post_card_user_fallback;

  /// No description provided for @post_card_near_you.
  ///
  /// In en, this message translates to:
  /// **'Near you'**
  String get post_card_near_you;

  /// No description provided for @post_card_edited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get post_card_edited;

  /// No description provided for @post_card_menu_repost.
  ///
  /// In en, this message translates to:
  /// **'Repost'**
  String get post_card_menu_repost;

  /// No description provided for @post_card_menu_quote_repost.
  ///
  /// In en, this message translates to:
  /// **'Quote Repost'**
  String get post_card_menu_quote_repost;

  /// No description provided for @post_card_kind_moment.
  ///
  /// In en, this message translates to:
  /// **'Moment'**
  String get post_card_kind_moment;

  /// No description provided for @post_card_kind_dab.
  ///
  /// In en, this message translates to:
  /// **'Dab'**
  String get post_card_kind_dab;

  /// No description provided for @post_card_kind_kick_in.
  ///
  /// In en, this message translates to:
  /// **'Kick-in'**
  String get post_card_kind_kick_in;

  /// No description provided for @post_card_kind_game.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get post_card_kind_game;

  /// No description provided for @post_card_kind_achievement.
  ///
  /// In en, this message translates to:
  /// **'Achievement'**
  String get post_card_kind_achievement;

  /// No description provided for @post_card_kind_venue.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get post_card_kind_venue;

  /// No description provided for @post_card_kind_admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get post_card_kind_admin;

  /// No description provided for @post_card_kind_system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get post_card_kind_system;

  /// No description provided for @post_card_kind_repost.
  ///
  /// In en, this message translates to:
  /// **'Repost'**
  String get post_card_kind_repost;

  /// No description provided for @post_card_expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get post_card_expired;

  /// No description provided for @post_card_expires_in_days.
  ///
  /// In en, this message translates to:
  /// **'Expires in {n}d'**
  String post_card_expires_in_days(int n);

  /// No description provided for @post_card_expires_in_hours.
  ///
  /// In en, this message translates to:
  /// **'Expires in {n}h'**
  String post_card_expires_in_hours(int n);

  /// No description provided for @post_card_expires_in_minutes.
  ///
  /// In en, this message translates to:
  /// **'Expires in {n}m'**
  String post_card_expires_in_minutes(int n);

  /// No description provided for @post_card_expiring_soon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get post_card_expiring_soon;

  /// No description provided for @repost_card_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Original post is no longer available.'**
  String get repost_card_unavailable;

  /// No description provided for @post_type_original.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get post_type_original;

  /// No description provided for @post_type_news.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get post_type_news;

  /// No description provided for @post_type_announcement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get post_type_announcement;

  /// No description provided for @post_type_alert.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get post_type_alert;

  /// No description provided for @post_type_highlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get post_type_highlight;

  /// No description provided for @post_type_general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get post_type_general;

  /// No description provided for @post_type_feature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get post_type_feature;

  /// No description provided for @post_card_my_story.
  ///
  /// In en, this message translates to:
  /// **'My Story'**
  String get post_card_my_story;

  /// No description provided for @post_card_kick_in_label.
  ///
  /// In en, this message translates to:
  /// **'Kick-In'**
  String get post_card_kick_in_label;

  /// No description provided for @post_card_allocated.
  ///
  /// In en, this message translates to:
  /// **'Allocated'**
  String get post_card_allocated;

  /// No description provided for @nav_feeds.
  ///
  /// In en, this message translates to:
  /// **'Feeds'**
  String get nav_feeds;

  /// No description provided for @nav_community.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get nav_community;

  /// No description provided for @nav_venues.
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get nav_venues;

  /// No description provided for @nav_games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get nav_games;

  /// No description provided for @nav_meetups.
  ///
  /// In en, this message translates to:
  /// **'Meetups'**
  String get nav_meetups;

  /// No description provided for @nav_play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get nav_play;

  /// No description provided for @play_none_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing to play yet'**
  String get play_none_title;

  /// No description provided for @play_none_text.
  ///
  /// In en, this message translates to:
  /// **'No games or meetups match. Try another sport, date or distance.'**
  String get play_none_text;

  /// No description provided for @play_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load games and meetups'**
  String get play_load_failed;

  /// No description provided for @play_show_results.
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get play_show_results;

  /// No description provided for @play_group_skill_games.
  ///
  /// In en, this message translates to:
  /// **'Skill level · games only'**
  String get play_group_skill_games;

  /// No description provided for @play_group_setting_meetups.
  ///
  /// In en, this message translates to:
  /// **'Indoor / outdoor · meetups only'**
  String get play_group_setting_meetups;

  /// No description provided for @nav_create_post.
  ///
  /// In en, this message translates to:
  /// **'Create post'**
  String get nav_create_post;

  /// No description provided for @nav_create_game.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get nav_create_game;

  /// No description provided for @nav_create_meetup.
  ///
  /// In en, this message translates to:
  /// **'Create meetup'**
  String get nav_create_meetup;

  /// No description provided for @nav_create_play.
  ///
  /// In en, this message translates to:
  /// **'Create game or meetup'**
  String get nav_create_play;

  /// No description provided for @create_play_header.
  ///
  /// In en, this message translates to:
  /// **'New game or meetup'**
  String get create_play_header;

  /// No description provided for @create_play_title.
  ///
  /// In en, this message translates to:
  /// **'Choose your sport'**
  String get create_play_title;

  /// No description provided for @create_play_team_game.
  ///
  /// In en, this message translates to:
  /// **'Team game'**
  String get create_play_team_game;

  /// No description provided for @create_play_meetup.
  ///
  /// In en, this message translates to:
  /// **'Meetup'**
  String get create_play_meetup;

  /// No description provided for @create_play_swipe_hint.
  ///
  /// In en, this message translates to:
  /// **'Swipe to change sport'**
  String get create_play_swipe_hint;

  /// No description provided for @create_play_next_game.
  ///
  /// In en, this message translates to:
  /// **'Next: game setup'**
  String get create_play_next_game;

  /// No description provided for @create_play_next_meetup.
  ///
  /// In en, this message translates to:
  /// **'Next: meetup setup'**
  String get create_play_next_meetup;

  /// No description provided for @create_play_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue · {sport}'**
  String create_play_continue(String sport);

  /// No description provided for @create_play_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get create_play_close;

  /// No description provided for @create_play_no_sports.
  ///
  /// In en, this message translates to:
  /// **'No sports to choose from yet.'**
  String get create_play_no_sports;

  /// KAN-1091 composer sport summary label.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get create_play_sport_label;

  /// No description provided for @create_play_change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get create_play_change;

  /// No description provided for @create_play_change_sport.
  ///
  /// In en, this message translates to:
  /// **'Change sport, {sport} selected'**
  String create_play_change_sport(String sport);

  /// No description provided for @nav_meetups_coming_soon.
  ///
  /// In en, this message translates to:
  /// **'Meetups coming soon!'**
  String get nav_meetups_coming_soon;

  /// No description provided for @nav_exit_app_title.
  ///
  /// In en, this message translates to:
  /// **'Exit app?'**
  String get nav_exit_app_title;

  /// No description provided for @nav_exit_app_body.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to exit Dabbler?'**
  String get nav_exit_app_body;

  /// No description provided for @nav_exit_app_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get nav_exit_app_cancel;

  /// No description provided for @nav_exit_app_confirm.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get nav_exit_app_confirm;

  /// No description provided for @nav_press_back_to_exit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get nav_press_back_to_exit;

  /// No description provided for @nav_search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search Dabbler'**
  String get nav_search_hint;

  /// No description provided for @nav_whats_happening.
  ///
  /// In en, this message translates to:
  /// **'What\'s happening'**
  String get nav_whats_happening;

  /// No description provided for @nav_trend_sports_category.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get nav_trend_sports_category;

  /// No description provided for @nav_trend_sports_title.
  ///
  /// In en, this message translates to:
  /// **'New games near you'**
  String get nav_trend_sports_title;

  /// No description provided for @nav_trend_sports_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Check out the latest games in your area'**
  String get nav_trend_sports_subtitle;

  /// No description provided for @nav_trend_community_category.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get nav_trend_community_category;

  /// No description provided for @nav_trend_community_title.
  ///
  /// In en, this message translates to:
  /// **'Growing squads'**
  String get nav_trend_community_title;

  /// No description provided for @nav_trend_community_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Join a squad to play regularly'**
  String get nav_trend_community_subtitle;

  /// No description provided for @nav_trend_dabbler_category.
  ///
  /// In en, this message translates to:
  /// **'Dabbler'**
  String get nav_trend_dabbler_category;

  /// No description provided for @nav_trend_dabbler_title.
  ///
  /// In en, this message translates to:
  /// **'Share your moments'**
  String get nav_trend_dabbler_title;

  /// No description provided for @nav_trend_dabbler_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Post updates and connect with players'**
  String get nav_trend_dabbler_subtitle;

  /// No description provided for @nav_quick_actions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get nav_quick_actions;

  /// No description provided for @nav_find_friends.
  ///
  /// In en, this message translates to:
  /// **'Find friends'**
  String get nav_find_friends;

  /// No description provided for @nav_settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get nav_settings;

  /// No description provided for @settings_header_title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_header_title;

  /// No description provided for @settings_header_help_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get settings_header_help_tooltip;

  /// No description provided for @settings_hero_eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Customize your experience'**
  String get settings_hero_eyebrow;

  /// No description provided for @settings_hero_title.
  ///
  /// In en, this message translates to:
  /// **'Tune Dabbler to match how you play'**
  String get settings_hero_title;

  /// No description provided for @settings_hero_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your account, preferences, and notifications all in one place.'**
  String get settings_hero_subtitle;

  /// No description provided for @settings_search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settings_search_hint;

  /// No description provided for @settings_section_account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settings_section_account;

  /// No description provided for @settings_section_display.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get settings_section_display;

  /// No description provided for @settings_section_about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settings_section_about;

  /// No description provided for @settings_section_profiles.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get settings_section_profiles;

  /// No description provided for @settings_item_account_management_title.
  ///
  /// In en, this message translates to:
  /// **'Account Management'**
  String get settings_item_account_management_title;

  /// No description provided for @settings_item_account_management_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Email, password, security'**
  String get settings_item_account_management_subtitle;

  /// No description provided for @settings_item_privacy_settings_title.
  ///
  /// In en, this message translates to:
  /// **'Privacy Settings'**
  String get settings_item_privacy_settings_title;

  /// No description provided for @settings_item_privacy_settings_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage privacy settings and blocked users'**
  String get settings_item_privacy_settings_subtitle;

  /// No description provided for @settings_item_theme_title.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settings_item_theme_title;

  /// No description provided for @settings_item_theme_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Light, dark, or system default'**
  String get settings_item_theme_subtitle;

  /// No description provided for @settings_item_language_title.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_item_language_title;

  /// No description provided for @settings_item_country_title.
  ///
  /// In en, this message translates to:
  /// **'App Country'**
  String get settings_item_country_title;

  /// No description provided for @settings_item_country_default_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Egypt · UAE · KSA · Morocco'**
  String get settings_item_country_default_subtitle;

  /// No description provided for @settings_country_picker_helper.
  ///
  /// In en, this message translates to:
  /// **'Sets which sports and venues you see'**
  String get settings_country_picker_helper;

  /// No description provided for @settings_item_terms_title.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get settings_item_terms_title;

  /// No description provided for @settings_item_terms_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Read our terms and conditions'**
  String get settings_item_terms_subtitle;

  /// No description provided for @settings_item_privacy_policy_title.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settings_item_privacy_policy_title;

  /// No description provided for @settings_item_privacy_policy_subtitle.
  ///
  /// In en, this message translates to:
  /// **'How we handle your data'**
  String get settings_item_privacy_policy_subtitle;

  /// No description provided for @settings_item_licenses_title.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get settings_item_licenses_title;

  /// No description provided for @settings_item_licenses_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get settings_item_licenses_subtitle;

  /// No description provided for @settings_sign_out_title.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settings_sign_out_title;

  /// No description provided for @settings_sign_out_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Leave your account on this device'**
  String get settings_sign_out_subtitle;

  /// No description provided for @settings_sign_out_dialog_title.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get settings_sign_out_dialog_title;

  /// No description provided for @settings_sign_out_dialog_body.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out of your account?'**
  String get settings_sign_out_dialog_body;

  /// No description provided for @settings_sign_out_dialog_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settings_sign_out_dialog_cancel;

  /// No description provided for @settings_sign_out_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign you out. Try again.'**
  String get settings_sign_out_error;

  /// No description provided for @account_delete_dialog_warning.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. Your profile and personal data are deleted. Payment and booking records are retained for accounting purposes, for as long as the law requires.'**
  String get account_delete_dialog_warning;

  /// No description provided for @account_delete_success_snack.
  ///
  /// In en, this message translates to:
  /// **'Your account and personal data have been deleted.'**
  String get account_delete_success_snack;

  /// No description provided for @danger_zone_delete_confirmation_message.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account and personal data and cannot be undone. Payment and booking records are retained for accounting purposes, for as long as the law requires.'**
  String get danger_zone_delete_confirmation_message;

  /// No description provided for @settings_version_app_name.
  ///
  /// In en, this message translates to:
  /// **'Dabbler'**
  String get settings_version_app_name;

  /// No description provided for @settings_version_label.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settings_version_label(String version);

  /// No description provided for @settings_tile_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settings_tile_privacy;

  /// No description provided for @settings_tile_profile_shown.
  ///
  /// In en, this message translates to:
  /// **'Shown on your profile'**
  String get settings_tile_profile_shown;

  /// No description provided for @settings_tile_notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settings_tile_notifications;

  /// No description provided for @settings_tile_appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settings_tile_appearance;

  /// No description provided for @settings_tile_language_region.
  ///
  /// In en, this message translates to:
  /// **'Language & region'**
  String get settings_tile_language_region;

  /// No description provided for @settings_tile_activity_shown.
  ///
  /// In en, this message translates to:
  /// **'Activity & stats shown'**
  String get settings_tile_activity_shown;

  /// No description provided for @settings_tile_blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked accounts'**
  String get settings_tile_blocked;

  /// No description provided for @settings_tile_privacy_label.
  ///
  /// In en, this message translates to:
  /// **'Privacy settings'**
  String get settings_tile_privacy_label;

  /// No description provided for @settings_version_copyright.
  ///
  /// In en, this message translates to:
  /// **'© 2026 Dabbler. All rights reserved.'**
  String get settings_version_copyright;

  /// No description provided for @settings_persona_become_title.
  ///
  /// In en, this message translates to:
  /// **'Become a {persona}'**
  String settings_persona_become_title(String persona);

  /// No description provided for @settings_persona_convert_title.
  ///
  /// In en, this message translates to:
  /// **'Convert to {persona}'**
  String settings_persona_convert_title(String persona);

  /// No description provided for @settings_persona_convert_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Replace your {persona} profile'**
  String settings_persona_convert_subtitle(String persona);

  /// No description provided for @settings_persona_convert_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'This will deactivate your {fromPersona} profile and create a new {toPersona} profile.\n\nYour account data (age, gender) will be preserved.'**
  String settings_persona_convert_confirm_body(
    String fromPersona,
    String toPersona,
  );

  /// No description provided for @profile_header_fallback.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile_header_fallback;

  /// No description provided for @profile_section_sports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get profile_section_sports;

  /// No description provided for @profile_complete_your_profile.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get profile_complete_your_profile;

  /// No description provided for @profile_bio_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Add a short bio so teammates know what to expect.'**
  String get profile_bio_placeholder;

  /// No description provided for @settings_item_edit_profile_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Name, photo, bio and sports'**
  String get settings_item_edit_profile_subtitle;

  /// No description provided for @profile_btn_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profile_btn_edit;

  /// No description provided for @profile_edit_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your profile. Please try again.'**
  String get profile_edit_load_failed;

  /// No description provided for @profile_edit_save_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your profile. Please try again.'**
  String get profile_edit_save_failed;

  /// No description provided for @profile_edit_avatar_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your avatar. Please try again.'**
  String get profile_edit_avatar_failed;

  /// No description provided for @profile_btn_share.
  ///
  /// In en, this message translates to:
  /// **'Share profile'**
  String get profile_btn_share;

  /// No description provided for @profile_btn_manage_profiles_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage profiles'**
  String get profile_btn_manage_profiles_tooltip;

  /// No description provided for @profile_manage_profiles_title.
  ///
  /// In en, this message translates to:
  /// **'Switch profile'**
  String get profile_manage_profiles_title;

  /// No description provided for @profile_add_profile.
  ///
  /// In en, this message translates to:
  /// **'Add Profile'**
  String get profile_add_profile;

  /// No description provided for @profile_no_profiles_found.
  ///
  /// In en, this message translates to:
  /// **'No profiles found'**
  String get profile_no_profiles_found;

  /// No description provided for @profile_error_loading_profiles.
  ///
  /// In en, this message translates to:
  /// **'Error loading profiles'**
  String get profile_error_loading_profiles;

  /// No description provided for @profile_error_switch_profile_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to switch profile'**
  String get profile_error_switch_profile_failed;

  /// No description provided for @profile_btn_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get profile_btn_cancel;

  /// No description provided for @profile_btn_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get profile_btn_continue;

  /// No description provided for @profile_persona_convert_badge.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get profile_persona_convert_badge;

  /// No description provided for @profile_convert_to.
  ///
  /// In en, this message translates to:
  /// **'Convert to {persona}?'**
  String profile_convert_to(String persona);

  /// No description provided for @profile_convert_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'You\'re about to convert from {fromPersona} to {toPersona}. Your current profile will be replaced.'**
  String profile_convert_confirm_body(String fromPersona, String toPersona);

  /// No description provided for @profile_tab_posts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get profile_tab_posts;

  /// No description provided for @profile_tab_replies.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get profile_tab_replies;

  /// No description provided for @profile_tab_liked.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get profile_tab_liked;

  /// No description provided for @profile_tab_reposts.
  ///
  /// In en, this message translates to:
  /// **'Reposts'**
  String get profile_tab_reposts;

  /// No description provided for @profile_tab_activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get profile_tab_activity;

  /// No description provided for @profile_empty_no_activity.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get profile_empty_no_activity;

  /// No description provided for @profile_empty_no_posts.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get profile_empty_no_posts;

  /// No description provided for @profile_empty_no_replies.
  ///
  /// In en, this message translates to:
  /// **'No replies yet'**
  String get profile_empty_no_replies;

  /// No description provided for @profile_empty_no_liked.
  ///
  /// In en, this message translates to:
  /// **'Nothing liked yet'**
  String get profile_empty_no_liked;

  /// No description provided for @profile_empty_no_reposts.
  ///
  /// In en, this message translates to:
  /// **'No reposts yet'**
  String get profile_empty_no_reposts;

  /// No description provided for @profile_empty_no_sports.
  ///
  /// In en, this message translates to:
  /// **'No sports added yet'**
  String get profile_empty_no_sports;

  /// No description provided for @profile_error_failed_load_posts.
  ///
  /// In en, this message translates to:
  /// **'Failed to load posts.'**
  String get profile_error_failed_load_posts;

  /// No description provided for @profile_post_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Post} other{Posts}}'**
  String profile_post_count(int count);

  /// No description provided for @profile_follower_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Follower} other{Followers}}'**
  String profile_follower_count(int count);

  /// No description provided for @profile_following_label.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profile_following_label;

  /// No description provided for @profile_takedown_title.
  ///
  /// In en, this message translates to:
  /// **'Content Removed'**
  String get profile_takedown_title;

  /// No description provided for @profile_takedown_body.
  ///
  /// In en, this message translates to:
  /// **'This content has been removed due to a violation of our community guidelines.'**
  String get profile_takedown_body;

  /// No description provided for @user_profile_error_not_found_title.
  ///
  /// In en, this message translates to:
  /// **'Profile not found'**
  String get user_profile_error_not_found_title;

  /// No description provided for @user_profile_error_unable_to_load.
  ///
  /// In en, this message translates to:
  /// **'Unable to load profile'**
  String get user_profile_error_unable_to_load;

  /// No description provided for @user_profile_btn_go_back.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get user_profile_btn_go_back;

  /// No description provided for @user_profile_btn_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get user_profile_btn_loading;

  /// No description provided for @user_profile_btn_unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get user_profile_btn_unblock;

  /// No description provided for @user_profile_btn_follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get user_profile_btn_follow;

  /// No description provided for @user_profile_btn_following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get user_profile_btn_following;

  /// No description provided for @user_profile_age_suffix.
  ///
  /// In en, this message translates to:
  /// **'Yo'**
  String get user_profile_age_suffix;

  /// No description provided for @user_profile_stat_games.
  ///
  /// In en, this message translates to:
  /// **'Games played'**
  String get user_profile_stat_games;

  /// No description provided for @user_profile_stat_win_rate.
  ///
  /// In en, this message translates to:
  /// **'Win rate'**
  String get user_profile_stat_win_rate;

  /// No description provided for @user_profile_stat_sports.
  ///
  /// In en, this message translates to:
  /// **'Sports played'**
  String get user_profile_stat_sports;

  /// No description provided for @user_profile_stat_activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get user_profile_stat_activity;

  /// No description provided for @user_profile_stat_last_play.
  ///
  /// In en, this message translates to:
  /// **'Last play'**
  String get user_profile_stat_last_play;

  /// No description provided for @user_profile_block_dialog_title.
  ///
  /// In en, this message translates to:
  /// **'Block User'**
  String get user_profile_block_dialog_title;

  /// No description provided for @user_profile_block_dialog_body.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to block this user? They won\'t be able to see your profile or contact you.'**
  String get user_profile_block_dialog_body;

  /// No description provided for @user_profile_block_btn_block.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get user_profile_block_btn_block;

  /// No description provided for @user_profile_blocked_snack.
  ///
  /// In en, this message translates to:
  /// **'User blocked'**
  String get user_profile_blocked_snack;

  /// No description provided for @user_profile_unblocked_snack.
  ///
  /// In en, this message translates to:
  /// **'User unblocked'**
  String get user_profile_unblocked_snack;

  /// No description provided for @user_profile_menu_unblock_user.
  ///
  /// In en, this message translates to:
  /// **'Unblock user'**
  String get user_profile_menu_unblock_user;

  /// No description provided for @user_profile_menu_block_user.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get user_profile_menu_block_user;

  /// No description provided for @user_profile_menu_report_user.
  ///
  /// In en, this message translates to:
  /// **'Report user'**
  String get user_profile_menu_report_user;

  /// No description provided for @user_profile_cannot_message_blocked.
  ///
  /// In en, this message translates to:
  /// **'Cannot message a blocked user'**
  String get user_profile_cannot_message_blocked;

  /// No description provided for @notif_signin_required.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to view notifications'**
  String get notif_signin_required;

  /// No description provided for @notif_title_notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notif_title_notifications;

  /// No description provided for @notif_title_activity_log.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get notif_title_activity_log;

  /// No description provided for @notif_chip_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notif_chip_all;

  /// No description provided for @notif_chip_games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get notif_chip_games;

  /// No description provided for @notif_chip_bookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get notif_chip_bookings;

  /// No description provided for @notif_chip_social.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get notif_chip_social;

  /// No description provided for @notif_chip_achievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get notif_chip_achievements;

  /// No description provided for @notif_chip_you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get notif_chip_you;

  /// No description provided for @notif_chip_rewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get notif_chip_rewards;

  /// No description provided for @notif_chip_security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get notif_chip_security;

  /// No description provided for @notif_section_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notif_section_today;

  /// KAN-1118 frame 5D: the age of a Partner class notice.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String notif_time_min(int n);

  /// KAN-1118 frame 5D: the age of a Partner class notice.
  ///
  /// In en, this message translates to:
  /// **'{n} h'**
  String notif_time_h(int n);

  /// No description provided for @notif_section_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get notif_section_yesterday;

  /// No description provided for @notif_section_earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get notif_section_earlier;

  /// No description provided for @notif_mark_all_read.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notif_mark_all_read;

  /// No description provided for @notif_action_respond.
  ///
  /// In en, this message translates to:
  /// **'Respond'**
  String get notif_action_respond;

  /// No description provided for @notif_action_follow_back.
  ///
  /// In en, this message translates to:
  /// **'Follow back'**
  String get notif_action_follow_back;

  /// No description provided for @notif_action_view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get notif_action_view;

  /// No description provided for @notif_action_see_circle.
  ///
  /// In en, this message translates to:
  /// **'See circle'**
  String get notif_action_see_circle;

  /// KAN-978 row action: accept (an attendance review).
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get notif_action_accept;

  /// No description provided for @notif_action_approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get notif_action_approve;

  /// No description provided for @notif_action_reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get notif_action_reject;

  /// No description provided for @notif_action_going.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get notif_action_going;

  /// No description provided for @notif_action_not_going.
  ///
  /// In en, this message translates to:
  /// **'Not going'**
  String get notif_action_not_going;

  /// No description provided for @notif_action_check_in.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get notif_action_check_in;

  /// No description provided for @notif_action_request_review.
  ///
  /// In en, this message translates to:
  /// **'Ask for a review'**
  String get notif_action_request_review;

  /// No description provided for @notif_action_keep_decision.
  ///
  /// In en, this message translates to:
  /// **'Keep my decision'**
  String get notif_action_keep_decision;

  /// No description provided for @notif_action_confirm_end.
  ///
  /// In en, this message translates to:
  /// **'Confirm end'**
  String get notif_action_confirm_end;

  /// No description provided for @notif_action_enter_score.
  ///
  /// In en, this message translates to:
  /// **'Enter score'**
  String get notif_action_enter_score;

  /// No description provided for @notif_action_rate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get notif_action_rate;

  /// No description provided for @notif_action_this_was_me.
  ///
  /// In en, this message translates to:
  /// **'This was me'**
  String get notif_action_this_was_me;

  /// No description provided for @notif_action_not_me.
  ///
  /// In en, this message translates to:
  /// **'Not me'**
  String get notif_action_not_me;

  /// No description provided for @notif_load_older.
  ///
  /// In en, this message translates to:
  /// **'Load older'**
  String get notif_load_older;

  /// No description provided for @notif_empty_no_notifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notif_empty_no_notifications;

  /// No description provided for @notif_empty_subtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you when something happens'**
  String get notif_empty_subtitle;

  /// No description provided for @notif_btn_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get notif_btn_retry;

  /// No description provided for @activity_last_7_days.
  ///
  /// In en, this message translates to:
  /// **'LAST 7 DAYS'**
  String get activity_last_7_days;

  /// No description provided for @activity_search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search activity…'**
  String get activity_search_hint;

  /// No description provided for @activity_search_no_match_title.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get activity_search_no_match_title;

  /// No description provided for @activity_search_no_match_body.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find “{query}” in {category}.'**
  String activity_search_no_match_body(String query, String category);

  /// No description provided for @activity_search_loading_older.
  ///
  /// In en, this message translates to:
  /// **'Searching older activity…'**
  String get activity_search_loading_older;

  /// No description provided for @activity_search_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get activity_search_clear;

  /// No description provided for @activity_pill_upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get activity_pill_upcoming;

  /// No description provided for @activity_pill_live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get activity_pill_live;

  /// No description provided for @activity_subject_reward.
  ///
  /// In en, this message translates to:
  /// **'Reward'**
  String get activity_subject_reward;

  /// No description provided for @activity_subject_security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get activity_subject_security;

  /// No description provided for @activity_all_normal_title.
  ///
  /// In en, this message translates to:
  /// **'All activity looks normal'**
  String get activity_all_normal_title;

  /// No description provided for @activity_all_normal_body.
  ///
  /// In en, this message translates to:
  /// **'No unusual sign-ins or device changes in the past 30 days. '**
  String get activity_all_normal_body;

  /// No description provided for @activity_manage_devices.
  ///
  /// In en, this message translates to:
  /// **'Manage devices →'**
  String get activity_manage_devices;

  /// No description provided for @activity_empty_no_activity.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get activity_empty_no_activity;

  /// No description provided for @activity_empty_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your activity will appear here'**
  String get activity_empty_subtitle;

  /// No description provided for @activity_day_streak.
  ///
  /// In en, this message translates to:
  /// **'day streak'**
  String get activity_day_streak;

  /// No description provided for @activity_stat_events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get activity_stat_events;

  /// No description provided for @activity_stat_rewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get activity_stat_rewards;

  /// No description provided for @activity_group_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event} other{{count} events}}'**
  String activity_group_count(int count);

  /// No description provided for @activity_participants_count.
  ///
  /// In en, this message translates to:
  /// **'{count} participants'**
  String activity_participants_count(int count);

  /// No description provided for @time_just_now.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get time_just_now;

  /// No description provided for @time_minutes_ago.
  ///
  /// In en, this message translates to:
  /// **'{n}m ago'**
  String time_minutes_ago(int n);

  /// No description provided for @time_hours_ago.
  ///
  /// In en, this message translates to:
  /// **'{n}h ago'**
  String time_hours_ago(int n);

  /// No description provided for @time_days_ago.
  ///
  /// In en, this message translates to:
  /// **'{n}d ago'**
  String time_days_ago(int n);

  /// No description provided for @notif_kind_friend_requested.
  ///
  /// In en, this message translates to:
  /// **'{actor} sent you a friend request'**
  String notif_kind_friend_requested(String actor);

  /// No description provided for @notif_kind_friend_requested_anon.
  ///
  /// In en, this message translates to:
  /// **'You have a new friend request'**
  String get notif_kind_friend_requested_anon;

  /// No description provided for @notif_kind_friend_accepted.
  ///
  /// In en, this message translates to:
  /// **'{actor} accepted your friend request'**
  String notif_kind_friend_accepted(String actor);

  /// No description provided for @notif_kind_friend_accepted_anon.
  ///
  /// In en, this message translates to:
  /// **'Your friend request was accepted'**
  String get notif_kind_friend_accepted_anon;

  /// No description provided for @notif_kind_social_followed.
  ///
  /// In en, this message translates to:
  /// **'{actor} started following you'**
  String notif_kind_social_followed(String actor);

  /// No description provided for @notif_kind_social_followed_anon.
  ///
  /// In en, this message translates to:
  /// **'You have a new follower'**
  String get notif_kind_social_followed_anon;

  /// No description provided for @notif_kind_social_circle_joined.
  ///
  /// In en, this message translates to:
  /// **'{actor} joined your circle'**
  String notif_kind_social_circle_joined(String actor);

  /// No description provided for @notif_kind_social_circle_joined_anon.
  ///
  /// In en, this message translates to:
  /// **'Someone joined your circle'**
  String get notif_kind_social_circle_joined_anon;

  /// No description provided for @notif_kind_social_post_liked.
  ///
  /// In en, this message translates to:
  /// **'{actor} liked your post'**
  String notif_kind_social_post_liked(String actor);

  /// No description provided for @notif_kind_social_post_liked_anon.
  ///
  /// In en, this message translates to:
  /// **'Someone liked your post'**
  String get notif_kind_social_post_liked_anon;

  /// No description provided for @notif_kind_social_post_commented.
  ///
  /// In en, this message translates to:
  /// **'{actor} commented on your post'**
  String notif_kind_social_post_commented(String actor);

  /// No description provided for @notif_kind_social_post_commented_anon.
  ///
  /// In en, this message translates to:
  /// **'New comment on your post'**
  String get notif_kind_social_post_commented_anon;

  /// No description provided for @notif_kind_social_comment_liked.
  ///
  /// In en, this message translates to:
  /// **'{actor} liked your comment'**
  String notif_kind_social_comment_liked(String actor);

  /// No description provided for @notif_kind_social_comment_liked_anon.
  ///
  /// In en, this message translates to:
  /// **'Someone liked your comment'**
  String get notif_kind_social_comment_liked_anon;

  /// No description provided for @notif_kind_social_mentioned.
  ///
  /// In en, this message translates to:
  /// **'{actor} mentioned you'**
  String notif_kind_social_mentioned(String actor);

  /// No description provided for @notif_kind_social_mentioned_anon.
  ///
  /// In en, this message translates to:
  /// **'You were mentioned'**
  String get notif_kind_social_mentioned_anon;

  /// No description provided for @notif_kind_game_invited.
  ///
  /// In en, this message translates to:
  /// **'{actor} invited you to a game'**
  String notif_kind_game_invited(String actor);

  /// No description provided for @notif_kind_game_invited_anon.
  ///
  /// In en, this message translates to:
  /// **'You have a new game invite'**
  String get notif_kind_game_invited_anon;

  /// No description provided for @notif_kind_game_updated.
  ///
  /// In en, this message translates to:
  /// **'Game details updated'**
  String get notif_kind_game_updated;

  /// No description provided for @notif_kind_game_join_request.
  ///
  /// In en, this message translates to:
  /// **'{actor} requested to join your game'**
  String notif_kind_game_join_request(String actor);

  /// No description provided for @notif_kind_game_join_request_anon.
  ///
  /// In en, this message translates to:
  /// **'Someone requested to join your game'**
  String get notif_kind_game_join_request_anon;

  /// No description provided for @notif_kind_game_waitlist_promoted.
  ///
  /// In en, this message translates to:
  /// **'You\'re in! A spot opened up'**
  String get notif_kind_game_waitlist_promoted;

  /// No description provided for @notif_kind_game_reminder.
  ///
  /// In en, this message translates to:
  /// **'Game reminder'**
  String get notif_kind_game_reminder;

  /// No description provided for @notif_kind_arena_payment_required.
  ///
  /// In en, this message translates to:
  /// **'Payment required for your booking'**
  String get notif_kind_arena_payment_required;

  /// No description provided for @notif_kind_reward_badge_awarded.
  ///
  /// In en, this message translates to:
  /// **'You earned a new badge'**
  String get notif_kind_reward_badge_awarded;

  /// No description provided for @notif_kind_achievement_earned.
  ///
  /// In en, this message translates to:
  /// **'You unlocked a new achievement'**
  String get notif_kind_achievement_earned;

  /// No description provided for @settings_identity_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Account, password & security'**
  String get settings_identity_subtitle;

  /// No description provided for @settings_tile_privacy_preset.
  ///
  /// In en, this message translates to:
  /// **'Privacy preset'**
  String get settings_tile_privacy_preset;

  /// No description provided for @settings_preset_public.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get settings_preset_public;

  /// No description provided for @settings_preset_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends only'**
  String get settings_preset_friends;

  /// No description provided for @settings_preset_private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get settings_preset_private;

  /// No description provided for @settings_theme_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settings_theme_light;

  /// No description provided for @settings_theme_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settings_theme_dark;

  /// No description provided for @settings_theme_system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settings_theme_system;

  /// No description provided for @settings_country_short_eg.
  ///
  /// In en, this message translates to:
  /// **'Egypt'**
  String get settings_country_short_eg;

  /// No description provided for @settings_country_short_ae.
  ///
  /// In en, this message translates to:
  /// **'UAE'**
  String get settings_country_short_ae;

  /// No description provided for @settings_country_short_sa.
  ///
  /// In en, this message translates to:
  /// **'Saudi'**
  String get settings_country_short_sa;

  /// No description provided for @settings_country_short_ma.
  ///
  /// In en, this message translates to:
  /// **'Morocco'**
  String get settings_country_short_ma;

  /// No description provided for @settings_organiser_title.
  ///
  /// In en, this message translates to:
  /// **'Become an organiser'**
  String get settings_organiser_title;

  /// No description provided for @settings_organiser_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Create and manage sports events'**
  String get settings_organiser_subtitle;

  /// No description provided for @settings_organiser_info_body.
  ///
  /// In en, this message translates to:
  /// **'Organisers create games, set venues and prices, and manage who joins. Setting one up takes a few minutes and you keep your player profile.'**
  String get settings_organiser_info_body;

  /// No description provided for @settings_organiser_start.
  ///
  /// In en, this message translates to:
  /// **'Start setup'**
  String get settings_organiser_start;

  /// No description provided for @settings_about_title.
  ///
  /// In en, this message translates to:
  /// **'About Dabbler'**
  String get settings_about_title;

  /// No description provided for @settings_about_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Terms, privacy policy, licenses'**
  String get settings_about_subtitle;

  /// No description provided for @settings_search_results.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String settings_search_results(int count);

  /// No description provided for @settings_search_no_match.
  ///
  /// In en, this message translates to:
  /// **'No settings match that'**
  String get settings_search_no_match;

  /// No description provided for @settings_path_account.
  ///
  /// In en, this message translates to:
  /// **'Account & security'**
  String get settings_path_account;

  /// No description provided for @settings_path_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settings_path_privacy;

  /// No description provided for @settings_path_privacy_safety.
  ///
  /// In en, this message translates to:
  /// **'Privacy › Safety'**
  String get settings_path_privacy_safety;

  /// No description provided for @settings_path_appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settings_path_appearance;

  /// No description provided for @settings_path_profiles.
  ///
  /// In en, this message translates to:
  /// **'Settings › Profiles'**
  String get settings_path_profiles;

  /// No description provided for @settings_path_root.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_path_root;

  /// No description provided for @settings_sign_out_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'You will be signed out on this device. Your games and profile stay on your account.'**
  String get settings_sign_out_confirm_body;

  /// No description provided for @notif_group_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String notif_group_count(int count);

  /// No description provided for @notif_prefs_title.
  ///
  /// In en, this message translates to:
  /// **'What reaches you'**
  String get notif_prefs_title;

  /// No description provided for @notif_prefs_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notif_prefs_done;

  /// No description provided for @notif_pref_invites_title.
  ///
  /// In en, this message translates to:
  /// **'Game invites'**
  String get notif_pref_invites_title;

  /// No description provided for @notif_pref_invites_sub.
  ///
  /// In en, this message translates to:
  /// **'When someone adds you to a game'**
  String get notif_pref_invites_sub;

  /// No description provided for @notif_pref_waitlist_title.
  ///
  /// In en, this message translates to:
  /// **'Waitlist spots'**
  String get notif_pref_waitlist_title;

  /// No description provided for @notif_pref_waitlist_sub.
  ///
  /// In en, this message translates to:
  /// **'The moment a place frees up'**
  String get notif_pref_waitlist_sub;

  /// No description provided for @notif_pref_payments_title.
  ///
  /// In en, this message translates to:
  /// **'Payments and splits'**
  String get notif_pref_payments_title;

  /// No description provided for @notif_pref_payments_sub.
  ///
  /// In en, this message translates to:
  /// **'Requests, receipts, refunds'**
  String get notif_pref_payments_sub;

  /// No description provided for @notif_pref_social_title.
  ///
  /// In en, this message translates to:
  /// **'Social activity'**
  String get notif_pref_social_title;

  /// No description provided for @notif_pref_social_sub.
  ///
  /// In en, this message translates to:
  /// **'Follows, replies, mentions'**
  String get notif_pref_social_sub;

  /// No description provided for @notif_quiet_hours_title.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notif_quiet_hours_title;

  /// No description provided for @notif_quiet_hours_sub.
  ///
  /// In en, this message translates to:
  /// **'Nothing buzzes between these times'**
  String get notif_quiet_hours_sub;

  /// No description provided for @notif_quiet_hours_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notif_quiet_hours_off;

  /// No description provided for @notif_quiet_hours_range.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String notif_quiet_hours_range(String start, String end);

  /// No description provided for @acct_title.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get acct_title;

  /// No description provided for @acct_group_signin.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get acct_group_signin;

  /// No description provided for @acct_row_email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get acct_row_email;

  /// No description provided for @acct_row_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get acct_row_password;

  /// No description provided for @acct_group_security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get acct_group_security;

  /// No description provided for @acct_group_security_note.
  ///
  /// In en, this message translates to:
  /// **'Protect your account with additional security measures'**
  String get acct_group_security_note;

  /// No description provided for @acct_2fa_title.
  ///
  /// In en, this message translates to:
  /// **'Two-factor authentication'**
  String get acct_2fa_title;

  /// No description provided for @acct_2fa_sub.
  ///
  /// In en, this message translates to:
  /// **'Add an extra layer of security'**
  String get acct_2fa_sub;

  /// No description provided for @acct_alerts_title.
  ///
  /// In en, this message translates to:
  /// **'Login alerts'**
  String get acct_alerts_title;

  /// No description provided for @acct_alerts_sub.
  ///
  /// In en, this message translates to:
  /// **'Get notified of new sign-ins'**
  String get acct_alerts_sub;

  /// No description provided for @acct_group_danger.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get acct_group_danger;

  /// No description provided for @acct_delete_title.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get acct_delete_title;

  /// No description provided for @acct_delete_sub.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete your account and all data'**
  String get acct_delete_sub;

  /// No description provided for @acct_delete_body.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and all data, including games, stats and messages. It cannot be undone.'**
  String get acct_delete_body;

  /// No description provided for @acct_delete_confirm.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get acct_delete_confirm;

  /// No description provided for @acct_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get acct_cancel;

  /// No description provided for @acct_delete_type_label.
  ///
  /// In en, this message translates to:
  /// **'Type \"DELETE\" to confirm'**
  String get acct_delete_type_label;

  /// No description provided for @acct_delete_type_error.
  ///
  /// In en, this message translates to:
  /// **'Please type \"DELETE\" to confirm'**
  String get acct_delete_type_error;

  /// No description provided for @acct_delete_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account. Try again.'**
  String get acct_delete_failed;

  /// No description provided for @acct_email_sheet_title.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get acct_email_sheet_title;

  /// No description provided for @acct_email_field.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get acct_email_field;

  /// No description provided for @acct_email_helper.
  ///
  /// In en, this message translates to:
  /// **'We send a confirmation link to the new address before it replaces the old one.'**
  String get acct_email_helper;

  /// No description provided for @acct_email_update.
  ///
  /// In en, this message translates to:
  /// **'Update email'**
  String get acct_email_update;

  /// No description provided for @acct_email_updating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get acct_email_updating;

  /// No description provided for @acct_email_empty.
  ///
  /// In en, this message translates to:
  /// **'Email cannot be empty'**
  String get acct_email_empty;

  /// No description provided for @acct_email_invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get acct_email_invalid;

  /// No description provided for @acct_email_same.
  ///
  /// In en, this message translates to:
  /// **'New email is the same as current email'**
  String get acct_email_same;

  /// No description provided for @acct_email_sent.
  ///
  /// In en, this message translates to:
  /// **'Confirmation sent'**
  String get acct_email_sent;

  /// No description provided for @acct_email_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your email. Try again.'**
  String get acct_email_failed;

  /// No description provided for @acct_password_change_title.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get acct_password_change_title;

  /// No description provided for @acct_password_set_title.
  ///
  /// In en, this message translates to:
  /// **'Set password'**
  String get acct_password_set_title;

  /// No description provided for @acct_password_set_note.
  ///
  /// In en, this message translates to:
  /// **'You signed in with Google or Apple. Set a password to also sign in with your email.'**
  String get acct_password_set_note;

  /// No description provided for @acct_password_current.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get acct_password_current;

  /// No description provided for @acct_password_new.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get acct_password_new;

  /// No description provided for @acct_password_new_helper.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get acct_password_new_helper;

  /// No description provided for @acct_password_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get acct_password_confirm;

  /// No description provided for @acct_password_change.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get acct_password_change;

  /// No description provided for @acct_password_set.
  ///
  /// In en, this message translates to:
  /// **'Set password'**
  String get acct_password_set;

  /// No description provided for @acct_password_changing.
  ///
  /// In en, this message translates to:
  /// **'Changing…'**
  String get acct_password_changing;

  /// No description provided for @acct_password_setting.
  ///
  /// In en, this message translates to:
  /// **'Setting…'**
  String get acct_password_setting;

  /// No description provided for @acct_password_changed.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get acct_password_changed;

  /// No description provided for @acct_password_was_set.
  ///
  /// In en, this message translates to:
  /// **'Password set. You can now sign in with your email and password.'**
  String get acct_password_was_set;

  /// No description provided for @acct_password_err_current.
  ///
  /// In en, this message translates to:
  /// **'Please enter your current password'**
  String get acct_password_err_current;

  /// No description provided for @acct_password_err_new.
  ///
  /// In en, this message translates to:
  /// **'Please enter a new password'**
  String get acct_password_err_new;

  /// No description provided for @acct_password_err_short.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters long'**
  String get acct_password_err_short;

  /// No description provided for @acct_password_err_mismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get acct_password_err_mismatch;

  /// No description provided for @acct_password_err_same.
  ///
  /// In en, this message translates to:
  /// **'New password must be different from current password'**
  String get acct_password_err_same;

  /// No description provided for @acct_password_err_incorrect.
  ///
  /// In en, this message translates to:
  /// **'Current password is incorrect'**
  String get acct_password_err_incorrect;

  /// No description provided for @acct_password_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change your password. Try again.'**
  String get acct_password_failed;

  /// No description provided for @acct_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your account.'**
  String get acct_load_failed;

  /// No description provided for @acct_export_title.
  ///
  /// In en, this message translates to:
  /// **'Export my data'**
  String get acct_export_title;

  /// No description provided for @acct_export_sub.
  ///
  /// In en, this message translates to:
  /// **'Request a copy of your Dabbler data (PDPL data portability)'**
  String get acct_export_sub;

  /// No description provided for @acct_export_started.
  ///
  /// In en, this message translates to:
  /// **'We\'re preparing your data export. You\'ll be notified by email when it\'s ready.'**
  String get acct_export_started;

  /// No description provided for @acct_export_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t request your data. Try again.'**
  String get acct_export_failed;

  /// No description provided for @settings_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your settings.'**
  String get settings_load_failed;

  /// No description provided for @gd_players_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the players.'**
  String get gd_players_failed;

  /// No description provided for @priv_title.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get priv_title;

  /// No description provided for @priv_preset_header.
  ///
  /// In en, this message translates to:
  /// **'Privacy preset'**
  String get priv_preset_header;

  /// No description provided for @priv_preset_note.
  ///
  /// In en, this message translates to:
  /// **'Choose a preset to quickly configure your privacy settings'**
  String get priv_preset_note;

  /// No description provided for @priv_preset_public.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get priv_preset_public;

  /// No description provided for @priv_preset_public_desc.
  ///
  /// In en, this message translates to:
  /// **'Your profile is visible to everyone for easy discovery'**
  String get priv_preset_public_desc;

  /// No description provided for @priv_preset_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends only'**
  String get priv_preset_friends;

  /// No description provided for @priv_preset_friends_desc.
  ///
  /// In en, this message translates to:
  /// **'Only your friends can see your full profile'**
  String get priv_preset_friends_desc;

  /// No description provided for @priv_preset_private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get priv_preset_private;

  /// No description provided for @priv_preset_private_desc.
  ///
  /// In en, this message translates to:
  /// **'Minimal information is shared publicly'**
  String get priv_preset_private_desc;

  /// No description provided for @priv_preset_applied.
  ///
  /// In en, this message translates to:
  /// **'{preset} preset applied'**
  String priv_preset_applied(String preset);

  /// No description provided for @priv_preset_custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get priv_preset_custom;

  /// No description provided for @priv_preset_custom_desc.
  ///
  /// In en, this message translates to:
  /// **'Your own mix of the settings below'**
  String get priv_preset_custom_desc;

  /// No description provided for @priv_hint.
  ///
  /// In en, this message translates to:
  /// **'You can always customize individual settings below. Changes save automatically.'**
  String get priv_hint;

  /// No description provided for @priv_group_see.
  ///
  /// In en, this message translates to:
  /// **'What others see'**
  String get priv_group_see;

  /// No description provided for @priv_profile_title.
  ///
  /// In en, this message translates to:
  /// **'Profile & identity'**
  String get priv_profile_title;

  /// No description provided for @priv_profile_sub.
  ///
  /// In en, this message translates to:
  /// **'Photo, name, bio, age, contact details'**
  String get priv_profile_sub;

  /// No description provided for @priv_activity_title.
  ///
  /// In en, this message translates to:
  /// **'Activity & stats'**
  String get priv_activity_title;

  /// No description provided for @priv_activity_sub.
  ///
  /// In en, this message translates to:
  /// **'Status, check-ins, history, achievements'**
  String get priv_activity_sub;

  /// No description provided for @priv_discover_title.
  ///
  /// In en, this message translates to:
  /// **'Discoverability'**
  String get priv_discover_title;

  /// No description provided for @priv_discover_sub.
  ///
  /// In en, this message translates to:
  /// **'Search indexing and nearby players'**
  String get priv_discover_sub;

  /// No description provided for @priv_group_comm.
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get priv_group_comm;

  /// No description provided for @priv_contact_title.
  ///
  /// In en, this message translates to:
  /// **'Who can contact you'**
  String get priv_contact_title;

  /// No description provided for @priv_contact_sub.
  ///
  /// In en, this message translates to:
  /// **'Messages, game invites, friend requests'**
  String get priv_contact_sub;

  /// No description provided for @priv_group_data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get priv_group_data;

  /// No description provided for @priv_data_title.
  ///
  /// In en, this message translates to:
  /// **'Data & analytics'**
  String get priv_data_title;

  /// No description provided for @priv_data_sub.
  ///
  /// In en, this message translates to:
  /// **'Location, recommendations, analytics'**
  String get priv_data_sub;

  /// No description provided for @priv_notif_title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get priv_notif_title;

  /// No description provided for @priv_notif_sub.
  ///
  /// In en, this message translates to:
  /// **'Push and email'**
  String get priv_notif_sub;

  /// No description provided for @priv_group_safety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get priv_group_safety;

  /// No description provided for @priv_blocked_title.
  ///
  /// In en, this message translates to:
  /// **'Blocked accounts'**
  String get priv_blocked_title;

  /// No description provided for @priv_blocked_sub.
  ///
  /// In en, this message translates to:
  /// **'People you\'ve blocked from contacting you'**
  String get priv_blocked_sub;

  /// No description provided for @priv_count_all.
  ///
  /// In en, this message translates to:
  /// **'All {total} on'**
  String priv_count_all(int total);

  /// No description provided for @priv_count_none.
  ///
  /// In en, this message translates to:
  /// **'All off'**
  String get priv_count_none;

  /// No description provided for @priv_count_some.
  ///
  /// In en, this message translates to:
  /// **'{on} of {total} on'**
  String priv_count_some(int on, int total);

  /// No description provided for @priv_contact_nav.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get priv_contact_nav;

  /// No description provided for @priv_dm_title.
  ///
  /// In en, this message translates to:
  /// **'Direct messages'**
  String get priv_dm_title;

  /// No description provided for @priv_dm_sub.
  ///
  /// In en, this message translates to:
  /// **'Who can send you messages'**
  String get priv_dm_sub;

  /// No description provided for @priv_invites_title.
  ///
  /// In en, this message translates to:
  /// **'Game invites'**
  String get priv_invites_title;

  /// No description provided for @priv_invites_sub.
  ///
  /// In en, this message translates to:
  /// **'Who can invite you to games'**
  String get priv_invites_sub;

  /// No description provided for @priv_requests_title.
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get priv_requests_title;

  /// No description provided for @priv_requests_sub.
  ///
  /// In en, this message translates to:
  /// **'Who can send you friend requests'**
  String get priv_requests_sub;

  /// No description provided for @priv_audience_anyone.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get priv_audience_anyone;

  /// No description provided for @priv_audience_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends only'**
  String get priv_audience_friends;

  /// No description provided for @priv_audience_organizers.
  ///
  /// In en, this message translates to:
  /// **'Organizers only'**
  String get priv_audience_organizers;

  /// No description provided for @priv_audience_none.
  ///
  /// In en, this message translates to:
  /// **'No one'**
  String get priv_audience_none;

  /// No description provided for @priv_unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get priv_unblock;

  /// No description provided for @priv_unblocked.
  ///
  /// In en, this message translates to:
  /// **'Unblocked'**
  String get priv_unblocked;

  /// No description provided for @priv_blocked_empty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone.'**
  String get priv_blocked_empty;

  /// No description provided for @priv_save_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save settings. Please try again.'**
  String get priv_save_failed;

  /// No description provided for @settings_not_synced_retry.
  ///
  /// In en, this message translates to:
  /// **'Not synced. Tap to retry.'**
  String get settings_not_synced_retry;

  /// No description provided for @settings_will_sync_online.
  ///
  /// In en, this message translates to:
  /// **'Will sync when online'**
  String get settings_will_sync_online;

  /// No description provided for @settings_updated_elsewhere.
  ///
  /// In en, this message translates to:
  /// **'This setting was updated on another device. Showing the newer value.'**
  String get settings_updated_elsewhere;

  /// No description provided for @settings_change_rejected.
  ///
  /// In en, this message translates to:
  /// **'This change could not be saved. Showing the saved value.'**
  String get settings_change_rejected;

  /// No description provided for @priv_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get priv_saved;

  /// No description provided for @priv_t_photo.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get priv_t_photo;

  /// No description provided for @priv_t_photo_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your profile picture'**
  String get priv_t_photo_sub;

  /// No description provided for @priv_t_name.
  ///
  /// In en, this message translates to:
  /// **'Real name'**
  String get priv_t_name;

  /// No description provided for @priv_t_name_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your full name'**
  String get priv_t_name_sub;

  /// No description provided for @priv_t_bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get priv_t_bio;

  /// No description provided for @priv_t_bio_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your bio on your profile'**
  String get priv_t_bio_sub;

  /// No description provided for @priv_t_age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get priv_t_age;

  /// No description provided for @priv_t_age_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your age on your profile'**
  String get priv_t_age_sub;

  /// No description provided for @priv_t_email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get priv_t_email;

  /// No description provided for @priv_t_email_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your email to others'**
  String get priv_t_email_sub;

  /// No description provided for @priv_t_phone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get priv_t_phone;

  /// No description provided for @priv_t_phone_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your phone number'**
  String get priv_t_phone_sub;

  /// No description provided for @priv_t_location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get priv_t_location;

  /// No description provided for @priv_t_location_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your general location'**
  String get priv_t_location_sub;

  /// No description provided for @priv_t_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends list'**
  String get priv_t_friends;

  /// No description provided for @priv_t_friends_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your friends publicly'**
  String get priv_t_friends_sub;

  /// No description provided for @priv_t_online.
  ///
  /// In en, this message translates to:
  /// **'Online status'**
  String get priv_t_online;

  /// No description provided for @priv_t_online_sub.
  ///
  /// In en, this message translates to:
  /// **'Show when you\'re online'**
  String get priv_t_online_sub;

  /// No description provided for @priv_t_activity.
  ///
  /// In en, this message translates to:
  /// **'Activity status'**
  String get priv_t_activity;

  /// No description provided for @priv_t_activity_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your recent activity'**
  String get priv_t_activity_sub;

  /// No description provided for @priv_t_checkins.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get priv_t_checkins;

  /// No description provided for @priv_t_checkins_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your venue check-ins'**
  String get priv_t_checkins_sub;

  /// No description provided for @priv_t_posts.
  ///
  /// In en, this message translates to:
  /// **'Posts to public'**
  String get priv_t_posts;

  /// No description provided for @priv_t_posts_sub.
  ///
  /// In en, this message translates to:
  /// **'Make your posts visible to everyone'**
  String get priv_t_posts_sub;

  /// No description provided for @priv_t_sports.
  ///
  /// In en, this message translates to:
  /// **'Sports profiles'**
  String get priv_t_sports;

  /// No description provided for @priv_t_sports_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your sports and skill levels'**
  String get priv_t_sports_sub;

  /// No description provided for @priv_t_history.
  ///
  /// In en, this message translates to:
  /// **'Game history'**
  String get priv_t_history;

  /// No description provided for @priv_t_history_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your past games'**
  String get priv_t_history_sub;

  /// No description provided for @priv_t_stats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get priv_t_stats;

  /// No description provided for @priv_t_stats_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your performance stats'**
  String get priv_t_stats_sub;

  /// No description provided for @priv_t_achievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get priv_t_achievements;

  /// No description provided for @priv_t_achievements_sub.
  ///
  /// In en, this message translates to:
  /// **'Show your earned achievements'**
  String get priv_t_achievements_sub;

  /// No description provided for @priv_t_indexing.
  ///
  /// In en, this message translates to:
  /// **'Search engine indexing'**
  String get priv_t_indexing;

  /// No description provided for @priv_t_indexing_sub.
  ///
  /// In en, this message translates to:
  /// **'Allow external services to find your profile'**
  String get priv_t_indexing_sub;

  /// No description provided for @priv_t_nearby.
  ///
  /// In en, this message translates to:
  /// **'Hide from nearby'**
  String get priv_t_nearby;

  /// No description provided for @priv_t_nearby_sub.
  ///
  /// In en, this message translates to:
  /// **'Don\'t appear in nearby player searches'**
  String get priv_t_nearby_sub;

  /// No description provided for @priv_t_tracking.
  ///
  /// In en, this message translates to:
  /// **'Location tracking'**
  String get priv_t_tracking;

  /// No description provided for @priv_t_tracking_sub.
  ///
  /// In en, this message translates to:
  /// **'Allow location-based features'**
  String get priv_t_tracking_sub;

  /// No description provided for @priv_t_recs.
  ///
  /// In en, this message translates to:
  /// **'Game recommendations'**
  String get priv_t_recs;

  /// No description provided for @priv_t_recs_sub.
  ///
  /// In en, this message translates to:
  /// **'Personalized game suggestions'**
  String get priv_t_recs_sub;

  /// No description provided for @priv_t_analytics.
  ///
  /// In en, this message translates to:
  /// **'Anonymous analytics'**
  String get priv_t_analytics;

  /// No description provided for @priv_t_analytics_sub.
  ///
  /// In en, this message translates to:
  /// **'Help improve the app'**
  String get priv_t_analytics_sub;

  /// No description provided for @priv_t_push.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get priv_t_push;

  /// No description provided for @priv_t_push_sub.
  ///
  /// In en, this message translates to:
  /// **'Receive push notifications on your device'**
  String get priv_t_push_sub;

  /// No description provided for @priv_t_mail.
  ///
  /// In en, this message translates to:
  /// **'Email notifications'**
  String get priv_t_mail;

  /// No description provided for @priv_t_mail_sub.
  ///
  /// In en, this message translates to:
  /// **'Receive notifications via email'**
  String get priv_t_mail_sub;

  /// No description provided for @appr_title.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appr_title;

  /// No description provided for @appr_group_theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get appr_group_theme;

  /// No description provided for @appr_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appr_light;

  /// No description provided for @appr_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appr_dark;

  /// No description provided for @appr_system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appr_system;

  /// No description provided for @appr_theme_applied.
  ///
  /// In en, this message translates to:
  /// **'{theme} theme'**
  String appr_theme_applied(String theme);

  /// No description provided for @appr_group_color.
  ///
  /// In en, this message translates to:
  /// **'Color theme'**
  String get appr_group_color;

  /// No description provided for @appr_group_color_note.
  ///
  /// In en, this message translates to:
  /// **'Apply one token set across the entire app'**
  String get appr_group_color_note;

  /// No description provided for @appr_color_use.
  ///
  /// In en, this message translates to:
  /// **'Use {name} tokens app-wide'**
  String appr_color_use(String name);

  /// No description provided for @appr_group_auto.
  ///
  /// In en, this message translates to:
  /// **'Automatic theme'**
  String get appr_group_auto;

  /// No description provided for @appr_group_auto_note.
  ///
  /// In en, this message translates to:
  /// **'Automatically switch between light and dark themes'**
  String get appr_group_auto_note;

  /// No description provided for @appr_auto_title.
  ///
  /// In en, this message translates to:
  /// **'Time-based theme'**
  String get appr_auto_title;

  /// No description provided for @appr_auto_sub.
  ///
  /// In en, this message translates to:
  /// **'Switch themes based on time of day'**
  String get appr_auto_sub;

  /// Label of the opt-in Settings > Appearance switch that turns on time-of-day theming.
  ///
  /// In en, this message translates to:
  /// **'Switch theme by time of day'**
  String get appr_auto_switch_label;

  /// State text shown when the time-of-day switch is off: the app follows the device appearance.
  ///
  /// In en, this message translates to:
  /// **'Match device'**
  String get appr_auto_match_device;

  /// No description provided for @appr_group_schedule.
  ///
  /// In en, this message translates to:
  /// **'Day & night schedule'**
  String get appr_group_schedule;

  /// No description provided for @appr_group_schedule_note.
  ///
  /// In en, this message translates to:
  /// **'Set when light and dark themes should activate'**
  String get appr_group_schedule_note;

  /// No description provided for @appr_day_title.
  ///
  /// In en, this message translates to:
  /// **'Day starts at'**
  String get appr_day_title;

  /// No description provided for @appr_day_sub.
  ///
  /// In en, this message translates to:
  /// **'Light theme will activate'**
  String get appr_day_sub;

  /// No description provided for @appr_night_title.
  ///
  /// In en, this message translates to:
  /// **'Night starts at'**
  String get appr_night_title;

  /// No description provided for @appr_night_sub.
  ///
  /// In en, this message translates to:
  /// **'Dark theme will activate'**
  String get appr_night_sub;

  /// No description provided for @region_title.
  ///
  /// In en, this message translates to:
  /// **'Language & region'**
  String get region_title;

  /// No description provided for @region_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get region_language;

  /// No description provided for @region_language_sub.
  ///
  /// In en, this message translates to:
  /// **'App and content language'**
  String get region_language_sub;

  /// No description provided for @region_language_updated.
  ///
  /// In en, this message translates to:
  /// **'Language updated'**
  String get region_language_updated;

  /// No description provided for @region_country.
  ///
  /// In en, this message translates to:
  /// **'App country'**
  String get region_country;

  /// No description provided for @region_country_sub.
  ///
  /// In en, this message translates to:
  /// **'Games, venues and currency'**
  String get region_country_sub;

  /// No description provided for @region_country_updated.
  ///
  /// In en, this message translates to:
  /// **'Country updated'**
  String get region_country_updated;

  /// No description provided for @region_lang_en.
  ///
  /// In en, this message translates to:
  /// **'English · English'**
  String get region_lang_en;

  /// No description provided for @region_lang_ar.
  ///
  /// In en, this message translates to:
  /// **'Arabic · العربية'**
  String get region_lang_ar;

  /// No description provided for @region_country_Egypt.
  ///
  /// In en, this message translates to:
  /// **'Egypt'**
  String get region_country_Egypt;

  /// No description provided for @region_country_UAE.
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates'**
  String get region_country_UAE;

  /// No description provided for @region_country_KSA.
  ///
  /// In en, this message translates to:
  /// **'Saudi Arabia'**
  String get region_country_KSA;

  /// No description provided for @region_country_Morocco.
  ///
  /// In en, this message translates to:
  /// **'Morocco'**
  String get region_country_Morocco;

  /// No description provided for @region_country_Qatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get region_country_Qatar;

  /// No description provided for @region_country_Global.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get region_country_Global;

  /// No description provided for @listing_set_location.
  ///
  /// In en, this message translates to:
  /// **'Set location'**
  String get listing_set_location;

  /// No description provided for @manual_location_cities_divider.
  ///
  /// In en, this message translates to:
  /// **'Cities'**
  String get manual_location_cities_divider;

  /// No description provided for @manual_location_areas_divider.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get manual_location_areas_divider;

  /// No description provided for @location_last_known_label.
  ///
  /// In en, this message translates to:
  /// **'{place} · Last known'**
  String location_last_known_label(String place);

  /// No description provided for @listing_search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get listing_search;

  /// No description provided for @listing_filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get listing_filters;

  /// No description provided for @listing_reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get listing_reset;

  /// No description provided for @listing_clear_all.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get listing_clear_all;

  /// No description provided for @listing_all_sports.
  ///
  /// In en, this message translates to:
  /// **'All sports'**
  String get listing_all_sports;

  /// No description provided for @listing_upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get listing_upcoming;

  /// No description provided for @listing_open_spots.
  ///
  /// In en, this message translates to:
  /// **'Open spots'**
  String get listing_open_spots;

  /// No description provided for @listing_sort_nearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get listing_sort_nearest;

  /// No description provided for @listing_sort_soonest.
  ///
  /// In en, this message translates to:
  /// **'Starting soonest'**
  String get listing_sort_soonest;

  /// No description provided for @listing_group_distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get listing_group_distance;

  /// No description provided for @listing_group_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get listing_group_date;

  /// No description provided for @listing_group_skill.
  ///
  /// In en, this message translates to:
  /// **'Skill level'**
  String get listing_group_skill;

  /// No description provided for @listing_group_availability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get listing_group_availability;

  /// No description provided for @listing_group_sort.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get listing_group_sort;

  /// No description provided for @listing_within_km.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String listing_within_km(int km);

  /// No description provided for @listing_any_distance.
  ///
  /// In en, this message translates to:
  /// **'Any distance'**
  String get listing_any_distance;

  /// No description provided for @listing_date_any.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get listing_date_any;

  /// No description provided for @listing_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get listing_today;

  /// No description provided for @listing_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get listing_tomorrow;

  /// No description provided for @listing_this_week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get listing_this_week;

  /// No description provided for @listing_distance_km.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String listing_distance_km(String km);

  /// No description provided for @listing_distance_m.
  ///
  /// In en, this message translates to:
  /// **'{meters} m'**
  String listing_distance_m(int meters);

  /// No description provided for @listing_no_charge.
  ///
  /// In en, this message translates to:
  /// **'no charge'**
  String get listing_no_charge;

  /// No description provided for @listing_share_game.
  ///
  /// In en, this message translates to:
  /// **'Share game'**
  String get listing_share_game;

  /// No description provided for @listing_favourite_add.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get listing_favourite_add;

  /// No description provided for @listing_favourite_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get listing_favourite_remove;

  /// No description provided for @listing_verified_host.
  ///
  /// In en, this message translates to:
  /// **'Verified host'**
  String get listing_verified_host;

  /// No description provided for @listing_duration_min.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String listing_duration_min(int minutes);

  /// No description provided for @listing_skill_all_levels.
  ///
  /// In en, this message translates to:
  /// **'All levels'**
  String get listing_skill_all_levels;

  /// No description provided for @listing_starts_soon.
  ///
  /// In en, this message translates to:
  /// **'Starts soon'**
  String get listing_starts_soon;

  /// No description provided for @listing_filters_open.
  ///
  /// In en, this message translates to:
  /// **'Open filters'**
  String get listing_filters_open;

  /// No description provided for @listing_games_empty_radius_window.
  ///
  /// In en, this message translates to:
  /// **'Nothing within {km} km {window}. Widen the date or sport.'**
  String listing_games_empty_radius_window(int km, String window);

  /// No description provided for @listing_games_empty_radius.
  ///
  /// In en, this message translates to:
  /// **'Nothing within {km} km. Widen the distance or sport.'**
  String listing_games_empty_radius(int km);

  /// No description provided for @listing_games_empty_window.
  ///
  /// In en, this message translates to:
  /// **'Nothing {window}. Widen the date or sport.'**
  String listing_games_empty_window(String window);

  /// No description provided for @listing_games_empty_fallback.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches these filters. Widen the date or sport.'**
  String get listing_games_empty_fallback;

  /// No description provided for @listing_window_today.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get listing_window_today;

  /// No description provided for @listing_window_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get listing_window_tomorrow;

  /// No description provided for @listing_window_days.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{in the next day} other{in the next {days} days}}'**
  String listing_window_days(int days);

  /// No description provided for @listing_window_weekend.
  ///
  /// In en, this message translates to:
  /// **'this weekend'**
  String get listing_window_weekend;

  /// No description provided for @listing_skill_beginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get listing_skill_beginner;

  /// No description provided for @listing_skill_intermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get listing_skill_intermediate;

  /// No description provided for @listing_skill_advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get listing_skill_advanced;

  /// No description provided for @listing_load_sports_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sports'**
  String get listing_load_sports_failed;

  /// No description provided for @listing_load_games_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load games'**
  String get listing_load_games_failed;

  /// No description provided for @listing_load_venues_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load venues'**
  String get listing_load_venues_failed;

  /// No description provided for @listing_games_filtered_title.
  ///
  /// In en, this message translates to:
  /// **'No games match your filters'**
  String get listing_games_filtered_title;

  /// No description provided for @listing_games_filtered_text.
  ///
  /// In en, this message translates to:
  /// **'Adjust or clear the filters.'**
  String get listing_games_filtered_text;

  /// No description provided for @listing_games_nearby_title.
  ///
  /// In en, this message translates to:
  /// **'No games found nearby.'**
  String get listing_games_nearby_title;

  /// No description provided for @listing_games_nearby_text.
  ///
  /// In en, this message translates to:
  /// **'Try widening your search radius in the filter.'**
  String get listing_games_nearby_text;

  /// No description provided for @listing_games_none_title.
  ///
  /// In en, this message translates to:
  /// **'No games yet'**
  String get listing_games_none_title;

  /// No description provided for @listing_games_none_text.
  ///
  /// In en, this message translates to:
  /// **'Be the first to create a game in your area!'**
  String get listing_games_none_text;

  /// No description provided for @listing_change_filters.
  ///
  /// In en, this message translates to:
  /// **'Change filters'**
  String get listing_change_filters;

  /// No description provided for @listing_created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get listing_created;

  /// No description provided for @listing_joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get listing_joined;

  /// No description provided for @listing_full.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get listing_full;

  /// No description provided for @listing_join_game.
  ///
  /// In en, this message translates to:
  /// **'Join game'**
  String get listing_join_game;

  /// No description provided for @listing_on_waitlist.
  ///
  /// In en, this message translates to:
  /// **'On waitlist'**
  String get listing_on_waitlist;

  /// No description provided for @listing_request_sent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get listing_request_sent;

  /// No description provided for @listing_spots_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left} other{{count} spots left}}'**
  String listing_spots_left(int count);

  /// No description provided for @listing_spots_almost_full.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left · almost full} other{{count} spots left · almost full}}'**
  String listing_spots_almost_full(int count);

  /// No description provided for @listing_players_in.
  ///
  /// In en, this message translates to:
  /// **'{joined} of {total} players in'**
  String listing_players_in(int joined, int total);

  /// No description provided for @listing_show_games.
  ///
  /// In en, this message translates to:
  /// **'Show {count} games'**
  String listing_show_games(int count);

  /// No description provided for @listing_show_games_plain.
  ///
  /// In en, this message translates to:
  /// **'Show games'**
  String get listing_show_games_plain;

  /// No description provided for @listing_show_venues.
  ///
  /// In en, this message translates to:
  /// **'Show venues'**
  String get listing_show_venues;

  /// No description provided for @listing_unit_day.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get listing_unit_day;

  /// No description provided for @listing_unit_days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get listing_unit_days;

  /// No description provided for @listing_unit_hour.
  ///
  /// In en, this message translates to:
  /// **'hour'**
  String get listing_unit_hour;

  /// No description provided for @listing_unit_hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get listing_unit_hours;

  /// No description provided for @listing_unit_min.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get listing_unit_min;

  /// No description provided for @listing_saved_venues.
  ///
  /// In en, this message translates to:
  /// **'Saved venues'**
  String get listing_saved_venues;

  /// No description provided for @listing_add_venue.
  ///
  /// In en, this message translates to:
  /// **'Add venue'**
  String get listing_add_venue;

  /// No description provided for @listing_venues_none_title.
  ///
  /// In en, this message translates to:
  /// **'No venues found'**
  String get listing_venues_none_title;

  /// No description provided for @listing_venues_none_text.
  ///
  /// In en, this message translates to:
  /// **'Try selecting a different sport.'**
  String get listing_venues_none_text;

  /// No description provided for @listing_venues_radius_text.
  ///
  /// In en, this message translates to:
  /// **'No venues within {km} km — try widening your search radius.'**
  String listing_venues_radius_text(int km);

  /// No description provided for @listing_starting_from.
  ///
  /// In en, this message translates to:
  /// **'Starting from'**
  String get listing_starting_from;

  /// No description provided for @listing_view_venue.
  ///
  /// In en, this message translates to:
  /// **'View venue'**
  String get listing_view_venue;

  /// No description provided for @listing_save_venue.
  ///
  /// In en, this message translates to:
  /// **'Save venue'**
  String get listing_save_venue;

  /// No description provided for @listing_remove_saved.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get listing_remove_saved;

  /// No description provided for @listing_indoor.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get listing_indoor;

  /// No description provided for @listing_outdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get listing_outdoor;

  /// No description provided for @listing_distance_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Distance unavailable'**
  String get listing_distance_unavailable;

  /// No description provided for @listing_km_away.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String listing_km_away(String distance);

  /// No description provided for @listing_free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get listing_free;

  /// No description provided for @listing_price_per_hour.
  ///
  /// In en, this message translates to:
  /// **'AED {amount} / hour'**
  String listing_price_per_hour(String amount);

  /// No description provided for @location_change_title.
  ///
  /// In en, this message translates to:
  /// **'Change location'**
  String get location_change_title;

  /// No description provided for @location_search_areas.
  ///
  /// In en, this message translates to:
  /// **'Search areas…'**
  String get location_search_areas;

  /// No description provided for @location_use_current.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get location_use_current;

  /// No description provided for @location_detecting.
  ///
  /// In en, this message translates to:
  /// **'Detecting…'**
  String get location_detecting;

  /// No description provided for @location_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get location_saved;

  /// No description provided for @location_add.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get location_add;

  /// No description provided for @location_no_areas.
  ///
  /// In en, this message translates to:
  /// **'No areas match \"{query}\"'**
  String location_no_areas(String query);

  /// No description provided for @location_access_required.
  ///
  /// In en, this message translates to:
  /// **'Location access required'**
  String get location_access_required;

  /// No description provided for @location_permission_denied_forever.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied. Open Settings to enable it.'**
  String get location_permission_denied_forever;

  /// No description provided for @location_open_settings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get location_open_settings;

  /// No description provided for @location_enable_services.
  ///
  /// In en, this message translates to:
  /// **'Please enable location services'**
  String get location_enable_services;

  /// No description provided for @location_permission_denied.
  ///
  /// In en, this message translates to:
  /// **'Location permission denied'**
  String get location_permission_denied;

  /// No description provided for @location_timeout.
  ///
  /// In en, this message translates to:
  /// **'Could not get location — try again'**
  String get location_timeout;

  /// No description provided for @listing_skill_any.
  ///
  /// In en, this message translates to:
  /// **'Any skill'**
  String get listing_skill_any;

  /// No description provided for @home_upcoming_title.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get home_upcoming_title;

  /// No description provided for @home_upcoming_title_count.
  ///
  /// In en, this message translates to:
  /// **'Upcoming · {count}'**
  String home_upcoming_title_count(int count);

  /// No description provided for @home_upcoming_strip_count.
  ///
  /// In en, this message translates to:
  /// **'{count} upcoming'**
  String home_upcoming_strip_count(int count);

  /// No description provided for @home_upcoming_more.
  ///
  /// In en, this message translates to:
  /// **'{count} more this week'**
  String home_upcoming_more(int count);

  /// No description provided for @home_upcoming_show_less.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get home_upcoming_show_less;

  /// No description provided for @home_upcoming_hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get home_upcoming_hide;

  /// No description provided for @home_upcoming_see_all.
  ///
  /// In en, this message translates to:
  /// **'See all {count} upcoming'**
  String home_upcoming_see_all(int count);

  /// No description provided for @home_upcoming_day.
  ///
  /// In en, this message translates to:
  /// **'day'**
  String get home_upcoming_day;

  /// No description provided for @home_upcoming_days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get home_upcoming_days;

  /// No description provided for @home_upcoming_hour.
  ///
  /// In en, this message translates to:
  /// **'hour'**
  String get home_upcoming_hour;

  /// No description provided for @home_upcoming_hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get home_upcoming_hours;

  /// No description provided for @home_upcoming_min.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get home_upcoming_min;

  /// No description provided for @home_upcoming_in_days.
  ///
  /// In en, this message translates to:
  /// **'in {days}d'**
  String home_upcoming_in_days(int days);

  /// No description provided for @home_upcoming_in_hours.
  ///
  /// In en, this message translates to:
  /// **'in {hours}h {minutes}m'**
  String home_upcoming_in_hours(int hours, int minutes);

  /// No description provided for @home_upcoming_in_minutes.
  ///
  /// In en, this message translates to:
  /// **'in {minutes}m'**
  String home_upcoming_in_minutes(int minutes);

  /// No description provided for @home_post_options_title.
  ///
  /// In en, this message translates to:
  /// **'Post options'**
  String get home_post_options_title;

  /// No description provided for @home_post_options_by.
  ///
  /// In en, this message translates to:
  /// **'Posted by {name}'**
  String home_post_options_by(String name);

  /// No description provided for @home_post_report.
  ///
  /// In en, this message translates to:
  /// **'Report post'**
  String get home_post_report;

  /// No description provided for @home_post_report_note.
  ///
  /// In en, this message translates to:
  /// **'Tell us what is wrong with this post'**
  String get home_post_report_note;

  /// No description provided for @home_post_block.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get home_post_block;

  /// No description provided for @home_post_age_seconds.
  ///
  /// In en, this message translates to:
  /// **'{n}s'**
  String home_post_age_seconds(int n);

  /// No description provided for @home_post_age_minutes.
  ///
  /// In en, this message translates to:
  /// **'{n}m'**
  String home_post_age_minutes(int n);

  /// No description provided for @home_post_age_hours.
  ///
  /// In en, this message translates to:
  /// **'{n}h'**
  String home_post_age_hours(int n);

  /// No description provided for @home_post_age_days.
  ///
  /// In en, this message translates to:
  /// **'{n}d'**
  String home_post_age_days(int n);

  /// No description provided for @home_post_action_like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get home_post_action_like;

  /// No description provided for @home_post_action_vibe.
  ///
  /// In en, this message translates to:
  /// **'Vibe'**
  String get home_post_action_vibe;

  /// No description provided for @home_post_action_reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get home_post_action_reply;

  /// No description provided for @home_post_action_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get home_post_action_share;

  /// No description provided for @home_post_action_more.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get home_post_action_more;

  /// No description provided for @home_post_pending_review.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get home_post_pending_review;

  /// No description provided for @home_vibe_title.
  ///
  /// In en, this message translates to:
  /// **'What\'s the vibe?'**
  String get home_vibe_title;

  /// No description provided for @home_location_title.
  ///
  /// In en, this message translates to:
  /// **'Change location'**
  String get home_location_title;

  /// No description provided for @home_location_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get home_location_done;

  /// No description provided for @home_location_search.
  ///
  /// In en, this message translates to:
  /// **'Search area, street or city'**
  String get home_location_search;

  /// No description provided for @home_location_use_current.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get home_location_use_current;

  /// No description provided for @home_location_add.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get home_location_add;

  /// No description provided for @home_location_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get home_location_cancel;

  /// No description provided for @home_location_search_venues.
  ///
  /// In en, this message translates to:
  /// **'Search venues and areas'**
  String get home_location_search_venues;

  /// No description provided for @home_location_recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get home_location_recent;

  /// No description provided for @home_location_no_match.
  ///
  /// In en, this message translates to:
  /// **'No areas match \"{query}\"'**
  String home_location_no_match(String query);

  /// No description provided for @blocked_accounts_note.
  ///
  /// In en, this message translates to:
  /// **'Manage users you\'ve blocked from contacting you.'**
  String get blocked_accounts_note;

  /// No description provided for @blocked_accounts_empty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone.'**
  String get blocked_accounts_empty;

  /// No description provided for @blocked_accounts_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your blocked accounts.'**
  String get blocked_accounts_load_failed;

  /// No description provided for @blocked_accounts_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get blocked_accounts_unknown;

  /// No description provided for @blocked_accounts_unblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get blocked_accounts_unblock;

  /// No description provided for @blocked_accounts_unblocked.
  ///
  /// In en, this message translates to:
  /// **'Unblocked'**
  String get blocked_accounts_unblocked;

  /// No description provided for @blocked_accounts_unblock_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t unblock this account. Try again.'**
  String get blocked_accounts_unblock_failed;

  /// No description provided for @notif_settings_push.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get notif_settings_push;

  /// No description provided for @notif_settings_push_sub.
  ///
  /// In en, this message translates to:
  /// **'Receive push notifications on your device'**
  String get notif_settings_push_sub;

  /// No description provided for @notif_settings_email.
  ///
  /// In en, this message translates to:
  /// **'Email notifications'**
  String get notif_settings_email;

  /// No description provided for @notif_settings_email_sub.
  ///
  /// In en, this message translates to:
  /// **'Receive notifications via email'**
  String get notif_settings_email_sub;

  /// No description provided for @notif_settings_sms.
  ///
  /// In en, this message translates to:
  /// **'SMS notifications'**
  String get notif_settings_sms;

  /// No description provided for @notif_settings_sms_sub.
  ///
  /// In en, this message translates to:
  /// **'Receive important updates via SMS'**
  String get notif_settings_sms_sub;

  /// No description provided for @notif_settings_quiet_header.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notif_settings_quiet_header;

  /// No description provided for @notif_settings_quiet_mute.
  ///
  /// In en, this message translates to:
  /// **'Mute during quiet hours'**
  String get notif_settings_quiet_mute;

  /// No description provided for @notif_settings_quiet_mute_off.
  ///
  /// In en, this message translates to:
  /// **'Pause push notifications overnight'**
  String get notif_settings_quiet_mute_off;

  /// No description provided for @notif_settings_quiet_mute_on.
  ///
  /// In en, this message translates to:
  /// **'No push between {start} and {end}'**
  String notif_settings_quiet_mute_on(String start, String end);

  /// No description provided for @notif_settings_quiet_start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get notif_settings_quiet_start;

  /// No description provided for @notif_settings_quiet_end.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get notif_settings_quiet_end;

  /// No description provided for @notif_settings_quiet_urgent.
  ///
  /// In en, this message translates to:
  /// **'Allow urgent notifications'**
  String get notif_settings_quiet_urgent;

  /// No description provided for @notif_settings_quiet_urgent_sub.
  ///
  /// In en, this message translates to:
  /// **'High-priority alerts still come through during quiet hours'**
  String get notif_settings_quiet_urgent_sub;

  /// No description provided for @notif_settings_quiet_all.
  ///
  /// In en, this message translates to:
  /// **'Allow all notifications'**
  String get notif_settings_quiet_all;

  /// No description provided for @notif_settings_quiet_all_sub.
  ///
  /// In en, this message translates to:
  /// **'Every push still comes through during quiet hours'**
  String get notif_settings_quiet_all_sub;

  /// No description provided for @notif_settings_group_game.
  ///
  /// In en, this message translates to:
  /// **'Game notifications'**
  String get notif_settings_group_game;

  /// No description provided for @notif_settings_group_social.
  ///
  /// In en, this message translates to:
  /// **'Social notifications'**
  String get notif_settings_group_social;

  /// No description provided for @notif_settings_group_connections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get notif_settings_group_connections;

  /// No description provided for @notif_settings_kind_game_invites.
  ///
  /// In en, this message translates to:
  /// **'Game invites & requests'**
  String get notif_settings_kind_game_invites;

  /// No description provided for @notif_settings_kind_game_invites_sub.
  ///
  /// In en, this message translates to:
  /// **'Invites, join requests, approvals'**
  String get notif_settings_kind_game_invites_sub;

  /// No description provided for @notif_settings_kind_game_reminders.
  ///
  /// In en, this message translates to:
  /// **'Game reminders'**
  String get notif_settings_kind_game_reminders;

  /// No description provided for @notif_settings_kind_game_reminders_sub.
  ///
  /// In en, this message translates to:
  /// **'Reminders for upcoming games'**
  String get notif_settings_kind_game_reminders_sub;

  /// No description provided for @notif_settings_kind_game_updates.
  ///
  /// In en, this message translates to:
  /// **'Game updates'**
  String get notif_settings_kind_game_updates;

  /// No description provided for @notif_settings_kind_game_updates_sub.
  ///
  /// In en, this message translates to:
  /// **'Changes, waitlist promotions, players joining'**
  String get notif_settings_kind_game_updates_sub;

  /// No description provided for @notif_settings_kind_booking.
  ///
  /// In en, this message translates to:
  /// **'Booking payments'**
  String get notif_settings_kind_booking;

  /// No description provided for @notif_settings_kind_booking_sub.
  ///
  /// In en, this message translates to:
  /// **'When a booking needs payment'**
  String get notif_settings_kind_booking_sub;

  /// No description provided for @notif_settings_kind_likes.
  ///
  /// In en, this message translates to:
  /// **'Likes & reactions'**
  String get notif_settings_kind_likes;

  /// No description provided for @notif_settings_kind_likes_sub.
  ///
  /// In en, this message translates to:
  /// **'Likes and reactions on your content'**
  String get notif_settings_kind_likes_sub;

  /// No description provided for @notif_settings_kind_comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get notif_settings_kind_comments;

  /// No description provided for @notif_settings_kind_comments_sub.
  ///
  /// In en, this message translates to:
  /// **'Comments on your posts'**
  String get notif_settings_kind_comments_sub;

  /// No description provided for @notif_settings_kind_mentions.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get notif_settings_kind_mentions;

  /// No description provided for @notif_settings_kind_mentions_sub.
  ///
  /// In en, this message translates to:
  /// **'When someone mentions you'**
  String get notif_settings_kind_mentions_sub;

  /// No description provided for @notif_settings_kind_followers.
  ///
  /// In en, this message translates to:
  /// **'New followers'**
  String get notif_settings_kind_followers;

  /// No description provided for @notif_settings_kind_followers_sub.
  ///
  /// In en, this message translates to:
  /// **'When someone follows you'**
  String get notif_settings_kind_followers_sub;

  /// No description provided for @notif_settings_kind_friends.
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get notif_settings_kind_friends;

  /// No description provided for @notif_settings_kind_friends_sub.
  ///
  /// In en, this message translates to:
  /// **'New and accepted friend requests'**
  String get notif_settings_kind_friends_sub;

  /// No description provided for @notif_settings_kind_squads.
  ///
  /// In en, this message translates to:
  /// **'Squad invites'**
  String get notif_settings_kind_squads;

  /// No description provided for @notif_settings_kind_squads_sub.
  ///
  /// In en, this message translates to:
  /// **'Invites to join a squad'**
  String get notif_settings_kind_squads_sub;

  /// No description provided for @notif_settings_kind_meetups.
  ///
  /// In en, this message translates to:
  /// **'Meetup invites'**
  String get notif_settings_kind_meetups;

  /// No description provided for @notif_settings_kind_meetups_sub.
  ///
  /// In en, this message translates to:
  /// **'Invites and players joining meetups'**
  String get notif_settings_kind_meetups_sub;

  /// No description provided for @notif_settings_kind_meetup_rsvps.
  ///
  /// In en, this message translates to:
  /// **'Meetup RSVPs'**
  String get notif_settings_kind_meetup_rsvps;

  /// No description provided for @notif_settings_kind_meetup_rsvps_sub.
  ///
  /// In en, this message translates to:
  /// **'When someone RSVPs to a meetup you host'**
  String get notif_settings_kind_meetup_rsvps_sub;

  /// No description provided for @notif_settings_kind_meetup_requests.
  ///
  /// In en, this message translates to:
  /// **'Meetup join requests'**
  String get notif_settings_kind_meetup_requests;

  /// No description provided for @notif_settings_kind_meetup_requests_sub.
  ///
  /// In en, this message translates to:
  /// **'When someone asks to join a meetup you host'**
  String get notif_settings_kind_meetup_requests_sub;

  /// No description provided for @notif_settings_kind_meetup_approved.
  ///
  /// In en, this message translates to:
  /// **'Meetup request approved'**
  String get notif_settings_kind_meetup_approved;

  /// No description provided for @notif_settings_kind_meetup_approved_sub.
  ///
  /// In en, this message translates to:
  /// **'When a host approves your request to join'**
  String get notif_settings_kind_meetup_approved_sub;

  /// No description provided for @notif_settings_kind_meetup_declined.
  ///
  /// In en, this message translates to:
  /// **'Meetup request declined'**
  String get notif_settings_kind_meetup_declined;

  /// No description provided for @notif_settings_kind_meetup_declined_sub.
  ///
  /// In en, this message translates to:
  /// **'When a host declines your request to join'**
  String get notif_settings_kind_meetup_declined_sub;

  /// No description provided for @notif_settings_kind_meetup_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Meetup cancelled'**
  String get notif_settings_kind_meetup_cancelled;

  /// No description provided for @notif_settings_kind_meetup_cancelled_sub.
  ///
  /// In en, this message translates to:
  /// **'When a meetup you joined is cancelled'**
  String get notif_settings_kind_meetup_cancelled_sub;

  /// No description provided for @notif_settings_update_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your settings. Try again.'**
  String get notif_settings_update_failed;

  /// No description provided for @notif_settings_categories_header.
  ///
  /// In en, this message translates to:
  /// **'What reaches you'**
  String get notif_settings_categories_header;

  /// No description provided for @notif_settings_channel_in_app.
  ///
  /// In en, this message translates to:
  /// **'In-app'**
  String get notif_settings_channel_in_app;

  /// No description provided for @notif_settings_channel_push.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get notif_settings_channel_push;

  /// No description provided for @notif_settings_cat_social.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get notif_settings_cat_social;

  /// No description provided for @notif_settings_cat_social_sub.
  ///
  /// In en, this message translates to:
  /// **'New followers, likes, comments and mentions'**
  String get notif_settings_cat_social_sub;

  /// No description provided for @notif_settings_cat_messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notif_settings_cat_messages;

  /// No description provided for @notif_settings_cat_messages_sub.
  ///
  /// In en, this message translates to:
  /// **'Direct and group chats'**
  String get notif_settings_cat_messages_sub;

  /// No description provided for @notif_settings_cat_games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get notif_settings_cat_games;

  /// No description provided for @notif_settings_cat_games_sub.
  ///
  /// In en, this message translates to:
  /// **'Invites, changes, waitlist and results'**
  String get notif_settings_cat_games_sub;

  /// No description provided for @notif_settings_cat_meetups.
  ///
  /// In en, this message translates to:
  /// **'Meetups'**
  String get notif_settings_cat_meetups;

  /// No description provided for @notif_settings_cat_meetups_sub.
  ///
  /// In en, this message translates to:
  /// **'RSVPs, requests and changes'**
  String get notif_settings_cat_meetups_sub;

  /// No description provided for @notif_settings_cat_system.
  ///
  /// In en, this message translates to:
  /// **'Rewards & announcements'**
  String get notif_settings_cat_system;

  /// No description provided for @notif_settings_cat_system_sub.
  ///
  /// In en, this message translates to:
  /// **'Shown in the app only'**
  String get notif_settings_cat_system_sub;

  /// No description provided for @notif_settings_cat_security.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get notif_settings_cat_security;

  /// No description provided for @notif_settings_cat_security_sub.
  ///
  /// In en, this message translates to:
  /// **'Sign-ins and account changes. Always on.'**
  String get notif_settings_cat_security_sub;

  /// No description provided for @notif_settings_always_on.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get notif_settings_always_on;

  /// No description provided for @notif_settings_os_denied_title.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Dabbler'**
  String get notif_settings_os_denied_title;

  /// No description provided for @notif_settings_os_denied_body.
  ///
  /// In en, this message translates to:
  /// **'Turn them on in your phone\'s settings to get push notifications. In-app notifications still work.'**
  String get notif_settings_os_denied_body;

  /// No description provided for @notif_settings_open_settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get notif_settings_open_settings;

  /// No description provided for @notif_settings_preview_header.
  ///
  /// In en, this message translates to:
  /// **'Message previews'**
  String get notif_settings_preview_header;

  /// No description provided for @notif_settings_preview_full.
  ///
  /// In en, this message translates to:
  /// **'Sender name + message'**
  String get notif_settings_preview_full;

  /// No description provided for @notif_settings_preview_name.
  ///
  /// In en, this message translates to:
  /// **'Sender name only'**
  String get notif_settings_preview_name;

  /// No description provided for @notif_settings_preview_sample.
  ///
  /// In en, this message translates to:
  /// **'Sample push'**
  String get notif_settings_preview_sample;

  /// No description provided for @notif_settings_preview_sample_sender.
  ///
  /// In en, this message translates to:
  /// **'Layla'**
  String get notif_settings_preview_sample_sender;

  /// No description provided for @notif_settings_preview_sample_message.
  ///
  /// In en, this message translates to:
  /// **'Running 5 min late, save me a bib'**
  String get notif_settings_preview_sample_message;

  /// No description provided for @notif_settings_preview_sample_hidden.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get notif_settings_preview_sample_hidden;

  /// No description provided for @notif_settings_preview_note.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s lock-screen setting still applies. If it hides previews, you\'ll see “Dabbler · Notification”.'**
  String get notif_settings_preview_note;

  /// No description provided for @notif_settings_quiet_toggle_off.
  ///
  /// In en, this message translates to:
  /// **'Off · notifications arrive as normal'**
  String get notif_settings_quiet_toggle_off;

  /// No description provided for @notif_settings_quiet_toggle_on.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end} · pushes arrive silently'**
  String notif_settings_quiet_toggle_on(String start, String end);

  /// No description provided for @notif_settings_quiet_from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get notif_settings_quiet_from;

  /// No description provided for @notif_settings_quiet_to.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get notif_settings_quiet_to;

  /// No description provided for @notif_settings_quiet_note.
  ///
  /// In en, this message translates to:
  /// **'Uses your phone\'s time zone and time format. Pushes arrive silently. These still alert you: a cancellation, a time or venue change, being removed, a waitlist promotion, reminders and security notices. Likes, comments and other social updates never break through.'**
  String get notif_settings_quiet_note;

  /// No description provided for @notif_settings_quiet_invalid.
  ///
  /// In en, this message translates to:
  /// **'Start and end can\'t be the same time.'**
  String get notif_settings_quiet_invalid;

  /// No description provided for @notif_settings_quiet_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notif_settings_quiet_save;

  /// No description provided for @notif_settings_quiet_saved.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours saved'**
  String get notif_settings_quiet_saved;

  /// No description provided for @notif_settings_reminders_header.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get notif_settings_reminders_header;

  /// No description provided for @notif_settings_reminders_going.
  ///
  /// In en, this message translates to:
  /// **'Games and meetups you\'re going to'**
  String get notif_settings_reminders_going;

  /// No description provided for @notif_settings_reminders_going_sub.
  ///
  /// In en, this message translates to:
  /// **'Times use the event\'s local time.'**
  String get notif_settings_reminders_going_sub;

  /// No description provided for @notif_settings_reminders_interested.
  ///
  /// In en, this message translates to:
  /// **'Meetups you\'re interested in'**
  String get notif_settings_reminders_interested;

  /// No description provided for @notif_settings_reminders_interested_sub.
  ///
  /// In en, this message translates to:
  /// **'Same reminders as Going. They stop if you choose Not going.'**
  String get notif_settings_reminders_interested_sub;

  /// No description provided for @notif_settings_rung_24h.
  ///
  /// In en, this message translates to:
  /// **'24 hours before'**
  String get notif_settings_rung_24h;

  /// No description provided for @notif_settings_rung_morning.
  ///
  /// In en, this message translates to:
  /// **'{time} on the day'**
  String notif_settings_rung_morning(String time);

  /// No description provided for @notif_settings_rung_morning_sub.
  ///
  /// In en, this message translates to:
  /// **'Only when it is more than 2 hours before the start'**
  String get notif_settings_rung_morning_sub;

  /// No description provided for @notif_settings_rung_morning_interested_sub.
  ///
  /// In en, this message translates to:
  /// **'“Confirm your attendance”'**
  String get notif_settings_rung_morning_interested_sub;

  /// No description provided for @notif_settings_rung_2h.
  ///
  /// In en, this message translates to:
  /// **'2 hours before'**
  String get notif_settings_rung_2h;

  /// No description provided for @notif_settings_rung_30m.
  ///
  /// In en, this message translates to:
  /// **'30 minutes before'**
  String get notif_settings_rung_30m;

  /// No description provided for @notif_settings_muted_header.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get notif_settings_muted_header;

  /// No description provided for @notif_settings_muted_kinds.
  ///
  /// In en, this message translates to:
  /// **'Notification types'**
  String get notif_settings_muted_kinds;

  /// No description provided for @notif_settings_muted_conversations.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get notif_settings_muted_conversations;

  /// No description provided for @notif_settings_muted_empty_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing muted'**
  String get notif_settings_muted_empty_title;

  /// No description provided for @notif_settings_muted_empty_body.
  ///
  /// In en, this message translates to:
  /// **'What you turn off from a notification or a conversation shows up here.'**
  String get notif_settings_muted_empty_body;

  /// No description provided for @notif_settings_muted_kind_sub.
  ///
  /// In en, this message translates to:
  /// **'From “Turn off notifications like this”'**
  String get notif_settings_muted_kind_sub;

  /// No description provided for @notif_settings_muted_kind_other.
  ///
  /// In en, this message translates to:
  /// **'Other notifications'**
  String get notif_settings_muted_kind_other;

  /// No description provided for @notif_settings_muted_conversation_fallback.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get notif_settings_muted_conversation_fallback;

  /// No description provided for @notif_settings_unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get notif_settings_unmute;

  /// No description provided for @notif_settings_unmuted.
  ///
  /// In en, this message translates to:
  /// **'{name} unmuted'**
  String notif_settings_unmuted(String name);

  /// No description provided for @notif_settings_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get notif_settings_undo;

  /// No description provided for @notif_settings_security_mute_refused.
  ///
  /// In en, this message translates to:
  /// **'Security notices can\'t be turned off.'**
  String get notif_settings_security_mute_refused;

  /// No description provided for @notif_settings_save_rejected.
  ///
  /// In en, this message translates to:
  /// **'That change wasn\'t saved. Your previous setting is back.'**
  String get notif_settings_save_rejected;

  /// No description provided for @game_prefs_title.
  ///
  /// In en, this message translates to:
  /// **'Game preferences'**
  String get game_prefs_title;

  /// No description provided for @game_prefs_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get game_prefs_save;

  /// No description provided for @game_prefs_saved.
  ///
  /// In en, this message translates to:
  /// **'Game preferences saved'**
  String get game_prefs_saved;

  /// No description provided for @game_prefs_types_header.
  ///
  /// In en, this message translates to:
  /// **'Preferred game types'**
  String get game_prefs_types_header;

  /// No description provided for @game_prefs_types_note.
  ///
  /// In en, this message translates to:
  /// **'Select the types of games you enjoy most'**
  String get game_prefs_types_note;

  /// No description provided for @game_prefs_type_pickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup games'**
  String get game_prefs_type_pickup;

  /// No description provided for @game_prefs_type_pickup_sub.
  ///
  /// In en, this message translates to:
  /// **'Casual games with other players'**
  String get game_prefs_type_pickup_sub;

  /// No description provided for @game_prefs_type_tournaments.
  ///
  /// In en, this message translates to:
  /// **'Tournaments'**
  String get game_prefs_type_tournaments;

  /// No description provided for @game_prefs_type_tournaments_sub.
  ///
  /// In en, this message translates to:
  /// **'Competitive organized events'**
  String get game_prefs_type_tournaments_sub;

  /// No description provided for @game_prefs_type_practice.
  ///
  /// In en, this message translates to:
  /// **'Practice sessions'**
  String get game_prefs_type_practice;

  /// No description provided for @game_prefs_type_practice_sub.
  ///
  /// In en, this message translates to:
  /// **'Skill development and training'**
  String get game_prefs_type_practice_sub;

  /// No description provided for @game_prefs_type_leagues.
  ///
  /// In en, this message translates to:
  /// **'Leagues'**
  String get game_prefs_type_leagues;

  /// No description provided for @game_prefs_type_leagues_sub.
  ///
  /// In en, this message translates to:
  /// **'Season-long competitions'**
  String get game_prefs_type_leagues_sub;

  /// No description provided for @game_prefs_type_friendly.
  ///
  /// In en, this message translates to:
  /// **'Friendly matches'**
  String get game_prefs_type_friendly;

  /// No description provided for @game_prefs_type_friendly_sub.
  ///
  /// In en, this message translates to:
  /// **'Non-competitive social games'**
  String get game_prefs_type_friendly_sub;

  /// No description provided for @game_prefs_type_camps.
  ///
  /// In en, this message translates to:
  /// **'Training camps'**
  String get game_prefs_type_camps;

  /// No description provided for @game_prefs_type_camps_sub.
  ///
  /// In en, this message translates to:
  /// **'Intensive skill workshops'**
  String get game_prefs_type_camps_sub;

  /// No description provided for @game_prefs_duration_header.
  ///
  /// In en, this message translates to:
  /// **'Game duration'**
  String get game_prefs_duration_header;

  /// No description provided for @game_prefs_duration_note.
  ///
  /// In en, this message translates to:
  /// **'How long do you prefer games to last?'**
  String get game_prefs_duration_note;

  /// No description provided for @game_prefs_duration_short.
  ///
  /// In en, this message translates to:
  /// **'Short games'**
  String get game_prefs_duration_short;

  /// No description provided for @game_prefs_duration_short_sub.
  ///
  /// In en, this message translates to:
  /// **'30-60 minutes'**
  String get game_prefs_duration_short_sub;

  /// No description provided for @game_prefs_duration_medium.
  ///
  /// In en, this message translates to:
  /// **'Medium games'**
  String get game_prefs_duration_medium;

  /// No description provided for @game_prefs_duration_medium_sub.
  ///
  /// In en, this message translates to:
  /// **'60-90 minutes'**
  String get game_prefs_duration_medium_sub;

  /// No description provided for @game_prefs_duration_long.
  ///
  /// In en, this message translates to:
  /// **'Long games'**
  String get game_prefs_duration_long;

  /// No description provided for @game_prefs_duration_long_sub.
  ///
  /// In en, this message translates to:
  /// **'90+ minutes'**
  String get game_prefs_duration_long_sub;

  /// No description provided for @game_prefs_duration_flexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible duration'**
  String get game_prefs_duration_flexible;

  /// No description provided for @game_prefs_duration_flexible_sub.
  ///
  /// In en, this message translates to:
  /// **'Any duration'**
  String get game_prefs_duration_flexible_sub;

  /// No description provided for @game_prefs_duration_custom.
  ///
  /// In en, this message translates to:
  /// **'Custom duration range'**
  String get game_prefs_duration_custom;

  /// No description provided for @game_prefs_duration_min.
  ///
  /// In en, this message translates to:
  /// **'Min duration'**
  String get game_prefs_duration_min;

  /// No description provided for @game_prefs_duration_max.
  ///
  /// In en, this message translates to:
  /// **'Max duration'**
  String get game_prefs_duration_max;

  /// No description provided for @game_prefs_minutes_hint.
  ///
  /// In en, this message translates to:
  /// **'{value} min'**
  String game_prefs_minutes_hint(String value);

  /// No description provided for @game_prefs_minutes_suffix.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get game_prefs_minutes_suffix;

  /// No description provided for @game_prefs_team_header.
  ///
  /// In en, this message translates to:
  /// **'Team size'**
  String get game_prefs_team_header;

  /// No description provided for @game_prefs_team_note.
  ///
  /// In en, this message translates to:
  /// **'What team sizes do you prefer?'**
  String get game_prefs_team_note;

  /// No description provided for @game_prefs_team_flexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible team size'**
  String get game_prefs_team_flexible;

  /// No description provided for @game_prefs_team_flexible_sub.
  ///
  /// In en, this message translates to:
  /// **'Open to various team sizes'**
  String get game_prefs_team_flexible_sub;

  /// No description provided for @game_prefs_team_preferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred team size: {low} - {high} players'**
  String game_prefs_team_preferred(String low, String high);

  /// No description provided for @game_prefs_team_min_label.
  ///
  /// In en, this message translates to:
  /// **'2 players'**
  String get game_prefs_team_min_label;

  /// No description provided for @game_prefs_team_max_label.
  ///
  /// In en, this message translates to:
  /// **'22 players'**
  String get game_prefs_team_max_label;

  /// No description provided for @game_prefs_level_header.
  ///
  /// In en, this message translates to:
  /// **'Competition level'**
  String get game_prefs_level_header;

  /// No description provided for @game_prefs_level_note.
  ///
  /// In en, this message translates to:
  /// **'What level of competition do you prefer?'**
  String get game_prefs_level_note;

  /// No description provided for @game_prefs_level_casual.
  ///
  /// In en, this message translates to:
  /// **'Casual'**
  String get game_prefs_level_casual;

  /// No description provided for @game_prefs_level_casual_sub.
  ///
  /// In en, this message translates to:
  /// **'Just for fun, relaxed atmosphere'**
  String get game_prefs_level_casual_sub;

  /// No description provided for @game_prefs_level_recreational.
  ///
  /// In en, this message translates to:
  /// **'Recreational'**
  String get game_prefs_level_recreational;

  /// No description provided for @game_prefs_level_recreational_sub.
  ///
  /// In en, this message translates to:
  /// **'Friendly competition, moderate intensity'**
  String get game_prefs_level_recreational_sub;

  /// No description provided for @game_prefs_level_competitive.
  ///
  /// In en, this message translates to:
  /// **'Competitive'**
  String get game_prefs_level_competitive;

  /// No description provided for @game_prefs_level_competitive_sub.
  ///
  /// In en, this message translates to:
  /// **'Serious competition, high intensity'**
  String get game_prefs_level_competitive_sub;

  /// No description provided for @game_prefs_level_professional.
  ///
  /// In en, this message translates to:
  /// **'Professional'**
  String get game_prefs_level_professional;

  /// No description provided for @game_prefs_level_professional_sub.
  ///
  /// In en, this message translates to:
  /// **'Elite level competition'**
  String get game_prefs_level_professional_sub;

  /// No description provided for @game_prefs_equipment_header.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get game_prefs_equipment_header;

  /// No description provided for @game_prefs_equipment_note.
  ///
  /// In en, this message translates to:
  /// **'What are your equipment needs?'**
  String get game_prefs_equipment_note;

  /// No description provided for @game_prefs_equipment_own.
  ///
  /// In en, this message translates to:
  /// **'I have my own equipment'**
  String get game_prefs_equipment_own;

  /// No description provided for @game_prefs_equipment_own_sub.
  ///
  /// In en, this message translates to:
  /// **'You can bring your own gear'**
  String get game_prefs_equipment_own_sub;

  /// No description provided for @game_prefs_equipment_provide.
  ///
  /// In en, this message translates to:
  /// **'I can provide equipment for others'**
  String get game_prefs_equipment_provide;

  /// No description provided for @game_prefs_equipment_provide_sub.
  ///
  /// In en, this message translates to:
  /// **'You can share equipment with teammates'**
  String get game_prefs_equipment_provide_sub;

  /// No description provided for @game_prefs_equipment_need.
  ///
  /// In en, this message translates to:
  /// **'I need equipment provided'**
  String get game_prefs_equipment_need;

  /// No description provided for @game_prefs_equipment_need_sub.
  ///
  /// In en, this message translates to:
  /// **'Equipment should be available at the venue'**
  String get game_prefs_equipment_need_sub;

  /// No description provided for @game_prefs_equipment_types.
  ///
  /// In en, this message translates to:
  /// **'Equipment types'**
  String get game_prefs_equipment_types;

  /// No description provided for @game_prefs_equipment_ball.
  ///
  /// In en, this message translates to:
  /// **'Ball'**
  String get game_prefs_equipment_ball;

  /// No description provided for @game_prefs_equipment_gear.
  ///
  /// In en, this message translates to:
  /// **'Protective gear'**
  String get game_prefs_equipment_gear;

  /// No description provided for @game_prefs_equipment_uniforms.
  ///
  /// In en, this message translates to:
  /// **'Uniforms'**
  String get game_prefs_equipment_uniforms;

  /// No description provided for @game_prefs_equipment_goals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get game_prefs_equipment_goals;

  /// No description provided for @game_prefs_equipment_nets.
  ///
  /// In en, this message translates to:
  /// **'Nets'**
  String get game_prefs_equipment_nets;

  /// No description provided for @game_prefs_equipment_markers.
  ///
  /// In en, this message translates to:
  /// **'Markers'**
  String get game_prefs_equipment_markers;

  /// No description provided for @game_prefs_referee_header.
  ///
  /// In en, this message translates to:
  /// **'Referee'**
  String get game_prefs_referee_header;

  /// No description provided for @game_prefs_referee_note.
  ///
  /// In en, this message translates to:
  /// **'How do you prefer games to be officiated?'**
  String get game_prefs_referee_note;

  /// No description provided for @game_prefs_referee_prefer.
  ///
  /// In en, this message translates to:
  /// **'Prefer games with a referee'**
  String get game_prefs_referee_prefer;

  /// No description provided for @game_prefs_referee_prefer_sub.
  ///
  /// In en, this message translates to:
  /// **'Official referee for fair play'**
  String get game_prefs_referee_prefer_sub;

  /// No description provided for @game_prefs_referee_can.
  ///
  /// In en, this message translates to:
  /// **'I can referee games'**
  String get game_prefs_referee_can;

  /// No description provided for @game_prefs_referee_can_sub.
  ///
  /// In en, this message translates to:
  /// **'You\'re qualified to officiate'**
  String get game_prefs_referee_can_sub;

  /// No description provided for @game_prefs_referee_strict.
  ///
  /// In en, this message translates to:
  /// **'Strict rule enforcement'**
  String get game_prefs_referee_strict;

  /// No description provided for @game_prefs_referee_strict_sub.
  ///
  /// In en, this message translates to:
  /// **'Games should follow official rules closely'**
  String get game_prefs_referee_strict_sub;

  /// No description provided for @composer_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get composer_cancel;

  /// No description provided for @composer_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get composer_confirm;

  /// No description provided for @composer_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get composer_clear;

  /// No description provided for @composer_none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get composer_none;

  /// No description provided for @composer_select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get composer_select;

  /// No description provided for @composer_tap_to_change.
  ///
  /// In en, this message translates to:
  /// **'Tap to change.'**
  String get composer_tap_to_change;

  /// No description provided for @composer_create_post.
  ///
  /// In en, this message translates to:
  /// **'Create post'**
  String get composer_create_post;

  /// No description provided for @composer_post_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t post. Please try again.'**
  String get composer_post_failed;

  /// No description provided for @composer_post_cta.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get composer_post_cta;

  /// No description provided for @composer_you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get composer_you;

  /// No description provided for @composer_post_as.
  ///
  /// In en, this message translates to:
  /// **'Post As'**
  String get composer_post_as;

  /// No description provided for @composer_switch_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to switch profile'**
  String get composer_switch_failed;

  /// No description provided for @composer_body_hint.
  ///
  /// In en, this message translates to:
  /// **'What\'s on your mind? Use #hashtags'**
  String get composer_body_hint;

  /// No description provided for @composer_add_media.
  ///
  /// In en, this message translates to:
  /// **'Add media'**
  String get composer_add_media;

  /// No description provided for @composer_add_vibe.
  ///
  /// In en, this message translates to:
  /// **'Add vibe'**
  String get composer_add_vibe;

  /// No description provided for @composer_add_sport.
  ///
  /// In en, this message translates to:
  /// **'Add sport'**
  String get composer_add_sport;

  /// No description provided for @composer_add_location.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get composer_add_location;

  /// No description provided for @composer_link_game.
  ///
  /// In en, this message translates to:
  /// **'Link a game'**
  String get composer_link_game;

  /// No description provided for @composer_add_more_media.
  ///
  /// In en, this message translates to:
  /// **'Add more media'**
  String get composer_add_more_media;

  /// No description provided for @composer_remove_media.
  ///
  /// In en, this message translates to:
  /// **'Remove media'**
  String get composer_remove_media;

  /// No description provided for @composer_allow_reposts.
  ///
  /// In en, this message translates to:
  /// **'Allow reposts'**
  String get composer_allow_reposts;

  /// No description provided for @composer_allow_reposts_sub.
  ///
  /// In en, this message translates to:
  /// **'Others can share this post'**
  String get composer_allow_reposts_sub;

  /// No description provided for @composer_pin.
  ///
  /// In en, this message translates to:
  /// **'Pin to profile'**
  String get composer_pin;

  /// No description provided for @composer_pin_sub.
  ///
  /// In en, this message translates to:
  /// **'Keep at the top of your profile'**
  String get composer_pin_sub;

  /// No description provided for @composer_expiry.
  ///
  /// In en, this message translates to:
  /// **'Set expiry'**
  String get composer_expiry;

  /// No description provided for @composer_expiry_sub.
  ///
  /// In en, this message translates to:
  /// **'Auto-hides after date'**
  String get composer_expiry_sub;

  /// No description provided for @composer_who_can_see.
  ///
  /// In en, this message translates to:
  /// **'Who can see this?'**
  String get composer_who_can_see;

  /// No description provided for @composer_which_sport.
  ///
  /// In en, this message translates to:
  /// **'Which sport?'**
  String get composer_which_sport;

  /// No description provided for @composer_kind_of_post.
  ///
  /// In en, this message translates to:
  /// **'What kind of post?'**
  String get composer_kind_of_post;

  /// No description provided for @composer_link_a_game.
  ///
  /// In en, this message translates to:
  /// **'Link a game'**
  String get composer_link_a_game;

  /// No description provided for @composer_location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get composer_location;

  /// No description provided for @composer_add_media_title.
  ///
  /// In en, this message translates to:
  /// **'Add media'**
  String get composer_add_media_title;

  /// No description provided for @composer_take_photo.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get composer_take_photo;

  /// No description provided for @composer_choose_gallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get composer_choose_gallery;

  /// No description provided for @composer_search_gifs.
  ///
  /// In en, this message translates to:
  /// **'Search GIFs'**
  String get composer_search_gifs;

  /// No description provided for @composer_powered_giphy.
  ///
  /// In en, this message translates to:
  /// **'Powered by GIPHY'**
  String get composer_powered_giphy;

  /// No description provided for @composer_vis_public.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get composer_vis_public;

  /// No description provided for @composer_vis_followers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get composer_vis_followers;

  /// No description provided for @composer_vis_circle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get composer_vis_circle;

  /// No description provided for @composer_vis_squad.
  ///
  /// In en, this message translates to:
  /// **'Squad'**
  String get composer_vis_squad;

  /// No description provided for @composer_vis_private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get composer_vis_private;

  /// No description provided for @composer_vis_link.
  ///
  /// In en, this message translates to:
  /// **'Link Only'**
  String get composer_vis_link;

  /// No description provided for @composer_vis_public_sub.
  ///
  /// In en, this message translates to:
  /// **'Anyone can see this post'**
  String get composer_vis_public_sub;

  /// No description provided for @composer_vis_followers_sub.
  ///
  /// In en, this message translates to:
  /// **'Only your followers can see this'**
  String get composer_vis_followers_sub;

  /// No description provided for @composer_vis_circle_sub.
  ///
  /// In en, this message translates to:
  /// **'Shared with a specific circle'**
  String get composer_vis_circle_sub;

  /// No description provided for @composer_vis_squad_sub.
  ///
  /// In en, this message translates to:
  /// **'Shared with your squad'**
  String get composer_vis_squad_sub;

  /// No description provided for @composer_vis_private_sub.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this'**
  String get composer_vis_private_sub;

  /// No description provided for @composer_vis_link_sub.
  ///
  /// In en, this message translates to:
  /// **'Only people with the link can see this'**
  String get composer_vis_link_sub;

  /// No description provided for @composer_type_moment.
  ///
  /// In en, this message translates to:
  /// **'Moment'**
  String get composer_type_moment;

  /// No description provided for @composer_type_dab.
  ///
  /// In en, this message translates to:
  /// **'Dab'**
  String get composer_type_dab;

  /// No description provided for @composer_type_kickin.
  ///
  /// In en, this message translates to:
  /// **'Kick-in'**
  String get composer_type_kickin;

  /// No description provided for @composer_type_moment_sub.
  ///
  /// In en, this message translates to:
  /// **'A quick snapshot of right now'**
  String get composer_type_moment_sub;

  /// No description provided for @composer_type_dab_sub.
  ///
  /// In en, this message translates to:
  /// **'Share what you\'re vibing with'**
  String get composer_type_dab_sub;

  /// No description provided for @composer_type_kickin_sub.
  ///
  /// In en, this message translates to:
  /// **'Invite others to join in'**
  String get composer_type_kickin_sub;

  /// No description provided for @composer_vibe_search.
  ///
  /// In en, this message translates to:
  /// **'Search vibes'**
  String get composer_vibe_search;

  /// No description provided for @composer_vibe_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load vibes'**
  String get composer_vibe_failed;

  /// No description provided for @composer_vibe_none.
  ///
  /// In en, this message translates to:
  /// **'No vibes match that search'**
  String get composer_vibe_none;

  /// No description provided for @composer_sports_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sports'**
  String get composer_sports_failed;

  /// No description provided for @composer_sports_none.
  ///
  /// In en, this message translates to:
  /// **'No sports available'**
  String get composer_sports_none;

  /// No description provided for @composer_venue_search.
  ///
  /// In en, this message translates to:
  /// **'Search venues...'**
  String get composer_venue_search;

  /// No description provided for @composer_type_location.
  ///
  /// In en, this message translates to:
  /// **'Type a location'**
  String get composer_type_location;

  /// No description provided for @composer_use_location.
  ///
  /// In en, this message translates to:
  /// **'Use this location'**
  String get composer_use_location;

  /// No description provided for @composer_search_failed.
  ///
  /// In en, this message translates to:
  /// **'Search failed'**
  String get composer_search_failed;

  /// No description provided for @composer_no_venues.
  ///
  /// In en, this message translates to:
  /// **'No venues found'**
  String get composer_no_venues;

  /// No description provided for @composer_venue.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get composer_venue;

  /// No description provided for @composer_venue_hint.
  ///
  /// In en, this message translates to:
  /// **'Search for a venue or type a location'**
  String get composer_venue_hint;

  /// No description provided for @composer_games_search.
  ///
  /// In en, this message translates to:
  /// **'Search games by title...'**
  String get composer_games_search;

  /// No description provided for @composer_no_games.
  ///
  /// In en, this message translates to:
  /// **'No games found'**
  String get composer_no_games;

  /// No description provided for @composer_untitled_game.
  ///
  /// In en, this message translates to:
  /// **'Untitled Game'**
  String get composer_untitled_game;

  /// No description provided for @composer_games_hint.
  ///
  /// In en, this message translates to:
  /// **'Search for a game to link to your post'**
  String get composer_games_hint;

  /// No description provided for @game_create.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get game_create;

  /// No description provided for @game_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit Game'**
  String get game_edit;

  /// No description provided for @game_save_changes.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get game_save_changes;

  /// No description provided for @game_sport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get game_sport;

  /// No description provided for @game_format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get game_format;

  /// No description provided for @game_format_sub.
  ///
  /// In en, this message translates to:
  /// **'Game format'**
  String get game_format_sub;

  /// No description provided for @game_select_sport_first.
  ///
  /// In en, this message translates to:
  /// **'Pick a sport first'**
  String get game_select_sport_first;

  /// No description provided for @game_select_format.
  ///
  /// In en, this message translates to:
  /// **'Select format'**
  String get game_select_format;

  /// No description provided for @game_venue_sub.
  ///
  /// In en, this message translates to:
  /// **'Where to play'**
  String get game_venue_sub;

  /// No description provided for @game_date_time.
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get game_date_time;

  /// No description provided for @game_date_time_sub.
  ///
  /// In en, this message translates to:
  /// **'When is the game'**
  String get game_date_time_sub;

  /// No description provided for @game_duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get game_duration;

  /// No description provided for @game_duration_sub.
  ///
  /// In en, this message translates to:
  /// **'How long it runs'**
  String get game_duration_sub;

  /// No description provided for @game_join_policy.
  ///
  /// In en, this message translates to:
  /// **'Join policy'**
  String get game_join_policy;

  /// No description provided for @game_join_open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get game_join_open;

  /// No description provided for @game_join_request.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get game_join_request;

  /// No description provided for @game_join_invite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get game_join_invite;

  /// No description provided for @game_join_link.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get game_join_link;

  /// No description provided for @game_visibility.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get game_visibility;

  /// No description provided for @game_skill_level.
  ///
  /// In en, this message translates to:
  /// **'Skill level'**
  String get game_skill_level;

  /// No description provided for @game_skill_sub.
  ///
  /// In en, this message translates to:
  /// **'Player experience'**
  String get game_skill_sub;

  /// No description provided for @game_any_level.
  ///
  /// In en, this message translates to:
  /// **'Any level'**
  String get game_any_level;

  /// No description provided for @game_players.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get game_players;

  /// No description provided for @game_players_sub.
  ///
  /// In en, this message translates to:
  /// **'Min and max players'**
  String get game_players_sub;

  /// No description provided for @game_fewer_min.
  ///
  /// In en, this message translates to:
  /// **'Fewer minimum players'**
  String get game_fewer_min;

  /// No description provided for @game_more_min.
  ///
  /// In en, this message translates to:
  /// **'More minimum players'**
  String get game_more_min;

  /// No description provided for @game_fewer_max.
  ///
  /// In en, this message translates to:
  /// **'Fewer maximum players'**
  String get game_fewer_max;

  /// No description provided for @game_more_max.
  ///
  /// In en, this message translates to:
  /// **'More maximum players'**
  String get game_more_max;

  /// No description provided for @game_waitlist.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get game_waitlist;

  /// No description provided for @game_waitlist_sub.
  ///
  /// In en, this message translates to:
  /// **'Let players queue when full'**
  String get game_waitlist_sub;

  /// No description provided for @game_spectators.
  ///
  /// In en, this message translates to:
  /// **'Spectators'**
  String get game_spectators;

  /// No description provided for @game_spectators_sub.
  ///
  /// In en, this message translates to:
  /// **'Allow spectators to watch'**
  String get game_spectators_sub;

  /// No description provided for @game_details.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get game_details;

  /// No description provided for @game_title_hint.
  ///
  /// In en, this message translates to:
  /// **'Game title'**
  String get game_title_hint;

  /// No description provided for @game_note_hint.
  ///
  /// In en, this message translates to:
  /// **'Add a note for players...'**
  String get game_note_hint;

  /// No description provided for @game_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get game_date;

  /// No description provided for @game_time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get game_time;

  /// No description provided for @game_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get game_today;

  /// No description provided for @game_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get game_tomorrow;

  /// No description provided for @game_select_venue.
  ///
  /// In en, this message translates to:
  /// **'Select Venue'**
  String get game_select_venue;

  /// No description provided for @game_select_format_title.
  ///
  /// In en, this message translates to:
  /// **'Select Format'**
  String get game_select_format_title;

  /// No description provided for @game_no_formats.
  ///
  /// In en, this message translates to:
  /// **'No formats available'**
  String get game_no_formats;

  /// No description provided for @game_no_matches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get game_no_matches;

  /// No description provided for @game_skill_beginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get game_skill_beginner;

  /// No description provided for @game_skill_intermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get game_skill_intermediate;

  /// No description provided for @game_skill_advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get game_skill_advanced;

  /// No description provided for @game_skill_pro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get game_skill_pro;

  /// No description provided for @game_skill_beginner_sub.
  ///
  /// In en, this message translates to:
  /// **'Just getting started'**
  String get game_skill_beginner_sub;

  /// No description provided for @game_skill_intermediate_sub.
  ///
  /// In en, this message translates to:
  /// **'Plays regularly'**
  String get game_skill_intermediate_sub;

  /// No description provided for @game_skill_advanced_sub.
  ///
  /// In en, this message translates to:
  /// **'Competitive level'**
  String get game_skill_advanced_sub;

  /// No description provided for @game_skill_pro_sub.
  ///
  /// In en, this message translates to:
  /// **'Elite / professional'**
  String get game_skill_pro_sub;

  /// No description provided for @post_detail_title.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get post_detail_title;

  /// No description provided for @post_detail_more.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get post_detail_more;

  /// No description provided for @post_detail_follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get post_detail_follow;

  /// No description provided for @post_detail_following.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get post_detail_following;

  /// No description provided for @post_detail_anonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous'**
  String get post_detail_anonymous;

  /// No description provided for @post_detail_no_replies.
  ///
  /// In en, this message translates to:
  /// **'No replies yet'**
  String get post_detail_no_replies;

  /// No description provided for @post_detail_first_reply.
  ///
  /// In en, this message translates to:
  /// **'Be the first to reply.'**
  String get post_detail_first_reply;

  /// No description provided for @post_detail_reply_hint.
  ///
  /// In en, this message translates to:
  /// **'Post your reply…'**
  String get post_detail_reply_hint;

  /// No description provided for @post_detail_reply_to_hint.
  ///
  /// In en, this message translates to:
  /// **'Reply…'**
  String get post_detail_reply_to_hint;

  /// No description provided for @post_detail_add_image.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get post_detail_add_image;

  /// No description provided for @post_detail_add_location.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get post_detail_add_location;

  /// No description provided for @post_detail_send_reply.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get post_detail_send_reply;

  /// No description provided for @post_detail_reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get post_detail_reply;

  /// No description provided for @post_detail_add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get post_detail_add;

  /// No description provided for @post_detail_hide_replies.
  ///
  /// In en, this message translates to:
  /// **'Hide replies'**
  String get post_detail_hide_replies;

  /// No description provided for @post_detail_view_replies.
  ///
  /// In en, this message translates to:
  /// **'View replies'**
  String get post_detail_view_replies;

  /// No description provided for @post_detail_copy_link.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get post_detail_copy_link;

  /// No description provided for @post_detail_link_copied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get post_detail_link_copied;

  /// No description provided for @post_detail_delete_post.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get post_detail_delete_post;

  /// No description provided for @post_detail_delete_reply.
  ///
  /// In en, this message translates to:
  /// **'Delete reply'**
  String get post_detail_delete_reply;

  /// No description provided for @post_detail_report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get post_detail_report;

  /// No description provided for @post_detail_edited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get post_detail_edited;

  /// No description provided for @post_detail_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not load post'**
  String get post_detail_failed;

  /// No description provided for @post_detail_replies_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not load replies'**
  String get post_detail_replies_failed;

  /// No description provided for @post_detail_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get post_detail_retry;

  /// No description provided for @post_detail_remove_image.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get post_detail_remove_image;

  /// No description provided for @post_detail_remove_gif.
  ///
  /// In en, this message translates to:
  /// **'Remove GIF'**
  String get post_detail_remove_gif;

  /// No description provided for @post_detail_remove_location.
  ///
  /// In en, this message translates to:
  /// **'Remove location'**
  String get post_detail_remove_location;

  /// No description provided for @post_detail_image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get post_detail_image;

  /// No description provided for @post_detail_org.
  ///
  /// In en, this message translates to:
  /// **'Org'**
  String get post_detail_org;

  /// No description provided for @post_detail_player.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get post_detail_player;

  /// No description provided for @post_detail_replies_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reply} other{{count} replies}}'**
  String post_detail_replies_count(int count);

  /// No description provided for @post_detail_views.
  ///
  /// In en, this message translates to:
  /// **'{count} views'**
  String post_detail_views(String count);

  /// No description provided for @post_detail_replying_to.
  ///
  /// In en, this message translates to:
  /// **'Replying to'**
  String get post_detail_replying_to;

  /// No description provided for @post_detail_cancel_reply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get post_detail_cancel_reply;

  /// No description provided for @contact_title.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contact_title;

  /// No description provided for @contact_intro_title.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get contact_intro_title;

  /// No description provided for @contact_intro_message.
  ///
  /// In en, this message translates to:
  /// **'Send us a message and we\'ll get back to you as soon as possible.'**
  String get contact_intro_message;

  /// No description provided for @contact_section.
  ///
  /// In en, this message translates to:
  /// **'Contact information'**
  String get contact_section;

  /// No description provided for @contact_email.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get contact_email;

  /// No description provided for @contact_category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get contact_category;

  /// No description provided for @contact_subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get contact_subject;

  /// No description provided for @contact_message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get contact_message;

  /// No description provided for @contact_send.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get contact_send;

  /// No description provided for @contact_cat_general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get contact_cat_general;

  /// No description provided for @contact_cat_account.
  ///
  /// In en, this message translates to:
  /// **'Account issues'**
  String get contact_cat_account;

  /// No description provided for @contact_cat_technical.
  ///
  /// In en, this message translates to:
  /// **'Technical problem'**
  String get contact_cat_technical;

  /// No description provided for @contact_cat_billing.
  ///
  /// In en, this message translates to:
  /// **'Payment & billing'**
  String get contact_cat_billing;

  /// No description provided for @contact_cat_feature.
  ///
  /// In en, this message translates to:
  /// **'Feature request'**
  String get contact_cat_feature;

  /// No description provided for @contact_cat_abuse.
  ///
  /// In en, this message translates to:
  /// **'Report abuse'**
  String get contact_cat_abuse;

  /// No description provided for @contact_cat_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy concern'**
  String get contact_cat_privacy;

  /// No description provided for @contact_cat_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get contact_cat_other;

  /// No description provided for @contact_err_email_required.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get contact_err_email_required;

  /// No description provided for @contact_err_email_invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get contact_err_email_invalid;

  /// No description provided for @contact_err_subject_required.
  ///
  /// In en, this message translates to:
  /// **'Please enter a subject'**
  String get contact_err_subject_required;

  /// No description provided for @contact_err_message_required.
  ///
  /// In en, this message translates to:
  /// **'Please enter your message'**
  String get contact_err_message_required;

  /// No description provided for @contact_err_message_short.
  ///
  /// In en, this message translates to:
  /// **'Message must be at least 10 characters long'**
  String get contact_err_message_short;

  /// No description provided for @support_mail_ready_title.
  ///
  /// In en, this message translates to:
  /// **'Press send in your mail app'**
  String get support_mail_ready_title;

  /// No description provided for @support_mail_ready.
  ///
  /// In en, this message translates to:
  /// **'Your message is ready there. If nothing opened, write to {email}.'**
  String support_mail_ready(String email);

  /// No description provided for @support_mail_no_app_title.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open a mail app'**
  String get support_mail_no_app_title;

  /// No description provided for @support_mail_no_app.
  ///
  /// In en, this message translates to:
  /// **'Write to us at {email}. What you wrote is still here.'**
  String support_mail_no_app(String email);

  /// No description provided for @support_mail_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get support_mail_copy;

  /// No description provided for @support_mail_copied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get support_mail_copied;

  /// No description provided for @support_mail_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get support_mail_ok;

  /// No description provided for @bug_title.
  ///
  /// In en, this message translates to:
  /// **'Report a bug'**
  String get bug_title;

  /// No description provided for @bug_intro_title.
  ///
  /// In en, this message translates to:
  /// **'Found a bug?'**
  String get bug_intro_title;

  /// No description provided for @bug_intro_message.
  ///
  /// In en, this message translates to:
  /// **'Help us improve by reporting any issues you encounter. The more details you provide, the faster we can fix it.'**
  String get bug_intro_message;

  /// No description provided for @bug_details.
  ///
  /// In en, this message translates to:
  /// **'Bug details'**
  String get bug_details;

  /// No description provided for @bug_category.
  ///
  /// In en, this message translates to:
  /// **'Bug category'**
  String get bug_category;

  /// No description provided for @bug_severity.
  ///
  /// In en, this message translates to:
  /// **'Severity level'**
  String get bug_severity;

  /// No description provided for @bug_field_title.
  ///
  /// In en, this message translates to:
  /// **'Bug title'**
  String get bug_field_title;

  /// No description provided for @bug_field_title_hint.
  ///
  /// In en, this message translates to:
  /// **'Brief description of the issue'**
  String get bug_field_title_hint;

  /// No description provided for @bug_field_description.
  ///
  /// In en, this message translates to:
  /// **'Detailed description'**
  String get bug_field_description;

  /// No description provided for @bug_field_description_hint.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened and what you expected to happen'**
  String get bug_field_description_hint;

  /// No description provided for @bug_field_steps.
  ///
  /// In en, this message translates to:
  /// **'Steps to reproduce'**
  String get bug_field_steps;

  /// No description provided for @bug_field_steps_hint.
  ///
  /// In en, this message translates to:
  /// **'1. Go to...\n2. Tap on...\n3. See the error'**
  String get bug_field_steps_hint;

  /// No description provided for @bug_cat_general.
  ///
  /// In en, this message translates to:
  /// **'General bug'**
  String get bug_cat_general;

  /// No description provided for @bug_cat_ui.
  ///
  /// In en, this message translates to:
  /// **'UI / visual issue'**
  String get bug_cat_ui;

  /// No description provided for @bug_cat_performance.
  ///
  /// In en, this message translates to:
  /// **'Performance issue'**
  String get bug_cat_performance;

  /// No description provided for @bug_cat_crash.
  ///
  /// In en, this message translates to:
  /// **'Crash / freeze'**
  String get bug_cat_crash;

  /// No description provided for @bug_cat_login.
  ///
  /// In en, this message translates to:
  /// **'Login / authentication'**
  String get bug_cat_login;

  /// No description provided for @bug_cat_profile.
  ///
  /// In en, this message translates to:
  /// **'Profile / settings'**
  String get bug_cat_profile;

  /// No description provided for @bug_cat_games.
  ///
  /// In en, this message translates to:
  /// **'Games / activities'**
  String get bug_cat_games;

  /// No description provided for @bug_cat_notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get bug_cat_notifications;

  /// No description provided for @bug_cat_social.
  ///
  /// In en, this message translates to:
  /// **'Social features'**
  String get bug_cat_social;

  /// No description provided for @bug_cat_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get bug_cat_other;

  /// No description provided for @bug_sev_low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get bug_sev_low;

  /// No description provided for @bug_sev_medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get bug_sev_medium;

  /// No description provided for @bug_sev_high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get bug_sev_high;

  /// No description provided for @bug_sev_critical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get bug_sev_critical;

  /// No description provided for @bug_additional.
  ///
  /// In en, this message translates to:
  /// **'Additional information'**
  String get bug_additional;

  /// No description provided for @bug_include_device.
  ///
  /// In en, this message translates to:
  /// **'Include device information'**
  String get bug_include_device;

  /// No description provided for @bug_include_device_sub.
  ///
  /// In en, this message translates to:
  /// **'App version and platform'**
  String get bug_include_device_sub;

  /// No description provided for @bug_device_heading.
  ///
  /// In en, this message translates to:
  /// **'Device information to include:'**
  String get bug_device_heading;

  /// No description provided for @bug_device_platform.
  ///
  /// In en, this message translates to:
  /// **'Platform: {value}'**
  String bug_device_platform(String value);

  /// No description provided for @bug_device_app_version.
  ///
  /// In en, this message translates to:
  /// **'App version: {value}'**
  String bug_device_app_version(String value);

  /// No description provided for @bug_platform_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get bug_platform_unknown;

  /// No description provided for @bug_platform_web.
  ///
  /// In en, this message translates to:
  /// **'Web'**
  String get bug_platform_web;

  /// No description provided for @bug_err_email_required.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get bug_err_email_required;

  /// No description provided for @bug_err_title_required.
  ///
  /// In en, this message translates to:
  /// **'Please enter a bug title'**
  String get bug_err_title_required;

  /// No description provided for @bug_err_description_required.
  ///
  /// In en, this message translates to:
  /// **'Please describe the bug'**
  String get bug_err_description_required;

  /// No description provided for @bug_err_description_short.
  ///
  /// In en, this message translates to:
  /// **'Please provide more details (at least 20 characters)'**
  String get bug_err_description_short;

  /// No description provided for @bug_err_steps_required.
  ///
  /// In en, this message translates to:
  /// **'Please provide steps to reproduce the bug'**
  String get bug_err_steps_required;

  /// No description provided for @bug_submit.
  ///
  /// In en, this message translates to:
  /// **'Submit bug report'**
  String get bug_submit;

  /// No description provided for @sports_prefs_title.
  ///
  /// In en, this message translates to:
  /// **'Sports preferences'**
  String get sports_prefs_title;

  /// No description provided for @sports_prefs_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get sports_prefs_save;

  /// No description provided for @sports_prefs_create_game.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get sports_prefs_create_game;

  /// No description provided for @sports_prefs_my_sports.
  ///
  /// In en, this message translates to:
  /// **'My sports'**
  String get sports_prefs_my_sports;

  /// No description provided for @sports_prefs_my_sports_note.
  ///
  /// In en, this message translates to:
  /// **'Enable sports you want to play and set your skill level'**
  String get sports_prefs_my_sports_note;

  /// No description provided for @sports_prefs_general.
  ///
  /// In en, this message translates to:
  /// **'General preferences'**
  String get sports_prefs_general;

  /// No description provided for @sports_prefs_auto_join.
  ///
  /// In en, this message translates to:
  /// **'Auto-join compatible games'**
  String get sports_prefs_auto_join;

  /// No description provided for @sports_prefs_auto_join_sub.
  ///
  /// In en, this message translates to:
  /// **'Automatically join games that match your preferences'**
  String get sports_prefs_auto_join_sub;

  /// No description provided for @sports_prefs_location.
  ///
  /// In en, this message translates to:
  /// **'Use location for recommendations'**
  String get sports_prefs_location;

  /// No description provided for @sports_prefs_location_sub.
  ///
  /// In en, this message translates to:
  /// **'Find games near your current location'**
  String get sports_prefs_location_sub;

  /// No description provided for @sports_prefs_flexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible timing'**
  String get sports_prefs_flexible;

  /// No description provided for @sports_prefs_flexible_sub.
  ///
  /// In en, this message translates to:
  /// **'Show games with flexible start times'**
  String get sports_prefs_flexible_sub;

  /// No description provided for @sports_prefs_disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get sports_prefs_disabled;

  /// No description provided for @sports_prefs_skill_level.
  ///
  /// In en, this message translates to:
  /// **'Skill level'**
  String get sports_prefs_skill_level;

  /// No description provided for @sports_prefs_position.
  ///
  /// In en, this message translates to:
  /// **'Preferred position'**
  String get sports_prefs_position;

  /// No description provided for @sports_prefs_level_beginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get sports_prefs_level_beginner;

  /// No description provided for @sports_prefs_level_intermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get sports_prefs_level_intermediate;

  /// No description provided for @sports_prefs_level_advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get sports_prefs_level_advanced;

  /// No description provided for @sports_prefs_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your sports.'**
  String get sports_prefs_load_failed;

  /// No description provided for @sports_prefs_saved.
  ///
  /// In en, this message translates to:
  /// **'Sports preferences saved'**
  String get sports_prefs_saved;

  /// No description provided for @sports_prefs_save_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your sports. Try again.'**
  String get sports_prefs_save_failed;

  /// No description provided for @sports_prefs_enable_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add this sport. Try again.'**
  String get sports_prefs_enable_failed;

  /// No description provided for @sports_prefs_remove_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove this sport. Try again.'**
  String get sports_prefs_remove_failed;

  /// No description provided for @sports_prefs_need_one.
  ///
  /// In en, this message translates to:
  /// **'You must have at least one sport enabled'**
  String get sports_prefs_need_one;

  /// No description provided for @sports_prefs_remove_title.
  ///
  /// In en, this message translates to:
  /// **'Remove {sport}?'**
  String sports_prefs_remove_title(String sport);

  /// No description provided for @sports_prefs_remove_body.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove {sport} from your profile?'**
  String sports_prefs_remove_body(String sport);

  /// No description provided for @sports_prefs_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sports_prefs_cancel;

  /// No description provided for @sports_prefs_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get sports_prefs_remove;

  /// No description provided for @sports_pos_goalkeeper.
  ///
  /// In en, this message translates to:
  /// **'Goalkeeper'**
  String get sports_pos_goalkeeper;

  /// No description provided for @sports_pos_defender.
  ///
  /// In en, this message translates to:
  /// **'Defender'**
  String get sports_pos_defender;

  /// No description provided for @sports_pos_midfielder.
  ///
  /// In en, this message translates to:
  /// **'Midfielder'**
  String get sports_pos_midfielder;

  /// No description provided for @sports_pos_forward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get sports_pos_forward;

  /// No description provided for @sports_pos_point_guard.
  ///
  /// In en, this message translates to:
  /// **'Point Guard'**
  String get sports_pos_point_guard;

  /// No description provided for @sports_pos_shooting_guard.
  ///
  /// In en, this message translates to:
  /// **'Shooting Guard'**
  String get sports_pos_shooting_guard;

  /// No description provided for @sports_pos_small_forward.
  ///
  /// In en, this message translates to:
  /// **'Small Forward'**
  String get sports_pos_small_forward;

  /// No description provided for @sports_pos_power_forward.
  ///
  /// In en, this message translates to:
  /// **'Power Forward'**
  String get sports_pos_power_forward;

  /// No description provided for @sports_pos_center.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get sports_pos_center;

  /// No description provided for @sports_pos_setter.
  ///
  /// In en, this message translates to:
  /// **'Setter'**
  String get sports_pos_setter;

  /// No description provided for @sports_pos_outside_hitter.
  ///
  /// In en, this message translates to:
  /// **'Outside Hitter'**
  String get sports_pos_outside_hitter;

  /// No description provided for @sports_pos_middle_blocker.
  ///
  /// In en, this message translates to:
  /// **'Middle Blocker'**
  String get sports_pos_middle_blocker;

  /// No description provided for @sports_pos_opposite_hitter.
  ///
  /// In en, this message translates to:
  /// **'Opposite Hitter'**
  String get sports_pos_opposite_hitter;

  /// No description provided for @sports_pos_libero.
  ///
  /// In en, this message translates to:
  /// **'Libero'**
  String get sports_pos_libero;

  /// No description provided for @about_terms_intro.
  ///
  /// In en, this message translates to:
  /// **'Please read these terms carefully before using our service.'**
  String get about_terms_intro;

  /// No description provided for @about_privacy_intro.
  ///
  /// In en, this message translates to:
  /// **'Your privacy is important to us. This policy explains how we collect, use, and protect your information.'**
  String get about_privacy_intro;

  /// No description provided for @about_last_updated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String about_last_updated(String date);

  /// No description provided for @about_privacy_settings_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Privacy settings'**
  String get about_privacy_settings_tooltip;

  /// No description provided for @licenses_title.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get licenses_title;

  /// No description provided for @licenses_about_tooltip.
  ///
  /// In en, this message translates to:
  /// **'About licenses'**
  String get licenses_about_tooltip;

  /// No description provided for @licenses_intro.
  ///
  /// In en, this message translates to:
  /// **'This app is built with amazing open source libraries. We thank all contributors for their work.'**
  String get licenses_intro;

  /// No description provided for @licenses_count.
  ///
  /// In en, this message translates to:
  /// **'{count} open source packages'**
  String licenses_count(String count);

  /// No description provided for @licenses_search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search licenses...'**
  String get licenses_search_hint;

  /// No description provided for @licenses_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No licenses found'**
  String get licenses_empty_title;

  /// No description provided for @licenses_empty_text.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search query'**
  String get licenses_empty_text;

  /// No description provided for @licenses_info_title.
  ///
  /// In en, this message translates to:
  /// **'About open source licenses'**
  String get licenses_info_title;

  /// No description provided for @licenses_info_body.
  ///
  /// In en, this message translates to:
  /// **'This app uses various open source libraries and packages. Each license defines the terms under which the code can be used, modified, and distributed.\n\nWe are grateful to all the developers and contributors who make their work available under open source licenses.'**
  String get licenses_info_body;

  /// No description provided for @licenses_got_it.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get licenses_got_it;

  /// No description provided for @licenses_detail_version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get licenses_detail_version;

  /// No description provided for @licenses_detail_license.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get licenses_detail_license;

  /// No description provided for @licenses_detail_copyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get licenses_detail_copyright;

  /// No description provided for @licenses_detail_url.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get licenses_detail_url;

  /// No description provided for @licenses_detail_description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get licenses_detail_description;

  /// No description provided for @licenses_view_web.
  ///
  /// In en, this message translates to:
  /// **'View on web'**
  String get licenses_view_web;

  /// No description provided for @licenses_opening.
  ///
  /// In en, this message translates to:
  /// **'Opening {url}'**
  String licenses_opening(String url);

  /// No description provided for @sfx_search_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Search people, games, posts…'**
  String get sfx_search_placeholder;

  /// No description provided for @sfx_recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get sfx_recent;

  /// No description provided for @sfx_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get sfx_clear;

  /// No description provided for @sfx_remove_recent.
  ///
  /// In en, this message translates to:
  /// **'Remove {query}'**
  String sfx_remove_recent(String query);

  /// No description provided for @sfx_quick_filters.
  ///
  /// In en, this message translates to:
  /// **'Quick filters'**
  String get sfx_quick_filters;

  /// No description provided for @sfx_near_me.
  ///
  /// In en, this message translates to:
  /// **'Near me'**
  String get sfx_near_me;

  /// No description provided for @sfx_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get sfx_today;

  /// No description provided for @sfx_this_week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get sfx_this_week;

  /// No description provided for @sfx_friends_only.
  ///
  /// In en, this message translates to:
  /// **'Friends only'**
  String get sfx_friends_only;

  /// No description provided for @sfx_popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get sfx_popular;

  /// No description provided for @sfx_free_entry.
  ///
  /// In en, this message translates to:
  /// **'Free entry'**
  String get sfx_free_entry;

  /// No description provided for @sfx_people_nearby.
  ///
  /// In en, this message translates to:
  /// **'People nearby'**
  String get sfx_people_nearby;

  /// No description provided for @sfx_people_nearby_sub.
  ///
  /// In en, this message translates to:
  /// **'Find players near you'**
  String get sfx_people_nearby_sub;

  /// No description provided for @sfx_popular_games.
  ///
  /// In en, this message translates to:
  /// **'Popular games'**
  String get sfx_popular_games;

  /// No description provided for @sfx_popular_games_sub.
  ///
  /// In en, this message translates to:
  /// **'Open spots today'**
  String get sfx_popular_games_sub;

  /// No description provided for @sfx_trending_posts.
  ///
  /// In en, this message translates to:
  /// **'Trending posts'**
  String get sfx_trending_posts;

  /// No description provided for @sfx_trending_posts_sub.
  ///
  /// In en, this message translates to:
  /// **'What everyone’s on'**
  String get sfx_trending_posts_sub;

  /// No description provided for @sfx_showing_results_for.
  ///
  /// In en, this message translates to:
  /// **'Showing results for'**
  String get sfx_showing_results_for;

  /// No description provided for @sfx_view_all.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get sfx_view_all;

  /// No description provided for @sfx_people.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get sfx_people;

  /// No description provided for @sfx_hashtags.
  ///
  /// In en, this message translates to:
  /// **'Hashtags'**
  String get sfx_hashtags;

  /// No description provided for @sfx_games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get sfx_games;

  /// No description provided for @sfx_venues.
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get sfx_venues;

  /// No description provided for @sfx_posts.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get sfx_posts;

  /// No description provided for @sfx_comments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get sfx_comments;

  /// No description provided for @sfx_meetups.
  ///
  /// In en, this message translates to:
  /// **'Meet-ups'**
  String get sfx_meetups;

  /// No description provided for @sfx_follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get sfx_follow;

  /// No description provided for @sfx_join.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get sfx_join;

  /// No description provided for @sfx_kind_game.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get sfx_kind_game;

  /// No description provided for @sfx_kind_meetup.
  ///
  /// In en, this message translates to:
  /// **'Meet-up'**
  String get sfx_kind_meetup;

  /// No description provided for @sfx_spots.
  ///
  /// In en, this message translates to:
  /// **'spots'**
  String get sfx_spots;

  /// No description provided for @sfx_spots_meta.
  ///
  /// In en, this message translates to:
  /// **'{joined}/{max} spots'**
  String sfx_spots_meta(int joined, int max);

  /// No description provided for @sfx_posts_count.
  ///
  /// In en, this message translates to:
  /// **'{count} posts'**
  String sfx_posts_count(int count);

  /// No description provided for @sfx_on_post.
  ///
  /// In en, this message translates to:
  /// **'on {title}'**
  String sfx_on_post(String title);

  /// No description provided for @sfx_no_results_for.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String sfx_no_results_for(String query);

  /// No description provided for @sfx_none_found.
  ///
  /// In en, this message translates to:
  /// **'No {label} found'**
  String sfx_none_found(String label);

  /// No description provided for @sfx_list_header.
  ///
  /// In en, this message translates to:
  /// **'{count} {label} for \"{query}\"'**
  String sfx_list_header(int count, String label, String query);

  /// No description provided for @sfx_hashtag_empty.
  ///
  /// In en, this message translates to:
  /// **'No posts found for #{slug}'**
  String sfx_hashtag_empty(String slug);

  /// No description provided for @sfx_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sfx_retry;

  /// No description provided for @sfx_news.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get sfx_news;

  /// No description provided for @sfx_add_comment.
  ///
  /// In en, this message translates to:
  /// **'Add a comment'**
  String get sfx_add_comment;

  /// No description provided for @sfx_discuss.
  ///
  /// In en, this message translates to:
  /// **'Discuss'**
  String get sfx_discuss;

  /// No description provided for @sfx_be_first.
  ///
  /// In en, this message translates to:
  /// **'Be the first to comment.'**
  String get sfx_be_first;

  /// No description provided for @sfx_like.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get sfx_like;

  /// No description provided for @sfx_send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sfx_send;

  /// No description provided for @sfx_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get sfx_share;

  /// No description provided for @sfx_share_article.
  ///
  /// In en, this message translates to:
  /// **'Share article'**
  String get sfx_share_article;

  /// No description provided for @sfx_copy_link.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get sfx_copy_link;

  /// No description provided for @sfx_share_to.
  ///
  /// In en, this message translates to:
  /// **'Share to…'**
  String get sfx_share_to;

  /// No description provided for @sfx_link_copied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get sfx_link_copied;

  /// No description provided for @sfx_events.
  ///
  /// In en, this message translates to:
  /// **'games and meet-ups'**
  String get sfx_events;

  /// No description provided for @composer_place_search.
  ///
  /// In en, this message translates to:
  /// **'Search venues and areas'**
  String get composer_place_search;

  /// No description provided for @composer_results.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get composer_results;

  /// No description provided for @composer_places_none.
  ///
  /// In en, this message translates to:
  /// **'No places match that search'**
  String get composer_places_none;

  /// No description provided for @composer_pick_date.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get composer_pick_date;

  /// No description provided for @composer_pick_time.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get composer_pick_time;

  /// No description provided for @composer_step_1.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 2'**
  String get composer_step_1;

  /// No description provided for @composer_step_2.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 2'**
  String get composer_step_2;

  /// No description provided for @composer_kickoff_time.
  ///
  /// In en, this message translates to:
  /// **'Kickoff time'**
  String get composer_kickoff_time;

  /// No description provided for @composer_continue_time.
  ///
  /// In en, this message translates to:
  /// **'Continue to time'**
  String get composer_continue_time;

  /// No description provided for @composer_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get composer_done;

  /// No description provided for @composer_use_typed.
  ///
  /// In en, this message translates to:
  /// **'Use “{query}”'**
  String composer_use_typed(String query);

  /// No description provided for @composer_format_title.
  ///
  /// In en, this message translates to:
  /// **'{sport} format'**
  String composer_format_title(String sport);

  /// No description provided for @composer_players_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 player} other{{count} players}}'**
  String composer_players_count(int count);

  /// Vibe sheet subtitle: how many vibes are available for the selected post kind. {kind} is the localized post-kind name (composer_type_moment, composer_type_dab or composer_type_kickin); in English the caller lowercases it (design: 'dab'), in Arabic pass it as is.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 vibe for {kind}} other{{count} vibes for {kind}}}'**
  String composer_vibe_count(int count, String kind);

  /// Saved-place chip label in the Change location sheet.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home_location_saved_home;

  /// Saved-place chip label in the Change location sheet.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get home_location_saved_work;

  /// Chip that lets the user type their own location in the Change location sheet.
  ///
  /// In en, this message translates to:
  /// **'Custom location'**
  String get home_location_custom;

  /// Group heading above the nearby-area list in the Change location sheet when the search box is empty.
  ///
  /// In en, this message translates to:
  /// **'Nearby areas'**
  String get home_location_nearby_areas;

  /// Subtitle of the Link a game sheet: the list shows only games the viewer has joined.
  ///
  /// In en, this message translates to:
  /// **'Games you have joined'**
  String get composer_games_joined_hint;

  /// Title of the Content Class sheet on the Create Post screen.
  ///
  /// In en, this message translates to:
  /// **'Content Class'**
  String get composer_content_class_title;

  /// Content Class row title: social post.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get composer_content_class_social;

  /// Content Class row title: editorial post.
  ///
  /// In en, this message translates to:
  /// **'Editorial'**
  String get composer_content_class_editorial;

  /// Subtitle of the Social Content Class row.
  ///
  /// In en, this message translates to:
  /// **'Standard social post'**
  String get composer_content_class_social_sub;

  /// Subtitle of the Editorial Content Class row.
  ///
  /// In en, this message translates to:
  /// **'Editorial or long-form content'**
  String get composer_content_class_editorial_sub;

  /// Label showing the profile the post is published as. {name} is the profile name.
  ///
  /// In en, this message translates to:
  /// **'Posting as {name}'**
  String composer_posting_as(String name);

  /// Semantic label for the Posting as control. {name} is the profile name.
  ///
  /// In en, this message translates to:
  /// **'Posting as {name}. Tap to switch profile.'**
  String composer_posting_as_switch(String name);

  /// Fallback word shown when a vibe, sport or game is chosen but has no name.
  ///
  /// In en, this message translates to:
  /// **'set'**
  String get composer_tool_value_set;

  /// Semantic label of the Vibe tool once chosen. {name} is the vibe name.
  ///
  /// In en, this message translates to:
  /// **'Vibe: {name}. Tap to change.'**
  String composer_tool_vibe_set(String name);

  /// Semantic label of the Sport tool once chosen. {name} is the sport name.
  ///
  /// In en, this message translates to:
  /// **'Sport: {name}. Tap to change.'**
  String composer_tool_sport_set(String name);

  /// Semantic label of the Location tool once chosen. {name} is the place name.
  ///
  /// In en, this message translates to:
  /// **'Location: {name}. Tap to change.'**
  String composer_tool_location_set(String name);

  /// Semantic label of the Game tool once linked. {name} is the game name.
  ///
  /// In en, this message translates to:
  /// **'Game: {name}. Tap to change.'**
  String composer_tool_game_set(String name);

  /// GIF badge and semantic label on attached media.
  ///
  /// In en, this message translates to:
  /// **'GIF'**
  String get composer_media_gif;

  /// Semantic label for an attached image.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get composer_media_image;

  /// Label of the resolved place when the Use current location row finds no named area. A place name slot, keep short.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get composer_place_current_location;

  /// Empty state under the Recent section of the Create Post place sheet.
  ///
  /// In en, this message translates to:
  /// **'No recent places'**
  String get composer_place_recent_empty;

  /// Inline message in the Create Post place sheet when location permission is off or denied.
  ///
  /// In en, this message translates to:
  /// **'Turn on location to use your current place'**
  String get composer_place_location_denied;

  /// Subtitle of the Format row once a sport is chosen. {sport} is the localized sport name.
  ///
  /// In en, this message translates to:
  /// **'Choose the {sport} format'**
  String game_format_choose_sub(String sport);

  /// Short word beside the minimum-players number in the Create game Players row, e.g. 'min 4'.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get game_players_min;

  /// Short word beside the maximum-players number in the Create game Players row, e.g. 'max 10'.
  ///
  /// In en, this message translates to:
  /// **'max'**
  String get game_players_max;

  /// Screen reader label of a sport tile in the Create game sport picker. {name} is the localized sport name.
  ///
  /// In en, this message translates to:
  /// **'Sport: {name}, tap to select'**
  String game_sport_tile_semantic(String name);

  /// Toast when creating a game fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to create game'**
  String get game_create_failed;

  /// Toast when saving edits to a game fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to save changes'**
  String get game_save_failed;

  /// Toast when loading a game for editing fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to load game'**
  String get game_load_failed;

  /// Placeholder of the venue search field in the Create game screen.
  ///
  /// In en, this message translates to:
  /// **'Search venues, spaces or area…'**
  String get game_venue_search_placeholder;

  /// Empty state in the Create game venue list when no venue supports the chosen format.
  ///
  /// In en, this message translates to:
  /// **'No venues available for this format'**
  String get game_venue_none;

  /// Server rejected the chosen sport for Create game.
  ///
  /// In en, this message translates to:
  /// **'Sport not available for games.'**
  String get game_error_sport_unavailable;

  /// Server rejected the chosen format (sport variant).
  ///
  /// In en, this message translates to:
  /// **'Invalid format for this sport.'**
  String get game_error_invalid_format;

  /// Create game time range validation error.
  ///
  /// In en, this message translates to:
  /// **'End time must be after start time.'**
  String get game_error_invalid_time_range;

  /// Create game blocked because the creator profile is incomplete.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile first.'**
  String get game_error_profile_incomplete;

  /// Edit refused: not the host or game not found.
  ///
  /// In en, this message translates to:
  /// **'This game can no longer be edited.'**
  String get game_error_not_editable;

  /// KAN-935 edit refused: the game changed since it was opened (rpc_update_game stale_update).
  ///
  /// In en, this message translates to:
  /// **'Someone else changed this game. The latest version is loaded: check it and save again.'**
  String get game_error_stale_update;

  /// KAN-930 join refused: closed.
  ///
  /// In en, this message translates to:
  /// **'This game isn\'t taking players.'**
  String get game_join_err_closed;

  /// KAN-930 join refused: started.
  ///
  /// In en, this message translates to:
  /// **'This game has already started.'**
  String get game_join_err_started;

  /// KAN-930 join refused: cancelled.
  ///
  /// In en, this message translates to:
  /// **'This game was cancelled.'**
  String get game_join_err_cancelled;

  /// KAN-930 join refused: not_visible.
  ///
  /// In en, this message translates to:
  /// **'This game isn\'t available to you.'**
  String get game_join_err_not_visible;

  /// KAN-930 join refused: invite_only.
  ///
  /// In en, this message translates to:
  /// **'This game is invite-only.'**
  String get game_join_err_invite_only;

  /// KAN-930 join refused: circle_only.
  ///
  /// In en, this message translates to:
  /// **'Only the host\'s circle can join this game.'**
  String get game_join_err_circle_only;

  /// KAN-930 join refused: squad_only.
  ///
  /// In en, this message translates to:
  /// **'Only the host\'s squad can join this game.'**
  String get game_join_err_squad_only;

  /// KAN-930 join refused: link_required / link_invalid.
  ///
  /// In en, this message translates to:
  /// **'You need a valid invite link to join this game.'**
  String get game_join_err_link;

  /// KAN-930 join refused: a request is already pending.
  ///
  /// In en, this message translates to:
  /// **'You already asked to join this game.'**
  String get game_join_err_requested;

  /// KAN-930 join refused: already on the roster.
  ///
  /// In en, this message translates to:
  /// **'You\'re already in this game.'**
  String get game_join_err_joined;

  /// KAN-930 join refused: the viewer is the host.
  ///
  /// In en, this message translates to:
  /// **'You\'re the host of this game.'**
  String get game_join_err_host;

  /// KAN-930 toast: rpc_join_game returned request_submitted.
  ///
  /// In en, this message translates to:
  /// **'Join request sent.'**
  String get game_join_request_sent;

  /// KAN-930 toast: rpc_join_game returned waitlisted.
  ///
  /// In en, this message translates to:
  /// **'Added to waitlist.'**
  String get game_join_waitlisted;

  /// Create game player range validation error.
  ///
  /// In en, this message translates to:
  /// **'Min players cannot exceed max players.'**
  String get game_error_player_range;

  /// Shared message for invalid min or max player count.
  ///
  /// In en, this message translates to:
  /// **'Player counts must be at least 1.'**
  String get game_error_player_count_min;

  /// Daily game creation limit message. {reset} is the formatted reset date and time.
  ///
  /// In en, this message translates to:
  /// **'Daily limit reached. Try again at {reset}.'**
  String game_error_daily_limit(String reset);

  /// Fallback for unknown Create game failures; same wording as meetups_error_generic.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get game_error_generic;

  /// Screen-reader sentence for the Create Post body character counter, not the visual counter. {used} is the current length, {max} the limit.
  ///
  /// In en, this message translates to:
  /// **'{used} of {max} characters used'**
  String composer_counter_semantic(int used, int max);

  /// State label on the Format chip while no sport is chosen; the chip does nothing until then.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get game_format_locked;

  /// Duration chip: 30 minutes.
  ///
  /// In en, this message translates to:
  /// **'30m'**
  String get game_duration_30m;

  /// Duration chip: 1 hour.
  ///
  /// In en, this message translates to:
  /// **'1h'**
  String get game_duration_1h;

  /// Duration chip: 2 hours.
  ///
  /// In en, this message translates to:
  /// **'2h'**
  String get game_duration_2h;

  /// Create Game duration chip: whole minutes, e.g. 45m.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String game_duration_chip_minutes(int minutes);

  /// Create Game duration chip: whole hours, e.g. 3h.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String game_duration_chip_hours(int hours);

  /// Create Game duration chip: hours and minutes, e.g. 1h 30m.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String game_duration_chip_hours_minutes(int hours, int minutes);

  /// No description provided for @sfx_comments_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comment} other{{count} comments}}'**
  String sfx_comments_count(int count);

  /// No description provided for @profile_section_my_sports.
  ///
  /// In en, this message translates to:
  /// **'My sports'**
  String get profile_section_my_sports;

  /// No description provided for @profile_section_their_sports.
  ///
  /// In en, this message translates to:
  /// **'Their sports'**
  String get profile_section_their_sports;

  /// No description provided for @profile_btn_manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get profile_btn_manage;

  /// No description provided for @profile_sport_picker_all.
  ///
  /// In en, this message translates to:
  /// **'All sports'**
  String get profile_sport_picker_all;

  /// No description provided for @profile_stat_rated.
  ///
  /// In en, this message translates to:
  /// **'Rated by players'**
  String get profile_stat_rated;

  /// No description provided for @profile_stat_primary_sports.
  ///
  /// In en, this message translates to:
  /// **'Primary sports'**
  String get profile_stat_primary_sports;

  /// No description provided for @profile_stat_sport_matches.
  ///
  /// In en, this message translates to:
  /// **'{sport} matches'**
  String profile_stat_sport_matches(String sport);

  /// No description provided for @profile_create_another_profile.
  ///
  /// In en, this message translates to:
  /// **'Create another profile'**
  String get profile_create_another_profile;

  /// No description provided for @profile_create_persona_profile.
  ///
  /// In en, this message translates to:
  /// **'Create {persona} profile'**
  String profile_create_persona_profile(String persona);

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Sport profile sections'**
  String get sport_trk_tabs;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'MIN PLAYED'**
  String get sport_trk_min_played;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{across 1 booked game} other{across {count} booked games}}'**
  String sport_trk_across(int count);

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'efficiency'**
  String get sport_trk_efficiency;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Complete game stats'**
  String get sport_trk_game_stats;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Player points'**
  String get sport_trk_player_points;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Open match history'**
  String get sport_trk_open_history;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Completed matches'**
  String get sport_trk_completed;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Recent matches'**
  String get sport_trk_recent;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'VS'**
  String get sport_trk_vs;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get sport_trk_won;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get sport_trk_lost;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get sport_trk_draw;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get sport_trk_preferences;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Organiser level'**
  String get sport_trk_organiser_level;

  /// KAN-1113 sport profile preferences.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get sport_trk_save_failed;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this sport profile.'**
  String get sport_trk_load_failed;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'No games for this sport yet.'**
  String get sport_trk_no_games;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load game history.'**
  String get sport_trk_history_failed;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'No sport achievements yet.'**
  String get sport_trk_no_achievements;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Sport milestone'**
  String get sport_trk_milestone;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Recent progress in this sport.'**
  String get sport_trk_progress;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Sport activity'**
  String get sport_trk_activity;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'No sport-related posts yet.'**
  String get sport_trk_no_posts;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Authored'**
  String get sport_trk_authored;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Commented'**
  String get sport_trk_commented;

  /// KAN-1113 sport profile (Sport Profile v2.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Reacted'**
  String get sport_trk_reacted;

  /// No description provided for @sport_profile_overall_level.
  ///
  /// In en, this message translates to:
  /// **'{sport} · overall level {level}'**
  String sport_profile_overall_level(String sport, String level);

  /// No description provided for @profile_sports_followed_note.
  ///
  /// In en, this message translates to:
  /// **'Sports followed — feeds and results only'**
  String get profile_sports_followed_note;

  /// No description provided for @profile_stat_sports_followed.
  ///
  /// In en, this message translates to:
  /// **'Sports followed'**
  String get profile_stat_sports_followed;

  /// No description provided for @profile_stat_minutes_played.
  ///
  /// In en, this message translates to:
  /// **'Minutes played'**
  String get profile_stat_minutes_played;

  /// No description provided for @profile_stat_games_organised.
  ///
  /// In en, this message translates to:
  /// **'Games organised'**
  String get profile_stat_games_organised;

  /// No description provided for @meetups_tab_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get meetups_tab_all;

  /// No description provided for @meetups_none_title.
  ///
  /// In en, this message translates to:
  /// **'No meetups available.'**
  String get meetups_none_title;

  /// No description provided for @meetups_explore_another.
  ///
  /// In en, this message translates to:
  /// **'Explore another activity'**
  String get meetups_explore_another;

  /// No description provided for @meetups_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load meetups'**
  String get meetups_load_failed;

  /// No description provided for @meetups_join.
  ///
  /// In en, this message translates to:
  /// **'Join meetup'**
  String get meetups_join;

  /// No description provided for @meetups_request.
  ///
  /// In en, this message translates to:
  /// **'Request to join'**
  String get meetups_request;

  /// No description provided for @meetups_going_count.
  ///
  /// In en, this message translates to:
  /// **'{count} going'**
  String meetups_going_count(int count);

  /// No description provided for @meetups_max.
  ///
  /// In en, this message translates to:
  /// **'Max {count}'**
  String meetups_max(int count);

  /// No description provided for @meetups_free_note.
  ///
  /// In en, this message translates to:
  /// **'no charge'**
  String get meetups_free_note;

  /// No description provided for @meetups_distance_km.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String meetups_distance_km(String km);

  /// No description provided for @meetups_cta_going.
  ///
  /// In en, this message translates to:
  /// **'Joining'**
  String get meetups_cta_going;

  /// No description provided for @meetups_cta_interested.
  ///
  /// In en, this message translates to:
  /// **'Maybe going'**
  String get meetups_cta_interested;

  /// No description provided for @meetups_cta_full.
  ///
  /// In en, this message translates to:
  /// **'Full - you\'re interested'**
  String get meetups_cta_full;

  /// No description provided for @meetups_cta_closed.
  ///
  /// In en, this message translates to:
  /// **'Registration closed'**
  String get meetups_cta_closed;

  /// No description provided for @meetups_cta_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get meetups_cta_cancelled;

  /// No description provided for @meetups_cta_started.
  ///
  /// In en, this message translates to:
  /// **'Already started'**
  String get meetups_cta_started;

  /// No description provided for @meetups_cta_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get meetups_cta_unavailable;

  /// No description provided for @meetups_cta_not_allowed.
  ///
  /// In en, this message translates to:
  /// **'Switch profile to join'**
  String get meetups_cta_not_allowed;

  /// No description provided for @meetups_sheet_title.
  ///
  /// In en, this message translates to:
  /// **'Are you going to this meetup?'**
  String get meetups_sheet_title;

  /// No description provided for @meetups_sheet_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get meetups_sheet_cancel;

  /// No description provided for @meetups_sheet_yes.
  ///
  /// In en, this message translates to:
  /// **'Yes, I am going'**
  String get meetups_sheet_yes;

  /// No description provided for @meetups_sheet_maybe.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get meetups_sheet_maybe;

  /// No description provided for @meetups_sheet_no.
  ///
  /// In en, this message translates to:
  /// **'No, not this time'**
  String get meetups_sheet_no;

  /// No description provided for @meetups_sheet_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get meetups_sheet_confirm;

  /// No description provided for @meetups_error_generic.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get meetups_error_generic;

  /// No description provided for @meetups_error_cancelled.
  ///
  /// In en, this message translates to:
  /// **'This meetup was cancelled.'**
  String get meetups_error_cancelled;

  /// No description provided for @meetups_host_caption.
  ///
  /// In en, this message translates to:
  /// **'Community host'**
  String get meetups_host_caption;

  /// No description provided for @meetups_tile_meeting_point.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get meetups_tile_meeting_point;

  /// No description provided for @meetups_tile_entry.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get meetups_tile_entry;

  /// No description provided for @meetups_load_detail_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this meetup'**
  String get meetups_load_detail_failed;

  /// KAN-932 Meetup detail: heading over the organiser's description.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get meetups_about;

  /// KAN-932 Meetups list: button at the end that loads the next page of upcoming meetups.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get meetups_load_more;

  /// No description provided for @meetups_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get meetups_back;

  /// No description provided for @meetups_names_and_others.
  ///
  /// In en, this message translates to:
  /// **'{names} and {count} others'**
  String meetups_names_and_others(String names, int count);

  /// No description provided for @meetups_show_count.
  ///
  /// In en, this message translates to:
  /// **'Show {count} meetups'**
  String meetups_show_count(int count);

  /// No description provided for @meetups_km_away.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String meetups_km_away(String km);

  /// No description provided for @meetups_create_title.
  ///
  /// In en, this message translates to:
  /// **'Create meet-up'**
  String get meetups_create_title;

  /// No description provided for @meetups_create_title_hint.
  ///
  /// In en, this message translates to:
  /// **'Meet up title'**
  String get meetups_create_title_hint;

  /// No description provided for @meetups_create_note_hint.
  ///
  /// In en, this message translates to:
  /// **'Add short description for participations...'**
  String get meetups_create_note_hint;

  /// No description provided for @meetups_create_name_section.
  ///
  /// In en, this message translates to:
  /// **'CHOOSE NAME AND DESCRIPTION'**
  String get meetups_create_name_section;

  /// No description provided for @meetups_when.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get meetups_when;

  /// No description provided for @meetups_when_sub.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get meetups_when_sub;

  /// No description provided for @meetups_end.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get meetups_end;

  /// No description provided for @meetups_location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get meetups_location;

  /// No description provided for @meetups_location_sub.
  ///
  /// In en, this message translates to:
  /// **'Add a location or venue'**
  String get meetups_location_sub;

  /// No description provided for @meetups_capacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get meetups_capacity;

  /// No description provided for @meetups_capacity_sub.
  ///
  /// In en, this message translates to:
  /// **'Max participants'**
  String get meetups_capacity_sub;

  /// No description provided for @meetups_advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced options'**
  String get meetups_advanced;

  /// No description provided for @meetups_policy.
  ///
  /// In en, this message translates to:
  /// **'How people join'**
  String get meetups_policy;

  /// No description provided for @meetups_policy_sub.
  ///
  /// In en, this message translates to:
  /// **'Join settings'**
  String get meetups_policy_sub;

  /// No description provided for @meetups_policy_closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get meetups_policy_closed;

  /// No description provided for @meetups_skill.
  ///
  /// In en, this message translates to:
  /// **'Skill range'**
  String get meetups_skill;

  /// No description provided for @meetups_skill_sub.
  ///
  /// In en, this message translates to:
  /// **'Experience level'**
  String get meetups_skill_sub;

  /// No description provided for @meetups_skill_any.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get meetups_skill_any;

  /// No description provided for @meetups_vibe.
  ///
  /// In en, this message translates to:
  /// **'Vibe'**
  String get meetups_vibe;

  /// No description provided for @meetups_vibe_sub.
  ///
  /// In en, this message translates to:
  /// **'Set the mood'**
  String get meetups_vibe_sub;

  /// No description provided for @meetups_vibe_choose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get meetups_vibe_choose;

  /// No description provided for @meetups_create_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create meet-up'**
  String get meetups_create_failed;

  /// No description provided for @meetups_visibility.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get meetups_visibility;

  /// No description provided for @meetups_visibility_sub.
  ///
  /// In en, this message translates to:
  /// **'Visibility settings'**
  String get meetups_visibility_sub;

  /// No description provided for @meetups_cost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get meetups_cost;

  /// No description provided for @meetups_cost_sub.
  ///
  /// In en, this message translates to:
  /// **'Entry fee'**
  String get meetups_cost_sub;

  /// No description provided for @meetups_err_location_required.
  ///
  /// In en, this message translates to:
  /// **'Add a location for the meet-up.'**
  String get meetups_err_location_required;

  /// No description provided for @meetups_sports_failed.
  ///
  /// In en, this message translates to:
  /// **'Sports could not be loaded. Try again later.'**
  String get meetups_sports_failed;

  /// No description provided for @game_err_create_refused.
  ///
  /// In en, this message translates to:
  /// **'You can\'t create a game right now. Try again later.'**
  String get game_err_create_refused;

  /// No description provided for @game_err_auth_required.
  ///
  /// In en, this message translates to:
  /// **'Sign in to create a game.'**
  String get game_err_auth_required;

  /// No description provided for @game_err_series_invalid.
  ///
  /// In en, this message translates to:
  /// **'This repeat schedule can\'t be used. Check the date and the repeat option.'**
  String get game_err_series_invalid;

  /// No description provided for @game_err_paid_space_price.
  ///
  /// In en, this message translates to:
  /// **'This venue space is paid. Enter a price above 0.'**
  String get game_err_paid_space_price;

  /// No description provided for @meetups_err_create_refused.
  ///
  /// In en, this message translates to:
  /// **'You can\'t create this meet-up right now. Try again later.'**
  String get meetups_err_create_refused;

  /// No description provided for @meetups_err_title_invalid.
  ///
  /// In en, this message translates to:
  /// **'The title must be 3 to 80 characters.'**
  String get meetups_err_title_invalid;

  /// No description provided for @meetups_err_invalid_time_range.
  ///
  /// In en, this message translates to:
  /// **'The end time must be after the start time.'**
  String get meetups_err_invalid_time_range;

  /// No description provided for @meetups_err_invalid_capacity.
  ///
  /// In en, this message translates to:
  /// **'The capacity must be at least 1.'**
  String get meetups_err_invalid_capacity;

  /// No description provided for @meetups_err_auth_required.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue.'**
  String get meetups_err_auth_required;

  /// No description provided for @meetups_err_unsupported.
  ///
  /// In en, this message translates to:
  /// **'This option is not available yet.'**
  String get meetups_err_unsupported;

  /// No description provided for @meetups_manage.
  ///
  /// In en, this message translates to:
  /// **'Manage meetup'**
  String get meetups_manage;

  /// No description provided for @meetups_manage_title.
  ///
  /// In en, this message translates to:
  /// **'Manage meet-up'**
  String get meetups_manage_title;

  /// No description provided for @meetups_section_going.
  ///
  /// In en, this message translates to:
  /// **'Going'**
  String get meetups_section_going;

  /// No description provided for @meetups_section_interested.
  ///
  /// In en, this message translates to:
  /// **'Interested'**
  String get meetups_section_interested;

  /// No description provided for @meetups_section_pending.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get meetups_section_pending;

  /// No description provided for @meetups_manage_empty.
  ///
  /// In en, this message translates to:
  /// **'Nobody has responded yet.'**
  String get meetups_manage_empty;

  /// No description provided for @meetups_approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get meetups_approve;

  /// No description provided for @meetups_decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get meetups_decline;

  /// No description provided for @meetups_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get meetups_remove;

  /// No description provided for @meetups_remove_title.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String meetups_remove_title(String name);

  /// No description provided for @meetups_remove_body.
  ///
  /// In en, this message translates to:
  /// **'They will lose their spot and be notified.'**
  String get meetups_remove_body;

  /// No description provided for @meetups_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit meet-up'**
  String get meetups_edit;

  /// No description provided for @meetups_save.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get meetups_save;

  /// No description provided for @meetups_cancel_meetup.
  ///
  /// In en, this message translates to:
  /// **'Cancel meetup'**
  String get meetups_cancel_meetup;

  /// No description provided for @meetups_cancel_title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this meet-up?'**
  String get meetups_cancel_title;

  /// No description provided for @meetups_cancel_body.
  ///
  /// In en, this message translates to:
  /// **'Everyone who responded will be told. This cannot be undone.'**
  String get meetups_cancel_body;

  /// No description provided for @meetups_cancel_confirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel meet-up'**
  String get meetups_cancel_confirm;

  /// No description provided for @meetups_keep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get meetups_keep;

  /// No description provided for @meetups_err_capacity_below_going.
  ///
  /// In en, this message translates to:
  /// **'The capacity is lower than the number already going.'**
  String get meetups_err_capacity_below_going;

  /// No description provided for @meetups_err_not_host.
  ///
  /// In en, this message translates to:
  /// **'Only the host can do this.'**
  String get meetups_err_not_host;

  /// No description provided for @meetups_err_attendee_not_found.
  ///
  /// In en, this message translates to:
  /// **'That person is no longer on this meet-up.'**
  String get meetups_err_attendee_not_found;

  /// No description provided for @meetups_err_no_pending.
  ///
  /// In en, this message translates to:
  /// **'That request is no longer pending.'**
  String get meetups_err_no_pending;

  /// No description provided for @meetups_save_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the changes'**
  String get meetups_save_failed;

  /// No description provided for @meetups_action_failed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Try again.'**
  String get meetups_action_failed;

  /// No description provided for @meetups_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get meetups_share;

  /// No description provided for @meetups_share_headline.
  ///
  /// In en, this message translates to:
  /// **'Join me for {title} on Dabbler!'**
  String meetups_share_headline(String title);

  /// No description provided for @meetups_more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get meetups_more;

  /// No description provided for @meetups_report.
  ///
  /// In en, this message translates to:
  /// **'Report meetup'**
  String get meetups_report;

  /// No description provided for @meetups_report_note.
  ///
  /// In en, this message translates to:
  /// **'Tell us what is wrong with this meet-up'**
  String get meetups_report_note;

  /// No description provided for @venue_amenity_outdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get venue_amenity_outdoor;

  /// No description provided for @venue_amenity_indoor.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get venue_amenity_indoor;

  /// No description provided for @venue_amenity_parking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get venue_amenity_parking;

  /// No description provided for @venue_amenity_washrooms.
  ///
  /// In en, this message translates to:
  /// **'Washrooms'**
  String get venue_amenity_washrooms;

  /// No description provided for @venue_amenity_changing_rooms.
  ///
  /// In en, this message translates to:
  /// **'Changing rooms'**
  String get venue_amenity_changing_rooms;

  /// No description provided for @venue_amenity_showers.
  ///
  /// In en, this message translates to:
  /// **'Showers'**
  String get venue_amenity_showers;

  /// No description provided for @venue_amenity_lighting.
  ///
  /// In en, this message translates to:
  /// **'Lighting'**
  String get venue_amenity_lighting;

  /// No description provided for @venue_amenity_cafeteria.
  ///
  /// In en, this message translates to:
  /// **'Cafeteria'**
  String get venue_amenity_cafeteria;

  /// No description provided for @venue_amenity_wifi.
  ///
  /// In en, this message translates to:
  /// **'Wifi'**
  String get venue_amenity_wifi;

  /// No description provided for @venue_amenity_first_aid.
  ///
  /// In en, this message translates to:
  /// **'First aid'**
  String get venue_amenity_first_aid;

  /// No description provided for @venue_amenity_accessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get venue_amenity_accessibility;

  /// No description provided for @venue_amenity_gym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get venue_amenity_gym;

  /// No description provided for @venue_amenity_locker_room.
  ///
  /// In en, this message translates to:
  /// **'Locker room'**
  String get venue_amenity_locker_room;

  /// No description provided for @venue_amenity_equipment_rental.
  ///
  /// In en, this message translates to:
  /// **'Equipment rental'**
  String get venue_amenity_equipment_rental;

  /// No description provided for @venue_amenity_air_conditioning.
  ///
  /// In en, this message translates to:
  /// **'Air conditioning'**
  String get venue_amenity_air_conditioning;

  /// No description provided for @venue_amenity_spectator_seating.
  ///
  /// In en, this message translates to:
  /// **'Spectator seating'**
  String get venue_amenity_spectator_seating;

  /// No description provided for @venue_amenity_vending.
  ///
  /// In en, this message translates to:
  /// **'Vending machines'**
  String get venue_amenity_vending;

  /// No description provided for @feedback_dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get feedback_dismiss;

  /// No description provided for @feedback_joining.
  ///
  /// In en, this message translates to:
  /// **'Joining…'**
  String get feedback_joining;

  /// No description provided for @feedback_join_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t join the game.'**
  String get feedback_join_failed;

  /// No description provided for @checkin_done_day.
  ///
  /// In en, this message translates to:
  /// **'Checked in! Day {day} of {total}'**
  String checkin_done_day(int day, int total);

  /// No description provided for @checkin_badge_earned.
  ///
  /// In en, this message translates to:
  /// **'Congratulations! You earned the Early Bird badge!'**
  String get checkin_badge_earned;

  /// No description provided for @checkin_already.
  ///
  /// In en, this message translates to:
  /// **'Already checked in today!'**
  String get checkin_already;

  /// No description provided for @listing_badge_top_rated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get listing_badge_top_rated;

  /// No description provided for @listing_badge_verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get listing_badge_verified;

  /// No description provided for @listing_badge_open_now.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get listing_badge_open_now;

  /// No description provided for @listing_group_setting.
  ///
  /// In en, this message translates to:
  /// **'Indoor / outdoor'**
  String get listing_group_setting;

  /// No description provided for @listing_group_price_hour.
  ///
  /// In en, this message translates to:
  /// **'Price per hour'**
  String get listing_group_price_hour;

  /// No description provided for @listing_group_rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get listing_group_rating;

  /// No description provided for @listing_price_up_to.
  ///
  /// In en, this message translates to:
  /// **'Up to AED {amount}'**
  String listing_price_up_to(String amount);

  /// No description provided for @listing_any_price.
  ///
  /// In en, this message translates to:
  /// **'Any price'**
  String get listing_any_price;

  /// No description provided for @listing_rating_and_up.
  ///
  /// In en, this message translates to:
  /// **'{rating} and up'**
  String listing_rating_and_up(String rating);

  /// No description provided for @listing_venue_sort_distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get listing_venue_sort_distance;

  /// No description provided for @listing_venue_sort_rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get listing_venue_sort_rating;

  /// No description provided for @listing_venue_sort_price.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get listing_venue_sort_price;

  /// No description provided for @listing_expand_search.
  ///
  /// In en, this message translates to:
  /// **'Expand search area'**
  String get listing_expand_search;

  /// No description provided for @listing_venues_none_filters_text.
  ///
  /// In en, this message translates to:
  /// **'Try loosening a filter or widening the search area.'**
  String get listing_venues_none_filters_text;

  /// No description provided for @listing_reviews_count.
  ///
  /// In en, this message translates to:
  /// **'({count})'**
  String listing_reviews_count(String count);

  /// No description provided for @listing_this_weekend.
  ///
  /// In en, this message translates to:
  /// **'This weekend'**
  String get listing_this_weekend;

  /// No description provided for @listing_sort_popular.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get listing_sort_popular;

  /// No description provided for @meetups_favourite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get meetups_favourite;

  /// No description provided for @meetups_unfavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get meetups_unfavourite;

  /// No description provided for @meetups_empty_text.
  ///
  /// In en, this message translates to:
  /// **'{activity} has no meetups right now. Sessions are coming up in {others}.'**
  String meetups_empty_text(String activity, String others);

  /// No description provided for @listing_share_venue_headline.
  ///
  /// In en, this message translates to:
  /// **'Check out {name} on Dabbler!'**
  String listing_share_venue_headline(String name);

  /// No description provided for @skill_sub_beginner.
  ///
  /// In en, this message translates to:
  /// **'Just getting started'**
  String get skill_sub_beginner;

  /// No description provided for @skill_sub_intermediate.
  ///
  /// In en, this message translates to:
  /// **'Plays regularly'**
  String get skill_sub_intermediate;

  /// No description provided for @skill_sub_advanced.
  ///
  /// In en, this message translates to:
  /// **'Competitive level'**
  String get skill_sub_advanced;

  /// No description provided for @listing_price_ask.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get listing_price_ask;

  /// No description provided for @listing_price_aed.
  ///
  /// In en, this message translates to:
  /// **'AED {amount}'**
  String listing_price_aed(String amount);

  /// No description provided for @game_price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get game_price;

  /// No description provided for @game_price_hint.
  ///
  /// In en, this message translates to:
  /// **'Price per player, in AED'**
  String get game_price_hint;

  /// No description provided for @game_price_sub.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 for a free game'**
  String get game_price_sub;

  /// No description provided for @game_price_required.
  ///
  /// In en, this message translates to:
  /// **'Enter a price — 0 means free'**
  String get game_price_required;

  /// No description provided for @game_price_unit.
  ///
  /// In en, this message translates to:
  /// **'AED'**
  String get game_price_unit;

  /// No description provided for @listing_popular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get listing_popular;

  /// No description provided for @meetup_setting.
  ///
  /// In en, this message translates to:
  /// **'Setting'**
  String get meetup_setting;

  /// No description provided for @meetup_setting_sub.
  ///
  /// In en, this message translates to:
  /// **'Where it takes place when there is no venue'**
  String get meetup_setting_sub;

  /// No description provided for @meetup_setting_required.
  ///
  /// In en, this message translates to:
  /// **'Choose Indoor or Outdoor'**
  String get meetup_setting_required;

  /// No description provided for @fav_toast_game_added.
  ///
  /// In en, this message translates to:
  /// **'Game added to favourites'**
  String get fav_toast_game_added;

  /// No description provided for @fav_toast_game_removed.
  ///
  /// In en, this message translates to:
  /// **'Game removed from favourites'**
  String get fav_toast_game_removed;

  /// No description provided for @fav_toast_venue_added.
  ///
  /// In en, this message translates to:
  /// **'Venue added to favourites'**
  String get fav_toast_venue_added;

  /// No description provided for @fav_toast_venue_removed.
  ///
  /// In en, this message translates to:
  /// **'Venue removed from favourites'**
  String get fav_toast_venue_removed;

  /// No description provided for @fav_toast_meetup_added.
  ///
  /// In en, this message translates to:
  /// **'Meetup added to favourites'**
  String get fav_toast_meetup_added;

  /// No description provided for @fav_toast_meetup_removed.
  ///
  /// In en, this message translates to:
  /// **'Meetup removed from favourites'**
  String get fav_toast_meetup_removed;

  /// No description provided for @fav_toast_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update favourites. Try again.'**
  String get fav_toast_error;

  /// Game card note: how many people the viewer follows are in the game. Count only.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} following}}'**
  String listing_following_joined(int count);

  /// Two game card notes on one line, joined by a middle dot.
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String listing_note_join(String first, String second);

  /// No description provided for @fav_title.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get fav_title;

  /// No description provided for @fav_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get fav_back;

  /// No description provided for @fav_ended.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get fav_ended;

  /// No description provided for @fav_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get fav_remove;

  /// No description provided for @fav_empty_venues_title.
  ///
  /// In en, this message translates to:
  /// **'No favourite venues yet.'**
  String get fav_empty_venues_title;

  /// No description provided for @fav_empty_venues_body.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a venue to save it here.'**
  String get fav_empty_venues_body;

  /// No description provided for @fav_empty_games_title.
  ///
  /// In en, this message translates to:
  /// **'No favourite games yet.'**
  String get fav_empty_games_title;

  /// No description provided for @fav_empty_games_body.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a game to save it here.'**
  String get fav_empty_games_body;

  /// No description provided for @fav_empty_meetups_title.
  ///
  /// In en, this message translates to:
  /// **'No favourite meetups yet.'**
  String get fav_empty_meetups_title;

  /// No description provided for @fav_empty_meetups_body.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a meetup to save it here.'**
  String get fav_empty_meetups_body;

  /// No description provided for @fav_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your favourites.'**
  String get fav_load_failed;

  /// No description provided for @fav_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get fav_retry;

  /// No description provided for @fav_meta_players.
  ///
  /// In en, this message translates to:
  /// **'{n}/{cap} players'**
  String fav_meta_players(int n, int cap);

  /// No description provided for @fav_meta_going.
  ///
  /// In en, this message translates to:
  /// **'{n} going'**
  String fav_meta_going(int n);

  /// No description provided for @fav_meta_went.
  ///
  /// In en, this message translates to:
  /// **'{n} went'**
  String fav_meta_went(int n);

  /// No description provided for @location_intro_headline.
  ///
  /// In en, this message translates to:
  /// **'See what’s playing nearby.'**
  String get location_intro_headline;

  /// No description provided for @location_intro_body.
  ///
  /// In en, this message translates to:
  /// **'Your location is used to show nearby games and venues. Turn it on and we’ll keep things local.'**
  String get location_intro_body;

  /// No description provided for @location_intro_cta.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get location_intro_cta;

  /// No description provided for @location_intro_later.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get location_intro_later;

  /// No description provided for @location_intro_denied.
  ///
  /// In en, this message translates to:
  /// **'Location is off for Dabbler. You can still choose your area yourself.'**
  String get location_intro_denied;

  /// No description provided for @location_intro_denied_forever.
  ///
  /// In en, this message translates to:
  /// **'Location is blocked for Dabbler. Turn it on in Settings to see nearby games and venues.'**
  String get location_intro_denied_forever;

  /// No description provided for @location_intro_service_off.
  ///
  /// In en, this message translates to:
  /// **'Location services are off on this device. Turn them on in Settings, then come back.'**
  String get location_intro_service_off;

  /// No description provided for @location_intro_open_settings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get location_intro_open_settings;

  /// No description provided for @location_intro_art.
  ///
  /// In en, this message translates to:
  /// **'A map with a red location pin'**
  String get location_intro_art;

  /// No description provided for @manual_location_divider.
  ///
  /// In en, this message translates to:
  /// **'or choose from list'**
  String get manual_location_divider;

  /// No description provided for @manual_location_search_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Search locations...'**
  String get manual_location_search_placeholder;

  /// No description provided for @manual_location_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No locations found'**
  String get manual_location_empty_title;

  /// No description provided for @manual_location_empty_text.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get manual_location_empty_text;

  /// No description provided for @manual_location_set_toast.
  ///
  /// In en, this message translates to:
  /// **'Location set to {name}'**
  String manual_location_set_toast(String name);

  /// No description provided for @manual_location_set_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your location. Try again.'**
  String get manual_location_set_failed;

  /// No description provided for @manual_location_updated_toast.
  ///
  /// In en, this message translates to:
  /// **'Location updated'**
  String get manual_location_updated_toast;

  /// No description provided for @manual_location_fetch_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get your location. Try again.'**
  String get manual_location_fetch_failed;

  /// No description provided for @messaging_chat_title.
  ///
  /// In en, this message translates to:
  /// **'Game chat'**
  String get messaging_chat_title;

  /// No description provided for @messaging_chat_open.
  ///
  /// In en, this message translates to:
  /// **'Open game chat'**
  String get messaging_chat_open;

  /// No description provided for @messaging_chat_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading messages'**
  String get messaging_chat_loading;

  /// No description provided for @messaging_chat_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get messaging_chat_empty_title;

  /// No description provided for @messaging_chat_empty_body.
  ///
  /// In en, this message translates to:
  /// **'Say hello to the players in this game.'**
  String get messaging_chat_empty_body;

  /// No description provided for @messaging_meetup_chat_empty.
  ///
  /// In en, this message translates to:
  /// **'Say hello to the people in this meetup.'**
  String get messaging_meetup_chat_empty;

  /// No description provided for @messaging_chat_composer_hint.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get messaging_chat_composer_hint;

  /// No description provided for @messaging_chat_send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get messaging_chat_send;

  /// No description provided for @messaging_chat_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get messaging_chat_retry;

  /// No description provided for @messaging_chat_offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Messages will load when you reconnect.'**
  String get messaging_chat_offline;

  /// No description provided for @messaging_chat_offline_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get messaging_chat_offline_retry;

  /// KAN-609 Offline banner text when the device has no internet connection and the app shows saved content (banner visual: its own design ticket). Wire in: KAN-610.
  ///
  /// In en, this message translates to:
  /// **'No internet connection – offline mode'**
  String get offline_banner_offline;

  /// KAN-609 Banner text when the connection is slow or unstable; content still loads in the background. Wire in: KAN-610.
  ///
  /// In en, this message translates to:
  /// **'Poor connection – updates may be slow'**
  String get offline_banner_poor;

  /// KAN-609 Short hint shown with cached feed, listings, profile or detail content while it is not fresh. Wire in: KAN-610.
  ///
  /// In en, this message translates to:
  /// **'Showing saved content'**
  String get offline_saved_content_hint;

  /// KAN-609 Non-blocking message (toast or inline line) when a refresh fails and the cached content stays on screen. Wire in: KAN-610.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh. Showing saved content.'**
  String get offline_refresh_failed;

  /// KAN-609 Tappable row at the end of a list when loading the next page fails; tapping retries. Wire in: KAN-610.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more. Tap to retry.'**
  String get offline_load_more_failed;

  /// KAN-609 Visible failure state next to a setting that was saved on the device but could not be synced; tapping retries. Wire in: KAN-608.
  ///
  /// In en, this message translates to:
  /// **'Not synced. Tap to retry.'**
  String get offline_setting_not_synced;

  /// KAN-609 Generic localized replacement for raw sign-in and one-time-code (OTP) error text. Never append the raw error. Wire in: KAN-606.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t complete sign-in. Check your connection and try again.'**
  String get offline_auth_error_generic;

  /// KAN-609 Message of the start-up failure screen (shown before the app and its localization are ready). Wire in: KAN-602.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the app. Please try again.'**
  String get offline_bootstrap_failed;

  /// KAN-612 Inline/snackbar message when the user taps Create on a post, a game or a meetup while offline. Nothing is sent and the form is kept.
  ///
  /// In en, this message translates to:
  /// **'Creating needs an internet connection. Nothing was created, and what you typed is still here.'**
  String get offline_create_refused;

  /// No description provided for @messaging_chat_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this chat. Try again.'**
  String get messaging_chat_error;

  /// No description provided for @messaging_chat_older_load.
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get messaging_chat_older_load;

  /// No description provided for @messaging_chat_older_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading earlier messages'**
  String get messaging_chat_older_loading;

  /// No description provided for @messaging_chat_older_error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load earlier messages. Try again.'**
  String get messaging_chat_older_error;

  /// No description provided for @messaging_chat_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get messaging_chat_today;

  /// No description provided for @messaging_chat_yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get messaging_chat_yesterday;

  /// No description provided for @messaging_chat_game_finished.
  ///
  /// In en, this message translates to:
  /// **'Game finished'**
  String get messaging_chat_game_finished;

  /// No description provided for @messaging_chat_closed_ended.
  ///
  /// In en, this message translates to:
  /// **'This game has ended. You can read the chat but not send messages.'**
  String get messaging_chat_closed_ended;

  /// No description provided for @messaging_chat_closed_cancelled.
  ///
  /// In en, this message translates to:
  /// **'This game was cancelled. You can read the chat but not send messages.'**
  String get messaging_chat_closed_cancelled;

  /// No description provided for @messaging_chat_mute.
  ///
  /// In en, this message translates to:
  /// **'Mute chat'**
  String get messaging_chat_mute;

  /// No description provided for @messaging_chat_unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute chat'**
  String get messaging_chat_unmute;

  /// No description provided for @messaging_chat_muted.
  ///
  /// In en, this message translates to:
  /// **'Chat muted'**
  String get messaging_chat_muted;

  /// No description provided for @messaging_chat_mute_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the mute setting. Try again.'**
  String get messaging_chat_mute_failed;

  /// No description provided for @messaging_chat_message_options.
  ///
  /// In en, this message translates to:
  /// **'Message options'**
  String get messaging_chat_message_options;

  /// No description provided for @messaging_report_action.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get messaging_report_action;

  /// No description provided for @messaging_report_title.
  ///
  /// In en, this message translates to:
  /// **'Report message'**
  String get messaging_report_title;

  /// No description provided for @messaging_report_prompt.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this message?'**
  String get messaging_report_prompt;

  /// No description provided for @messaging_report_reason_spam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get messaging_report_reason_spam;

  /// No description provided for @messaging_report_reason_abuse.
  ///
  /// In en, this message translates to:
  /// **'Abuse'**
  String get messaging_report_reason_abuse;

  /// No description provided for @messaging_report_reason_hate.
  ///
  /// In en, this message translates to:
  /// **'Hate speech'**
  String get messaging_report_reason_hate;

  /// No description provided for @messaging_report_reason_harassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get messaging_report_reason_harassment;

  /// No description provided for @messaging_report_reason_nudity.
  ///
  /// In en, this message translates to:
  /// **'Nudity or sexual content'**
  String get messaging_report_reason_nudity;

  /// No description provided for @messaging_report_reason_illegal.
  ///
  /// In en, this message translates to:
  /// **'Illegal activity'**
  String get messaging_report_reason_illegal;

  /// No description provided for @messaging_report_reason_danger.
  ///
  /// In en, this message translates to:
  /// **'Danger to someone\'s safety'**
  String get messaging_report_reason_danger;

  /// No description provided for @messaging_report_reason_scam.
  ///
  /// In en, this message translates to:
  /// **'Scam or fraud'**
  String get messaging_report_reason_scam;

  /// No description provided for @messaging_report_reason_impersonation.
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get messaging_report_reason_impersonation;

  /// No description provided for @messaging_report_reason_other.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get messaging_report_reason_other;

  /// No description provided for @messaging_report_submit.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get messaging_report_submit;

  /// No description provided for @messaging_report_submitted.
  ///
  /// In en, this message translates to:
  /// **'Thanks. We received your report.'**
  String get messaging_report_submitted;

  /// No description provided for @messaging_report_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your report. Try again.'**
  String get messaging_report_failed;

  /// No description provided for @messaging_report_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get messaging_report_retry;

  /// No description provided for @messaging_report_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get messaging_report_done;

  /// No description provided for @messaging_report_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get messaging_report_cancel;

  /// No description provided for @messaging_block_action.
  ///
  /// In en, this message translates to:
  /// **'Block player'**
  String get messaging_block_action;

  /// No description provided for @messaging_block_title.
  ///
  /// In en, this message translates to:
  /// **'Block this player?'**
  String get messaging_block_title;

  /// No description provided for @messaging_block_body.
  ///
  /// In en, this message translates to:
  /// **'You won\'t see this player\'s messages in game chats. You can unblock them later in your settings.'**
  String get messaging_block_body;

  /// No description provided for @messaging_block_confirm.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get messaging_block_confirm;

  /// No description provided for @messaging_block_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get messaging_block_cancel;

  /// No description provided for @messaging_block_done.
  ///
  /// In en, this message translates to:
  /// **'Player blocked.'**
  String get messaging_block_done;

  /// No description provided for @messaging_block_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t block this player. Try again.'**
  String get messaging_block_failed;

  /// No description provided for @messaging_chat_unavailable_line.
  ///
  /// In en, this message translates to:
  /// **'This chat isn\'t available right now.'**
  String get messaging_chat_unavailable_line;

  /// No description provided for @messaging_chat_unavailable_action.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get messaging_chat_unavailable_action;

  /// No description provided for @messaging_chat_removed_line.
  ///
  /// In en, this message translates to:
  /// **'You can no longer view this chat.'**
  String get messaging_chat_removed_line;

  /// No description provided for @messaging_chat_removed_action.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get messaging_chat_removed_action;

  /// No description provided for @messaging_reason_not_a_member.
  ///
  /// In en, this message translates to:
  /// **'Only players in this game can use this chat. Go back.'**
  String get messaging_reason_not_a_member;

  /// No description provided for @messaging_reason_left_read_only.
  ///
  /// In en, this message translates to:
  /// **'You left this game. You can read earlier messages but can\'t send new ones.'**
  String get messaging_reason_left_read_only;

  /// No description provided for @messaging_reason_blocked.
  ///
  /// In en, this message translates to:
  /// **'You can\'t send messages in this chat. Go back.'**
  String get messaging_reason_blocked;

  /// KAN-557 Shown when starting a DM is refused with under_age. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Messaging is available from age 16.'**
  String get messaging_reason_under_age;

  /// No description provided for @messaging_reason_suspended.
  ///
  /// In en, this message translates to:
  /// **'Chat is turned off for your account. Contact support if you think this is a mistake.'**
  String get messaging_reason_suspended;

  /// No description provided for @messaging_reason_rate_limited.
  ///
  /// In en, this message translates to:
  /// **'You\'re sending messages too fast. Wait a moment, then try again.'**
  String get messaging_reason_rate_limited;

  /// No description provided for @messaging_reason_not_found.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this chat. Go back and open it again.'**
  String get messaging_reason_not_found;

  /// No description provided for @messaging_reason_invalid_request.
  ///
  /// In en, this message translates to:
  /// **'Your message couldn\'t be sent. Check it and try again.'**
  String get messaging_reason_invalid_request;

  /// No description provided for @messaging_reason_unknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get messaging_reason_unknown;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messaging_list_title;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messaging_list_home_icon_label;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Loading your chats'**
  String get messaging_list_loading;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get messaging_list_empty_title;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Chats for your games show up here. Join a game to start talking.'**
  String get messaging_list_empty_body;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your chats'**
  String get messaging_list_error_title;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get messaging_list_error_body;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get messaging_list_error_retry;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Can send'**
  String get messaging_list_state_send;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get messaging_list_state_read_only;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You left'**
  String get messaging_list_state_left;

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review. Row title when the game has no title; sport is the sport's name.
  ///
  /// In en, this message translates to:
  /// **'{sport} game'**
  String messaging_list_fallback_title(String sport);

  /// KAN-549 Messages list. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get messaging_list_fallback_unknown_sport;

  /// KAN-562 Start-DM refusal: the daily cap on new direct messages (Worker reason dm_cap_reached, HTTP 429). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You\'ve started as many new conversations as you can today. Try again tomorrow.'**
  String get messaging_reason_dm_cap_reached;

  /// KAN-562 Messages list empty state title (games and direct messages). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get messaging_list_empty_dm_title;

  /// KAN-562 Messages list empty state body (games and direct messages). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Your game chats and direct messages show up here.'**
  String get messaging_list_empty_dm_body;

  /// KAN-562 DM row name when the other person has no public name. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Dabbler user'**
  String get messaging_dm_fallback_name;

  /// KAN-562 DM row quiet label (no sport). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Direct message'**
  String get messaging_dm_kind_label;

  /// KAN-562 DM row: accessibility text for the muted mark. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get messaging_dm_muted_label;

  /// KAN-562 DM row label when the conversation is read-only (blocked, or the other person is unavailable). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You can\'t reply'**
  String get messaging_dm_read_only_label;

  /// KAN-556 DM thread: overflow button label and options sheet title. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Conversation options'**
  String get messaging_dm_options_title;

  /// KAN-556 DM overflow item: mute this conversation. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get messaging_dm_menu_mute;

  /// KAN-556 DM overflow item: unmute this conversation. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get messaging_dm_menu_unmute;

  /// KAN-556 DM overflow item: block the other person (opens the existing block confirmation). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get messaging_dm_menu_block;

  /// KAN-556 DM overflow item: report the other person's latest message (existing report flow). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Report user'**
  String get messaging_dm_menu_report;

  /// KAN-556 DM read-only line replacing the composer when the caller blocked the other person. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You blocked this person, so you can\'t send messages here.'**
  String get messaging_dm_read_only_you_blocked;

  /// KAN-556 DM read-only line when the other person blocked the caller. Does not say who blocked. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You can\'t send messages to this person.'**
  String get messaging_dm_read_only_blocked_you;

  /// KAN-556 DM read-only line when the other person's account is deleted or banned. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'This account is no longer available.'**
  String get messaging_dm_read_only_gone;

  /// KAN-556 DM: shown when mute/unmute was refused and the toggle went back. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change notifications for this chat. Try again.'**
  String get messaging_dm_mute_failed;

  /// KAN-556 DM header: accessibility hint on the name and avatar. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Opens their profile'**
  String get messaging_dm_header_hint;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Message reports'**
  String get admin_message_reports_title;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Message reports'**
  String get admin_message_reports_overview_row;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Reports on chat messages'**
  String get admin_message_reports_overview_row_hint;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Loading reports'**
  String get admin_message_reports_loading;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Report {id}'**
  String admin_message_reports_row_id(String id);

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Read this message'**
  String get admin_message_reports_read_action;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Reported message'**
  String get admin_message_reports_panel_title;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get admin_message_reports_panel_close;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Loading message'**
  String get admin_message_reports_panel_loading;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this. It is not saved.'**
  String get admin_message_reports_panel_note;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'No message reports'**
  String get admin_message_reports_empty_title;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Reports on chat messages appear here.'**
  String get admin_message_reports_empty_body;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load reports'**
  String get admin_message_reports_error_title;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get admin_message_reports_error_body;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get admin_message_reports_error_retry;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Only admins can read reported messages.'**
  String get admin_message_reports_refusal_not_a_moderator;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'This message is no longer available.'**
  String get admin_message_reports_refusal_not_found;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Try again later.'**
  String get admin_message_reports_refusal_rate_limited;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this message. Try again.'**
  String get admin_message_reports_refusal_other;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get admin_message_reports_reason_spam;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Abuse'**
  String get admin_message_reports_reason_abuse;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Hate'**
  String get admin_message_reports_reason_hate;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get admin_message_reports_reason_harassment;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Nudity'**
  String get admin_message_reports_reason_nudity;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Illegal'**
  String get admin_message_reports_reason_illegal;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get admin_message_reports_reason_danger;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Scam'**
  String get admin_message_reports_reason_scam;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get admin_message_reports_reason_impersonation;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get admin_message_reports_reason_other;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Unspecified reason'**
  String get admin_message_reports_reason_unknown;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get admin_message_reports_status_open;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get admin_message_reports_status_triage;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Escalated'**
  String get admin_message_reports_status_escalated;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get admin_message_reports_status_resolved;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get admin_message_reports_status_dismissed;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get admin_message_reports_status_duplicate;

  /// KAN-552 admin Reports screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Unknown status'**
  String get admin_message_reports_status_unknown;

  /// KAN-557 Message action on another user's profile. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messaging_dm_action_label;

  /// KAN-557 Message action on another user's profile. Arabic is PROVISIONAL pending content review. Screen-reader label of the icon button.
  ///
  /// In en, this message translates to:
  /// **'Send a direct message'**
  String get messaging_dm_action_semantic;

  /// KAN-559 Messages list: the meetup row's quiet kind label (the meetup mark). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Meetup'**
  String get messaging_meetup_mark_label;

  /// KAN-559 Messages list: the meetup row's kind label with its start date and time. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Meetup · {time}'**
  String messaging_meetup_kind_time(String time);

  /// KAN-1093 Messages list: a class chat row's kind label with its start date and time.
  ///
  /// In en, this message translates to:
  /// **'Class · {time}'**
  String messaging_class_kind_time(String time);

  /// KAN-1093 Messages list: a course chat row's kind label with its first session's date and time.
  ///
  /// In en, this message translates to:
  /// **'Course · {time}'**
  String messaging_course_kind_time(String time);

  /// KAN-1093 class or course chat: the composer notice once the class or course has ended or was cancelled.
  ///
  /// In en, this message translates to:
  /// **'This class is over or was cancelled. You can read the chat but not send messages.'**
  String get messaging_class_chat_closed;

  /// KAN-1093 class chat header: the action that opens the class detail screen.
  ///
  /// In en, this message translates to:
  /// **'Class details'**
  String get messaging_class_chat_details;

  /// KAN-1093 course chat header: the action that opens the course detail screen.
  ///
  /// In en, this message translates to:
  /// **'Course details'**
  String get messaging_course_chat_details;

  /// KAN-1093 class chat: the empty state text before anyone has written.
  ///
  /// In en, this message translates to:
  /// **'Say hello to everyone in this class.'**
  String get messaging_class_chat_empty;

  /// KAN-1093 course chat: the empty state text before anyone has written.
  ///
  /// In en, this message translates to:
  /// **'Say hello to everyone in this course.'**
  String get messaging_course_chat_empty;

  /// KAN-559 meetup detail: the meetup chat entry (open). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Meetup chat'**
  String get messaging_meetup_chat_open;

  /// KAN-559 meetup detail: the meetup chat entry (semantic). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Open the meetup chat'**
  String get messaging_meetup_chat_semantic;

  /// KAN-559 meetup detail: the meetup chat entry (unavailable). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Meetup chat is not available yet'**
  String get messaging_meetup_chat_unavailable;

  /// KAN-570 Shown when the password sign-in succeeded but loading the profile or starting the session failed. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You are signed in, but we couldn\'t load your account. Try again.'**
  String get email_password_error_profile_failed;

  /// KAN-602 Shown on the sign-in, code and email-verification screens when the profile lookup after sign-in could not be completed. The user stays on the screen. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check your account right now. Check your connection and try again.'**
  String get auth_profile_check_failed;

  /// KAN-602 Retry action beside the profile-check failure message. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get auth_profile_check_retry;

  /// KAN-602 Generic code-screen error; replaces raw exception text. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get auth_otp_generic_error;

  /// KAN-602 Toast when resending the code fails; replaces raw exception text. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send a new code. Please try again.'**
  String get auth_otp_resend_failed;

  /// KAN-579 DM header subtitle while the other person types (design frame 25). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get messaging_typing_dm;

  /// KAN-579 Group typing label, one person (design section 10). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'{name} is typing'**
  String messaging_typing_one(String name);

  /// KAN-579 Group typing label, two people. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} are typing'**
  String messaging_typing_two(String first, String second);

  /// KAN-579 Group typing label, three or more people; count is the number of OTHERS (at least 2). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'{name} and {count} others are typing'**
  String messaging_typing_many(String name, int count);

  /// KAN-579 Name shown in a typing label when the typer's name could not be loaded. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get messaging_typing_someone;

  /// KAN-582 GIF picker search field placeholder. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Search GIPHY…'**
  String get composer_gif_search_placeholder;

  /// KAN-582 GIPHY attribution line under the GIF picker (provider credit; keep the brand name). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Powered by GIPHY'**
  String get composer_gif_attribution;

  /// KAN-582 GIF picker: no results for the search. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'No GIFs found'**
  String get composer_gif_empty;

  /// KAN-582 GIF picker offline banner title. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get composer_gif_offline_title;

  /// KAN-582 GIF picker offline banner text. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get composer_gif_offline_text;

  /// KAN-582 GIF picker: the provider is unavailable (error banner title). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'GIFs aren\'t available right now'**
  String get composer_gif_unavailable_title;

  /// KAN-582 GIF picker unavailable banner text. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'You can still send text. Try again later.'**
  String get composer_gif_unavailable_text;

  /// KAN-582 GIF picker retry action on the offline and unavailable banners. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get composer_gif_retry;

  /// KAN-582 Accessible name of the chat composer's attach control (opens the GIF picker). Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Add a GIF'**
  String get messaging_chat_attach_gif;

  /// KAN-582 Mark on a GIF in a chat thread: the kind and the provider credit. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'GIF · GIPHY'**
  String get messaging_gif_badge;

  /// KAN-582 Screen-reader label of a GIF message in a chat thread. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'GIF from GIPHY'**
  String get messaging_gif_semantic;

  /// No description provided for @messaging_receipt_sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get messaging_receipt_sent;

  /// No description provided for @messaging_receipt_sending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get messaging_receipt_sending;

  /// No description provided for @messaging_receipt_retrying.
  ///
  /// In en, this message translates to:
  /// **'Retrying'**
  String get messaging_receipt_retrying;

  /// No description provided for @messaging_receipt_delivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get messaging_receipt_delivered;

  /// No description provided for @messaging_receipt_seen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get messaging_receipt_seen;

  /// No description provided for @messaging_receipt_not_sent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get messaging_receipt_not_sent;

  /// No description provided for @messaging_receipt_seen_everyone.
  ///
  /// In en, this message translates to:
  /// **'Seen by everyone'**
  String get messaging_receipt_seen_everyone;

  /// KAN-580 Group message receipt: how many recipients have seen it. Approved Messaging design, section 11.
  ///
  /// In en, this message translates to:
  /// **'Seen by {seen} of {total}'**
  String messaging_receipt_seen_by_count(int seen, int total);

  /// KAN-580 Group message receipt: how many recipients it reached. Approved Messaging design, section 11.
  ///
  /// In en, this message translates to:
  /// **'Delivered to {delivered} of {total}'**
  String messaging_receipt_delivered_to_count(int delivered, int total);

  /// No description provided for @messaging_receipts_title.
  ///
  /// In en, this message translates to:
  /// **'Message info'**
  String get messaging_receipts_title;

  /// No description provided for @messaging_receipts_seen_by.
  ///
  /// In en, this message translates to:
  /// **'Seen by'**
  String get messaging_receipts_seen_by;

  /// No description provided for @messaging_receipts_delivered_to.
  ///
  /// In en, this message translates to:
  /// **'Delivered to'**
  String get messaging_receipts_delivered_to;

  /// No description provided for @messaging_receipts_not_yet.
  ///
  /// In en, this message translates to:
  /// **'Not delivered yet'**
  String get messaging_receipts_not_yet;

  /// No description provided for @messaging_receipts_not_yet_short.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get messaging_receipts_not_yet_short;

  /// No description provided for @messaging_receipts_unknown_person.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get messaging_receipts_unknown_person;

  /// KAN-614 receipts stat-tile value when the whole group is in the state (Seen or Delivered).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get messaging_receipts_all;

  /// KAN-614 receipts stat-tile value when nobody is in the state (Not yet).
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get messaging_receipts_nobody;

  /// KAN-592 title of the sheet that picks the city a post is posted from, and the prefix of its pill.
  ///
  /// In en, this message translates to:
  /// **'Posted from'**
  String get composer_posted_from_title;

  /// KAN-592 composer pill showing the posting city.
  ///
  /// In en, this message translates to:
  /// **'Posted from {city}'**
  String composer_posted_from_pill(String city);

  /// KAN-592 composer pill label while no posting city is known.
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get composer_posted_from_choose;

  /// KAN-592 search field placeholder in the posting-city sheet.
  ///
  /// In en, this message translates to:
  /// **'Search cities'**
  String get composer_posted_from_search;

  /// KAN-592 line at the top of the posting-city sheet when it opens because Post was tapped with no city.
  ///
  /// In en, this message translates to:
  /// **'Choose the city you are posting from, then tap Post. Your draft is kept.'**
  String get composer_posted_from_prompt;

  /// KAN-592 empty result in the posting-city sheet.
  ///
  /// In en, this message translates to:
  /// **'No cities match that search'**
  String get composer_posted_from_none;

  /// KAN-592 header location of a post written before posting cities were recorded (CEO ruling: Dubai).
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get post_legacy_city;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Title of the chat Share drawer and the accessible name of the composer's attach control.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get messaging_share_title;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Share drawer row: choose a photo from the OS photo library.
  ///
  /// In en, this message translates to:
  /// **'Photo library'**
  String get messaging_share_gallery;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Share drawer row: take a photo with the camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get messaging_share_camera;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Share drawer row: choose an image file with the OS file picker.
  ///
  /// In en, this message translates to:
  /// **'Image file'**
  String get messaging_share_file;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Hint under the Image file row.
  ///
  /// In en, this message translates to:
  /// **'Images only'**
  String get messaging_share_file_hint;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Share drawer row: open the GIF search.
  ///
  /// In en, this message translates to:
  /// **'Search GIFs'**
  String get messaging_share_gif;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Hint under the Search GIFs row. The design leaves the credit in English in both languages; the Arabic is PROVISIONAL pending content review (the parity test needs an Arabic value).
  ///
  /// In en, this message translates to:
  /// **'Powered by GIPHY'**
  String get messaging_share_gif_hint;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Over an image while it uploads; percent is a whole number from 0 to 100.
  ///
  /// In en, this message translates to:
  /// **'Uploading · {percent}%'**
  String messaging_image_uploading(int percent);

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Accessible name of the cancel target on an uploading image.
  ///
  /// In en, this message translates to:
  /// **'Cancel upload'**
  String get messaging_image_cancel;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Accessible name of the retry target on an image whose upload failed.
  ///
  /// In en, this message translates to:
  /// **'Retry upload'**
  String get messaging_image_retry;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Over an image whose upload failed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get messaging_image_failed;

  /// KAN-581 Copy taken verbatim from the Messaging design (Messaging.dc.html, messaging.jsx). Accessible name of a settled image in the thread; opens it full screen.
  ///
  /// In en, this message translates to:
  /// **'Open image'**
  String get messaging_image_open;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Accessible name of the remove target on a queued photo above the composer.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get messaging_image_remove;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Closes the full-screen image.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get messaging_image_close;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Title of the full-screen image sheet.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get messaging_image_viewer_title;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Shown when a picked image is over the size limit, or the server refuses it as too large.
  ///
  /// In en, this message translates to:
  /// **'That image is too large to send.'**
  String get messaging_image_too_large;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Shown when a picked file is not a supported image, or the server refuses its type.
  ///
  /// In en, this message translates to:
  /// **'Only JPG, PNG and WebP images can be sent.'**
  String get messaging_image_unsupported;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Shown when the camera permission was refused.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Allow it in Settings to take a photo.'**
  String get messaging_image_camera_denied;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Shown when the photo library permission was refused.
  ///
  /// In en, this message translates to:
  /// **'Photo access is off. Allow it in Settings to choose a photo.'**
  String get messaging_image_library_denied;

  /// KAN-581 Copy written for this ticket; the design has no string for it. PROVISIONAL pending content review in EN and AR. Shown when picking an image failed for any other reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get that image. Try again.'**
  String get messaging_image_pick_failed;

  /// KAN-589 Settings dashboard tile and screen title for the device location and Saved places.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get settings_tile_location;

  /// KAN-589 owner-private saved places list on Settings > Location.
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get location_saved_places;

  /// KAN-589 Location.dc.html L27 page subtitle on Settings > Location.
  ///
  /// In en, this message translates to:
  /// **'Where you are on this device, and the private places you’ve named. Only you see this page.'**
  String get location_page_private;

  /// KAN-589 Location.dc.html L27/L30 Saved places section header.
  ///
  /// In en, this message translates to:
  /// **'Saved places · Private'**
  String get location_saved_places_header;

  /// KAN-589 Location.dc.html L27/L30 Saved places privacy note.
  ///
  /// In en, this message translates to:
  /// **'Only you see these. They name your location in the app and are never shown on your profile.'**
  String get location_saved_places_note;

  /// KAN-589 add-a-saved-place action on Settings > Location.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get location_add_place;

  /// KAN-589 shown when a custom label is chosen and its name is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for this place'**
  String get location_custom_name_required;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get sport_overview_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get sport_overview_tab_overview;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get sport_overview_tab_games;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Meetups'**
  String get sport_overview_tab_meetups;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get sport_overview_tab_venues;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get sport_overview_tab_posts;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get sport_overview_follow;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get sport_overview_following;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 follower} other{{count} followers}}'**
  String sport_overview_followers(int count);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Games in 7 days'**
  String get sport_overview_stat_games;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Meetups in 7 days'**
  String get sport_overview_stat_meetups;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get sport_overview_stat_venues;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Spaces'**
  String get sport_overview_stat_spaces;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get sport_overview_stat_posts;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get sport_overview_see_all;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Next games'**
  String get sport_overview_section_games;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get sport_overview_section_venues;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Latest posts'**
  String get sport_overview_section_posts;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get sport_overview_switch_venues;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Spaces'**
  String get sport_overview_switch_spaces;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No games in the next 7 days'**
  String get sport_overview_empty_games_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'When someone creates a game for this sport, it shows here.'**
  String get sport_overview_empty_games_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No meetups in the next 7 days'**
  String get sport_overview_empty_meetups_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'When someone creates a meetup for this sport, it shows here.'**
  String get sport_overview_empty_meetups_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No venues yet'**
  String get sport_overview_empty_venues_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No venue offers this sport in the chosen city.'**
  String get sport_overview_empty_venues_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No spaces yet'**
  String get sport_overview_empty_spaces_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No space for this sport in the chosen city.'**
  String get sport_overview_empty_spaces_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get sport_overview_empty_posts_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Posts tagged with this sport show here.'**
  String get sport_overview_empty_posts_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this'**
  String get sport_overview_error_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Nothing is shown until it loads.'**
  String get sport_overview_error_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sport_overview_retry;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get sport_overview_load_more;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'This sport isn\'t available'**
  String get sport_overview_page_error_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'It may have been removed, or the page couldn\'t load.'**
  String get sport_overview_page_error_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get sport_overview_city_label;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get sport_overview_city_all;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get sport_overview_city_pick_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Clear city'**
  String get sport_overview_city_clear;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Pick a city to see what\'s on'**
  String get sport_overview_city_cta_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'This only filters this page. Your location stays as it is.'**
  String get sport_overview_city_cta_text;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Choose a city'**
  String get sport_overview_city_cta_button;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No listings are grouped under {city} yet, so this shows every city.'**
  String sport_overview_city_unmapped(String city);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Followed by {a}'**
  String sport_overview_mutual_one(String a);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Followed by {a} and {b}'**
  String sport_overview_mutual_two(String a, String b);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Followed by {a}, {b} and {c}'**
  String sport_overview_mutual_three(String a, String b, String c);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get sport_overview_create_game;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your Following. Try again.'**
  String get sport_overview_follow_failed;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'You must follow at least one sport.'**
  String get sport_overview_unfollow_last;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'You play this sport, so you can\'t unfollow it.'**
  String get sport_overview_unfollow_practicing;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'This is your primary sport, so you can\'t unfollow it.'**
  String get sport_overview_unfollow_primary;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Do you want to create profile?'**
  String get sport_overview_join_profile_title;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'You need a {sport} profile to join. It adds {sport} to the sports you play and follow.'**
  String sport_overview_join_profile_text(String sport);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get sport_overview_join_profile_yes;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get sport_overview_join_profile_no;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create your profile, so you haven\'t joined. Try again.'**
  String get sport_overview_join_profile_failed;

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'{price} AED / hour'**
  String sport_overview_space_price(String price);

  /// KAN-622 Sport Overview page.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} players'**
  String sport_overview_space_capacity(int count);

  /// KAN-622 entry from a sport chip.
  ///
  /// In en, this message translates to:
  /// **'Open {sport} page'**
  String sport_overview_open_page(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get sport_overview_kind_plain;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Sport · {formats}'**
  String sport_overview_kind_formats(String formats);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Public sport page'**
  String get sport_overview_public_chip;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Follower} other{Followers}}'**
  String sport_overview_followers_label(int count);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get sport_overview_posts_label;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Create game or meetup'**
  String get sport_overview_create_game_or_meetup;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Follow to see {sport} posts and games.'**
  String sport_overview_follow_note(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Select a city to see {sport} near you'**
  String sport_overview_nocity_title(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Games, venues, places and posts are listed per city.'**
  String get sport_overview_nocity_text;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load {sport} in {city}'**
  String sport_overview_banner_title(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again. Following still works.'**
  String get sport_overview_banner_text;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get sport_overview_banner_action;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Nothing for {sport} in {city} yet'**
  String sport_overview_empty_all_title(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'No games, venues, places or posts here so far. Try another city.'**
  String get sport_overview_empty_all_text;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Change city'**
  String get sport_overview_change_city;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'No {sport} games in {city}'**
  String sport_overview_empty_games_city_title(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'No {sport} meetups in {city}'**
  String sport_overview_empty_meetups_city_title(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled in the next 7 days. Try another city.'**
  String get sport_overview_empty_next7_text;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'No {sport} venues in {city}'**
  String sport_overview_empty_venues_city_title(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Venues are businesses with bookable spaces for {sport}.'**
  String sport_overview_empty_venues_city_text(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'No {sport} spaces in {city}'**
  String sport_overview_empty_spaces_city_title(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Spaces are the pitches and courts you book inside a venue.'**
  String get sport_overview_empty_spaces_city_text;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Play {sport} in {city}'**
  String sport_overview_play_in(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days'**
  String get sport_overview_next_7_days;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Games & meetups'**
  String get sport_overview_tile_games_meetups;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'To book'**
  String get sport_overview_tile_venues_sub;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Inside venues'**
  String get sport_overview_tile_spaces_sub;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 game} other{{count} games}}'**
  String sport_overview_count_games(int count);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 meetup} other{{count} meetups}}'**
  String sport_overview_count_meetups(int count);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 venue} other{{count} venues}}'**
  String sport_overview_count_venues(int count);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bookable space} other{{count} bookable spaces}}'**
  String sport_overview_count_spaces(int count);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 post} other{{count} posts}}'**
  String sport_overview_count_posts(int count);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Next: {when}'**
  String sport_overview_hero_next(String when);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Top venues'**
  String get sport_overview_section_top_venues;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days in {city} · soonest first'**
  String sport_overview_sub_next7(String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Businesses with {sport} spaces in {city} · top rated first'**
  String sport_overview_sub_venues(String sport, String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Pitches inside venues in {city} · lowest price first'**
  String sport_overview_sub_spaces(String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Tagged {sport} · newest first'**
  String sport_overview_sub_posts(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get sport_overview_join;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get sport_overview_book;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'per hour'**
  String get sport_overview_per_hour;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'AED'**
  String get sport_overview_currency;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Changes this page only. Your location on this device stays {city}.'**
  String sport_overview_city_sheet_note_device(String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Changes this page only. Your location on this device isn’t changed.'**
  String get sport_overview_city_sheet_note;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Use my location · {city}'**
  String sport_overview_city_use_device(String city);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Unfollow {sport}?'**
  String sport_overview_unfollow_title(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'{sport} posts and games stop appearing in your feed. Your sports profile isn’t affected.'**
  String sport_overview_unfollow_text(String sport);

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get sport_overview_unfollow_confirm;

  /// KAN-591 Sport Overview v2.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sport_overview_unfollow_cancel;

  /// No description provided for @listing_choose_city_title.
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get listing_choose_city_title;

  /// No description provided for @listing_select_city.
  ///
  /// In en, this message translates to:
  /// **'Select city'**
  String get listing_select_city;

  /// KAN-628 city-first CTA when no city is set (intro screen and device section).
  ///
  /// In en, this message translates to:
  /// **'Select city'**
  String get location_intro_select_city;

  /// KAN-640 first line of the Location intro (Location.dc.html `welcome`), first name only.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String location_intro_kicker(String name);

  /// No description provided for @location_intro_title.
  ///
  /// In en, this message translates to:
  /// **'Where do you play?'**
  String get location_intro_title;

  /// No description provided for @location_intro_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your city decides which games, venues and meetups you see. Adding an area turns on distances.'**
  String get location_intro_subtitle;

  /// No description provided for @location_intro_manual.
  ///
  /// In en, this message translates to:
  /// **'Enter location manually'**
  String get location_intro_manual;

  /// No description provided for @location_intro_detecting.
  ///
  /// In en, this message translates to:
  /// **'Finding your area'**
  String get location_intro_detecting;

  /// No description provided for @location_intro_try_again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get location_intro_try_again;

  /// No description provided for @location_intro_denied_title.
  ///
  /// In en, this message translates to:
  /// **'Location access is off'**
  String get location_intro_denied_title;

  /// No description provided for @location_intro_denied_message.
  ///
  /// In en, this message translates to:
  /// **'Turn it on in Settings, or enter your city yourself.'**
  String get location_intro_denied_message;

  /// No description provided for @location_intro_no_gps_title.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t get a GPS fix'**
  String get location_intro_no_gps_title;

  /// No description provided for @location_intro_no_gps_message.
  ///
  /// In en, this message translates to:
  /// **'Location services may be off or the signal is weak. Try again, or enter your city.'**
  String get location_intro_no_gps_message;

  /// No description provided for @location_intro_country_title.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get location_intro_country_title;

  /// No description provided for @location_intro_country_change.
  ///
  /// In en, this message translates to:
  /// **'Change country'**
  String get location_intro_country_change;

  /// No description provided for @manual_location_search_city.
  ///
  /// In en, this message translates to:
  /// **'Search for a city'**
  String get manual_location_search_city;

  /// No description provided for @manual_location_change_city.
  ///
  /// In en, this message translates to:
  /// **'Change city'**
  String get manual_location_change_city;

  /// No description provided for @manual_location_area_hint.
  ///
  /// In en, this message translates to:
  /// **'Only areas in this city are listed.'**
  String get manual_location_area_hint;

  /// No description provided for @manual_location_search_area.
  ///
  /// In en, this message translates to:
  /// **'Search areas in {city}'**
  String manual_location_search_area(String city);

  /// No description provided for @manual_location_areas_in.
  ///
  /// In en, this message translates to:
  /// **'Areas in {city}'**
  String manual_location_areas_in(String city);

  /// KAN-628 section title of the device location block in Settings > Location.
  ///
  /// In en, this message translates to:
  /// **'Device location'**
  String get location_settings_device_title;

  /// KAN-589 Section heading on Settings > Location above Saved places. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Location on this device'**
  String get location_device_section;

  /// KAN-589 Segmented option: the logo label follows this device's GPS. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get location_mode_auto;

  /// KAN-589 Segmented option: the user picks the place. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get location_mode_manual;

  /// KAN-589 Caption under the section when Auto is on. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Follows this device\'s location.'**
  String get location_mode_auto_hint;

  /// KAN-589 Caption under the section when Manual is on. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'You choose where you are.'**
  String get location_mode_manual_hint;

  /// KAN-589 Action that opens the City/Area picker in Manual mode. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get location_mode_change;

  /// KAN-589 Manual mode with no place picked yet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'No place chosen'**
  String get location_mode_none_chosen;

  /// KAN-589 Error state of the saved places list. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Could not load locations'**
  String get saved_places_load_error;

  /// KAN-589 toast when saving a place fails; the sheet stays open. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save this location. Try again.'**
  String get saved_places_save_failed;

  /// KAN-589 Empty state title. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'No saved locations yet'**
  String get saved_places_empty_title;

  /// KAN-589 Empty state body. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Save your home, work, or favourite spots so you can quickly tag them in posts.'**
  String get saved_places_empty_text;

  /// KAN-589 Empty state action. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Add your first location'**
  String get saved_places_add_first;

  /// KAN-589 Swipe action and dialog confirm for a saved place. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get saved_places_delete;

  /// KAN-589 Delete confirmation title. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Delete location?'**
  String get saved_places_delete_title;

  /// KAN-589 Delete confirmation body. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{label}\" from your saved locations?'**
  String saved_places_delete_body(String label);

  /// KAN-589 Accessibility label of the star button. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Set as primary'**
  String get saved_places_set_primary;

  /// KAN-589 Accessibility label of the edit button. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get saved_places_rename;

  /// KAN-589 Rename dialog title. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Rename location'**
  String get saved_places_rename_title;

  /// KAN-589 Placeholder of the custom name field. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Custom name'**
  String get saved_places_custom_name;

  /// KAN-589 Saved place label chip. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get saved_places_label_school;

  /// KAN-589 Saved place label chip. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get saved_places_label_current;

  /// KAN-589 Title of the save sheet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Save this location'**
  String get saved_places_save_title;

  /// KAN-589 Badge when the fix has no accuracy. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Unknown accuracy'**
  String get saved_places_accuracy_unknown;

  /// KAN-589 Search field hint in the save sheet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Search for a place…'**
  String get saved_places_search_hint;

  /// KAN-589 Heading of the label chips in the save sheet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get saved_places_label;

  /// KAN-589 Placeholder for a custom label name. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'e.g. My gym, Parents\' house'**
  String get saved_places_custom_hint;

  /// KAN-589 Toggle row in the save sheet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Set as primary location'**
  String get saved_places_primary_toggle;

  /// KAN-589 Save button in the save sheet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Save location'**
  String get saved_places_save_action;

  /// KAN-589 Use-once button in the save sheet. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Use once'**
  String get saved_places_use_once;

  /// KAN-589 shown in place of the map on Settings > Location when the map cannot load (no map key). AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Map unavailable'**
  String get location_map_unavailable;

  /// KAN-589 label of a location that comes from the device GPS. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get location_current_label;

  /// KAN-589 confirm button of the Set location point picker. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Use this location'**
  String get location_point_use;

  /// KAN-589 label of a point picked on the map without a place name. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Selected location'**
  String get location_point_selected;

  /// KAN-589 hint under the Set location map. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Search a place, or tap the map to move the pin.'**
  String get location_point_hint;

  /// KAN-589 toast when a new saved place is within 25 m of another saved place; nothing is saved. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'You already have a saved place at this location.'**
  String get saved_places_duplicate;

  /// KAN-589 toast when deleting a saved place fails. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete this place. Try again.'**
  String get saved_places_delete_failed;

  /// KAN-589 place search dropdown with no match. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get location_search_no_results;

  /// KAN-589 place search dropdown when the search request failed. AR pending content review.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load results'**
  String get location_search_failed;

  /// KAN-650 onboarding intention copy. AR signed off by content-manager (KAN-681).
  ///
  /// In en, this message translates to:
  /// **'What brings you to Dabbler?'**
  String get onb_intention_title;

  /// KAN-650 onboarding intention copy. AR signed off by content-manager (KAN-681).
  ///
  /// In en, this message translates to:
  /// **'Choose what brings you here. Your choice helps us understand your goals.'**
  String get onb_intention_subtitle;

  /// KAN-650 onboarding intention copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Connect & play'**
  String get onb_intention_connect_play;

  /// KAN-650 onboarding intention copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Play & organise'**
  String get onb_intention_play_organise;

  /// KAN-650 onboarding intention copy. AR signed off by content-manager (KAN-681).
  ///
  /// In en, this message translates to:
  /// **'Organise sport events'**
  String get onb_intention_organise;

  /// KAN-650 onboarding intention copy. AR signed off by content-manager (KAN-681).
  ///
  /// In en, this message translates to:
  /// **'Host sports & events'**
  String get onb_intention_host_games;

  /// KAN-681 step 2 card helper text, from Auth and Onboarding.dc.html INTENTIONS.
  ///
  /// In en, this message translates to:
  /// **'Follow sports, meet people and join the fun.'**
  String get onb_intention_connect_play_body;

  /// KAN-681 step 2 card helper text, from Auth and Onboarding.dc.html INTENTIONS.
  ///
  /// In en, this message translates to:
  /// **'Join games and bring people together for your own.'**
  String get onb_intention_play_organise_body;

  /// KAN-681 step 2 card helper text, from Auth and Onboarding.dc.html INTENTIONS.
  ///
  /// In en, this message translates to:
  /// **'Bring players together and organise games and meetups.'**
  String get onb_intention_organise_body;

  /// KAN-681 step 2 card helper text, from Auth and Onboarding.dc.html INTENTIONS.
  ///
  /// In en, this message translates to:
  /// **'Host players at your venue, or coach classes and courses.'**
  String get onb_intention_host_games_body;

  /// KAN-650 onboarding intention copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onb_intention_continue;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'This account already has a profile. Please continue with the existing sign-in flow.'**
  String get onb_error_legacy_profile_requires_existing_flow;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Your profile needs an update before you can continue. Please try again later.'**
  String get onb_error_profile_migration_required;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Changing the account type isn’t supported yet.'**
  String get onb_error_persona_change_not_supported;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'An account can have only one profile.'**
  String get onb_error_single_profile_required;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'This profile can’t be converted right now.'**
  String get onb_error_persona_conversion_blocked;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t save that change. Please try again.'**
  String get onb_error_persona_write_via_rpc_only;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Your choice doesn’t match what we saved. Please choose again.'**
  String get onb_error_onboarding_intention_mismatch;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one sport to continue.'**
  String get onb_error_contributor_sports_incomplete;

  /// KAN-650 onboarding intention/error copy. AR pending content review unless reused.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get onb_error_generic;

  /// KAN-666 profile rating summary.
  ///
  /// In en, this message translates to:
  /// **'from {count, plural, =1{1 rating} other{{count} ratings}}'**
  String ratings_summary_from_count(int count);

  /// KAN-666 profile rating summary, screen reader label.
  ///
  /// In en, this message translates to:
  /// **'Rating {average} out of 5'**
  String ratings_summary_semantics(String average);

  /// KAN-667 map tile attribution, required by the OSM tile licence. Keep the © sign.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get map_attribution_osm;

  /// KAN-669 Games discovery: switch to the map view (semantic label of the toggle).
  ///
  /// In en, this message translates to:
  /// **'Show map'**
  String get games_view_map;

  /// KAN-669 Games discovery: switch back to the list view (semantic label of the toggle).
  ///
  /// In en, this message translates to:
  /// **'Show list'**
  String get games_view_list;

  /// KAN-669 empty state title when no upcoming public game matches the filters.
  ///
  /// In en, this message translates to:
  /// **'No games on the map'**
  String get games_map_empty_title;

  /// No description provided for @games_map_empty_text.
  ///
  /// In en, this message translates to:
  /// **'No upcoming public games match your filters. Change the filters or switch back to the list.'**
  String get games_map_empty_text;

  /// KAN-680 shown when creating a challenge without a sport.
  ///
  /// In en, this message translates to:
  /// **'Pick a sport for your challenge, then try again.'**
  String get challenge_error_sport_required;

  /// KAN-680 shown when the chosen sport key is not a known sport.
  ///
  /// In en, this message translates to:
  /// **'That sport isn\'t available. Choose one from the list.'**
  String get challenge_error_invalid_sport;

  /// KAN-680 shown when a non-organiser tries to create a challenge.
  ///
  /// In en, this message translates to:
  /// **'Only organiser accounts can create challenges.'**
  String get challenge_error_organiser_required;

  /// No description provided for @profile_upcoming_empty.
  ///
  /// In en, this message translates to:
  /// **'No games yet. Join one nearby or create your own.'**
  String get profile_upcoming_empty;

  /// No description provided for @profile_find_a_game.
  ///
  /// In en, this message translates to:
  /// **'Find a game'**
  String get profile_find_a_game;

  /// No description provided for @profile_section_sports_you_play.
  ///
  /// In en, this message translates to:
  /// **'Sports you play'**
  String get profile_section_sports_you_play;

  /// No description provided for @profile_stat_games_meetups.
  ///
  /// In en, this message translates to:
  /// **'Games & meetups'**
  String get profile_stat_games_meetups;

  /// No description provided for @profile_stat_new_hero_sub.
  ///
  /// In en, this message translates to:
  /// **'Join or organise one to start your list'**
  String get profile_stat_new_hero_sub;

  /// No description provided for @profile_stat_played.
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get profile_stat_played;

  /// No description provided for @profile_stat_organised.
  ///
  /// In en, this message translates to:
  /// **'Organised'**
  String get profile_stat_organised;

  /// No description provided for @bench_row_title.
  ///
  /// In en, this message translates to:
  /// **'Bench mode'**
  String get bench_row_title;

  /// No description provided for @bench_row_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get bench_row_off;

  /// No description provided for @bench_row_until.
  ///
  /// In en, this message translates to:
  /// **'On until {date}'**
  String bench_row_until(String date);

  /// No description provided for @bench_row_no_end.
  ///
  /// In en, this message translates to:
  /// **'On, no end date'**
  String get bench_row_no_end;

  /// No description provided for @bench_screen_title.
  ///
  /// In en, this message translates to:
  /// **'Bench mode'**
  String get bench_screen_title;

  /// No description provided for @bench_edit_title.
  ///
  /// In en, this message translates to:
  /// **'Edit bench'**
  String get bench_edit_title;

  /// No description provided for @bench_explain_title.
  ///
  /// In en, this message translates to:
  /// **'Take a break from the social side'**
  String get bench_explain_title;

  /// No description provided for @bench_explain_body.
  ///
  /// In en, this message translates to:
  /// **'Sit out for a while. You can still play and show up in game rosters.'**
  String get bench_explain_body;

  /// No description provided for @bench_paused_head.
  ///
  /// In en, this message translates to:
  /// **'Paused while on bench'**
  String get bench_paused_head;

  /// No description provided for @bench_paused_1.
  ///
  /// In en, this message translates to:
  /// **'You can’t post, comment or like'**
  String get bench_paused_1;

  /// No description provided for @bench_paused_2.
  ///
  /// In en, this message translates to:
  /// **'You’re hidden from the feed and search, as you choose'**
  String get bench_paused_2;

  /// No description provided for @bench_paused_3.
  ///
  /// In en, this message translates to:
  /// **'Friend requests are blocked, as you choose'**
  String get bench_paused_3;

  /// No description provided for @bench_keep_head.
  ///
  /// In en, this message translates to:
  /// **'Still works'**
  String get bench_keep_head;

  /// No description provided for @bench_keep_1.
  ///
  /// In en, this message translates to:
  /// **'Join and play games'**
  String get bench_keep_1;

  /// No description provided for @bench_keep_2.
  ///
  /// In en, this message translates to:
  /// **'Show up in game rosters'**
  String get bench_keep_2;

  /// No description provided for @bench_reason_label.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get bench_reason_label;

  /// No description provided for @bench_reason_placeholder.
  ///
  /// In en, this message translates to:
  /// **'A short note for yourself'**
  String get bench_reason_placeholder;

  /// No description provided for @bench_reason_helper.
  ///
  /// In en, this message translates to:
  /// **'Keep it short.'**
  String get bench_reason_helper;

  /// No description provided for @bench_end_label.
  ///
  /// In en, this message translates to:
  /// **'End date (optional)'**
  String get bench_end_label;

  /// No description provided for @bench_end_placeholder.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get bench_end_placeholder;

  /// No description provided for @bench_end_helper.
  ///
  /// In en, this message translates to:
  /// **'You can end bench earlier any time.'**
  String get bench_end_helper;

  /// No description provided for @bench_toggle_feed.
  ///
  /// In en, this message translates to:
  /// **'Hide me in the feed'**
  String get bench_toggle_feed;

  /// No description provided for @bench_toggle_feed_sub.
  ///
  /// In en, this message translates to:
  /// **'Your activity won’t appear in feeds.'**
  String get bench_toggle_feed_sub;

  /// No description provided for @bench_toggle_search.
  ///
  /// In en, this message translates to:
  /// **'Hide me in search'**
  String get bench_toggle_search;

  /// No description provided for @bench_toggle_search_sub.
  ///
  /// In en, this message translates to:
  /// **'People can’t find you by name.'**
  String get bench_toggle_search_sub;

  /// No description provided for @bench_toggle_friends.
  ///
  /// In en, this message translates to:
  /// **'Block friend requests'**
  String get bench_toggle_friends;

  /// No description provided for @bench_toggle_friends_sub.
  ///
  /// In en, this message translates to:
  /// **'No new requests while on bench.'**
  String get bench_toggle_friends_sub;

  /// No description provided for @bench_toggle_notifs.
  ///
  /// In en, this message translates to:
  /// **'Mute social notifications'**
  String get bench_toggle_notifs;

  /// No description provided for @bench_toggle_notifs_sub.
  ///
  /// In en, this message translates to:
  /// **'Likes, comments and friend activity stay quiet.'**
  String get bench_toggle_notifs_sub;

  /// No description provided for @bench_start.
  ///
  /// In en, this message translates to:
  /// **'Start bench'**
  String get bench_start;

  /// No description provided for @bench_save.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get bench_save;

  /// No description provided for @bench_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Start bench mode?'**
  String get bench_confirm_title;

  /// No description provided for @bench_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'This applies right away. You can end it any time.'**
  String get bench_confirm_body;

  /// No description provided for @bench_confirm_sum_feed.
  ///
  /// In en, this message translates to:
  /// **'Hidden in the feed'**
  String get bench_confirm_sum_feed;

  /// No description provided for @bench_confirm_sum_search.
  ///
  /// In en, this message translates to:
  /// **'Hidden in search'**
  String get bench_confirm_sum_search;

  /// No description provided for @bench_confirm_sum_friends.
  ///
  /// In en, this message translates to:
  /// **'Friend requests blocked'**
  String get bench_confirm_sum_friends;

  /// No description provided for @bench_confirm_sum_notifs.
  ///
  /// In en, this message translates to:
  /// **'Social notifications muted'**
  String get bench_confirm_sum_notifs;

  /// No description provided for @bench_confirm_sum_end.
  ///
  /// In en, this message translates to:
  /// **'Ends on {date}'**
  String bench_confirm_sum_end(String date);

  /// No description provided for @bench_confirm_sum_no_end.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get bench_confirm_sum_no_end;

  /// No description provided for @bench_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get bench_cancel;

  /// No description provided for @bench_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get bench_back;

  /// No description provided for @bench_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get bench_retry;

  /// No description provided for @bench_manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get bench_manage;

  /// No description provided for @bench_status_badge.
  ///
  /// In en, this message translates to:
  /// **'On bench'**
  String get bench_status_badge;

  /// No description provided for @bench_status_head.
  ///
  /// In en, this message translates to:
  /// **'You’re on bench'**
  String get bench_status_head;

  /// No description provided for @bench_status_since.
  ///
  /// In en, this message translates to:
  /// **'Since'**
  String get bench_status_since;

  /// No description provided for @bench_status_until.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get bench_status_until;

  /// No description provided for @bench_status_reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get bench_status_reason;

  /// No description provided for @bench_status_hidden_head.
  ///
  /// In en, this message translates to:
  /// **'What’s hidden'**
  String get bench_status_hidden_head;

  /// No description provided for @bench_status_feed.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get bench_status_feed;

  /// No description provided for @bench_status_search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get bench_status_search;

  /// No description provided for @bench_status_friends.
  ///
  /// In en, this message translates to:
  /// **'Friend requests'**
  String get bench_status_friends;

  /// No description provided for @bench_status_notifs.
  ///
  /// In en, this message translates to:
  /// **'Social notifications'**
  String get bench_status_notifs;

  /// No description provided for @bench_status_hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get bench_status_hidden;

  /// No description provided for @bench_status_visible.
  ///
  /// In en, this message translates to:
  /// **'Visible'**
  String get bench_status_visible;

  /// No description provided for @bench_status_blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get bench_status_blocked;

  /// No description provided for @bench_status_allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get bench_status_allowed;

  /// No description provided for @bench_status_muted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get bench_status_muted;

  /// No description provided for @bench_status_on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get bench_status_on;

  /// No description provided for @bench_status_no_end.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get bench_status_no_end;

  /// No description provided for @bench_end.
  ///
  /// In en, this message translates to:
  /// **'End bench'**
  String get bench_end;

  /// No description provided for @bench_edit_action.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get bench_edit_action;

  /// No description provided for @bench_end_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'End bench now?'**
  String get bench_end_confirm_title;

  /// No description provided for @bench_end_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'You’ll be visible again and can post, comment and like.'**
  String get bench_end_confirm_body;

  /// No description provided for @bench_end_confirm_keep.
  ///
  /// In en, this message translates to:
  /// **'Keep bench'**
  String get bench_end_confirm_keep;

  /// No description provided for @bench_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get bench_loading;

  /// No description provided for @bench_error_start_title.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start bench'**
  String get bench_error_start_title;

  /// No description provided for @bench_error_start_body.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get bench_error_start_body;

  /// No description provided for @bench_error_load_title.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load bench mode'**
  String get bench_error_load_title;

  /// No description provided for @bench_error_load_body.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get bench_error_load_body;

  /// No description provided for @bench_offline_title.
  ///
  /// In en, this message translates to:
  /// **'You’re offline'**
  String get bench_offline_title;

  /// No description provided for @bench_offline_body.
  ///
  /// In en, this message translates to:
  /// **'Connect to end or edit bench. Your status shows as last saved.'**
  String get bench_offline_body;

  /// No description provided for @bench_indicator_home.
  ///
  /// In en, this message translates to:
  /// **'On bench until {date}'**
  String bench_indicator_home(String date);

  /// No description provided for @bench_indicator_home_no_end.
  ///
  /// In en, this message translates to:
  /// **'On bench'**
  String get bench_indicator_home_no_end;

  /// No description provided for @bench_indicator_profile.
  ///
  /// In en, this message translates to:
  /// **'Hidden in the feed and search until {date}.'**
  String bench_indicator_profile(String date);

  /// No description provided for @recurring_repeat_label.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get recurring_repeat_label;

  /// No description provided for @recurring_option_none.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get recurring_option_none;

  /// No description provided for @recurring_option_weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get recurring_option_weekly;

  /// No description provided for @recurring_option_biweekly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get recurring_option_biweekly;

  /// No description provided for @recurring_summary_weekly.
  ///
  /// In en, this message translates to:
  /// **'Repeats every week on {weekday}'**
  String recurring_summary_weekly(String weekday);

  /// No description provided for @recurring_summary_biweekly.
  ///
  /// In en, this message translates to:
  /// **'Repeats every 2 weeks on {weekday}'**
  String recurring_summary_biweekly(String weekday);

  /// No description provided for @recurring_end_date_label.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get recurring_end_date_label;

  /// No description provided for @recurring_end_date_none.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get recurring_end_date_none;

  /// No description provided for @recurring_end_date_hint.
  ///
  /// In en, this message translates to:
  /// **'Without an end date, the series runs until you end it.'**
  String get recurring_end_date_hint;

  /// No description provided for @recurring_end_date_pick.
  ///
  /// In en, this message translates to:
  /// **'Choose an end date'**
  String get recurring_end_date_pick;

  /// No description provided for @recurring_end_date_value.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String recurring_end_date_value(DateTime date);

  /// No description provided for @recurring_end_date_clear.
  ///
  /// In en, this message translates to:
  /// **'Remove end date'**
  String get recurring_end_date_clear;

  /// No description provided for @recurring_end_date_before_start.
  ///
  /// In en, this message translates to:
  /// **'The end date must be after the first game.'**
  String get recurring_end_date_before_start;

  /// No description provided for @recurring_limit_hint.
  ///
  /// In en, this message translates to:
  /// **'Up to {max, plural, =1{1 game} other{{max} games}} per series. Renew it when it ends to keep going.'**
  String recurring_limit_hint(int max);

  /// No description provided for @recurring_limit_reached.
  ///
  /// In en, this message translates to:
  /// **'This series has reached its limit of {max, plural, =1{1 game} other{{max} games}}. Renew it to schedule more.'**
  String recurring_limit_reached(int max);

  /// No description provided for @recurring_limit_reached_title.
  ///
  /// In en, this message translates to:
  /// **'Series limit reached'**
  String get recurring_limit_reached_title;

  /// No description provided for @recurring_preview_count.
  ///
  /// In en, this message translates to:
  /// **'This creates {count, plural, =1{1 game} other{{count} games}}.'**
  String recurring_preview_count(int count);

  /// No description provided for @recurring_renew_action.
  ///
  /// In en, this message translates to:
  /// **'Renew series'**
  String get recurring_renew_action;

  /// No description provided for @recurring_paid_disabled.
  ///
  /// In en, this message translates to:
  /// **'Paid games can\'t repeat yet'**
  String get recurring_paid_disabled;

  /// No description provided for @recurring_paid_free_hint.
  ///
  /// In en, this message translates to:
  /// **'Make the game free to turn on Repeat.'**
  String get recurring_paid_free_hint;

  /// No description provided for @recurring_paid_switched_off.
  ///
  /// In en, this message translates to:
  /// **'Repeat was turned off because this game is paid. Paid games can\'t repeat yet.'**
  String get recurring_paid_switched_off;

  /// No description provided for @recurring_location_required.
  ///
  /// In en, this message translates to:
  /// **'Choose a venue or set your location to repeat this game.'**
  String get recurring_location_required;

  /// No description provided for @recurring_badge_label.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get recurring_badge_label;

  /// No description provided for @recurring_badge_weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly series'**
  String get recurring_badge_weekly;

  /// No description provided for @recurring_badge_biweekly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get recurring_badge_biweekly;

  /// No description provided for @recurring_badge_ends.
  ///
  /// In en, this message translates to:
  /// **'Series ends {date}'**
  String recurring_badge_ends(DateTime date);

  /// No description provided for @recurring_badge_open_ended.
  ///
  /// In en, this message translates to:
  /// **'Runs until the organiser ends it'**
  String get recurring_badge_open_ended;

  /// No description provided for @recurring_badge_semantics.
  ///
  /// In en, this message translates to:
  /// **'Part of a recurring series'**
  String get recurring_badge_semantics;

  /// No description provided for @recurring_edit_title.
  ///
  /// In en, this message translates to:
  /// **'Edit a recurring game'**
  String get recurring_edit_title;

  /// No description provided for @recurring_edit_subtitle.
  ///
  /// In en, this message translates to:
  /// **'This game is part of a series. What should your changes apply to?'**
  String get recurring_edit_subtitle;

  /// No description provided for @recurring_edit_this_only.
  ///
  /// In en, this message translates to:
  /// **'This game only'**
  String get recurring_edit_this_only;

  /// No description provided for @recurring_edit_this_only_desc.
  ///
  /// In en, this message translates to:
  /// **'Only the game on {date} changes. The rest of the series stays as it is.'**
  String recurring_edit_this_only_desc(DateTime date);

  /// No description provided for @recurring_edit_all_future.
  ///
  /// In en, this message translates to:
  /// **'All future games'**
  String get recurring_edit_all_future;

  /// No description provided for @recurring_edit_all_future_desc.
  ///
  /// In en, this message translates to:
  /// **'This game and every later game in the series change. Players who joined keep their spot on games that aren\'t rebuilt.'**
  String get recurring_edit_all_future_desc;

  /// No description provided for @recurring_edit_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get recurring_edit_continue;

  /// No description provided for @recurring_edit_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get recurring_edit_close;

  /// No description provided for @recurring_cancel_title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this series?'**
  String get recurring_cancel_title;

  /// No description provided for @recurring_cancel_future_line.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 future game will be cancelled.} other{{count} future games will be cancelled.}}'**
  String recurring_cancel_future_line(int count);

  /// No description provided for @recurring_cancel_players_line.
  ///
  /// In en, this message translates to:
  /// **'{players, plural, =0{No players have joined yet.} =1{1 player has joined and will be notified.} other{{players} players have joined and will be notified.}}'**
  String recurring_cancel_players_line(int players);

  /// No description provided for @recurring_cancel_past_line.
  ///
  /// In en, this message translates to:
  /// **'Past games and their history stay.'**
  String get recurring_cancel_past_line;

  /// No description provided for @recurring_cancel_no_carry_over.
  ///
  /// In en, this message translates to:
  /// **'Nobody is moved to another game automatically.'**
  String get recurring_cancel_no_carry_over;

  /// No description provided for @recurring_cancel_confirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel series'**
  String get recurring_cancel_confirm;

  /// No description provided for @recurring_cancel_keep.
  ///
  /// In en, this message translates to:
  /// **'Keep series'**
  String get recurring_cancel_keep;

  /// No description provided for @recurring_cancel_done.
  ///
  /// In en, this message translates to:
  /// **'Series cancelled'**
  String get recurring_cancel_done;

  /// No description provided for @recurring_cancel_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t cancel the series. Try again.'**
  String get recurring_cancel_failed;

  /// No description provided for @recurring_cancel_notif_title.
  ///
  /// In en, this message translates to:
  /// **'Game cancelled'**
  String get recurring_cancel_notif_title;

  /// No description provided for @recurring_cancel_notif_body.
  ///
  /// In en, this message translates to:
  /// **'{game} on {date} was cancelled. The organiser ended this series.'**
  String recurring_cancel_notif_body(String game, DateTime date);

  /// No description provided for @recurring_future_title_label.
  ///
  /// In en, this message translates to:
  /// **'Game title'**
  String get recurring_future_title_label;

  /// No description provided for @recurring_future_capacity_label.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get recurring_future_capacity_label;

  /// No description provided for @recurring_future_save.
  ///
  /// In en, this message translates to:
  /// **'Save for all future games'**
  String get recurring_future_save;

  /// No description provided for @recurring_future_done.
  ///
  /// In en, this message translates to:
  /// **'Series updated'**
  String get recurring_future_done;

  /// No description provided for @recurring_future_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the series. Try again.'**
  String get recurring_future_failed;

  /// No description provided for @recurring_kept_with_players_notice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 game with joined players keeps its old details.} other{{count} games with joined players keep their old details.}}'**
  String recurring_kept_with_players_notice(int count);

  /// No description provided for @recurring_cancel_action.
  ///
  /// In en, this message translates to:
  /// **'Cancel series'**
  String get recurring_cancel_action;

  /// No description provided for @profile_stat_games_visitor.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get profile_stat_games_visitor;

  /// No description provided for @profile_stat_sport_games.
  ///
  /// In en, this message translates to:
  /// **'{sport} games'**
  String profile_stat_sport_games(String sport);

  /// No description provided for @profile_stat_as_player_or_organiser.
  ///
  /// In en, this message translates to:
  /// **'As player or organiser'**
  String get profile_stat_as_player_or_organiser;

  /// No description provided for @profile_stat_sport_profiles.
  ///
  /// In en, this message translates to:
  /// **'Sport profiles'**
  String get profile_stat_sport_profiles;

  /// No description provided for @profile_visitor_upcoming_note.
  ///
  /// In en, this message translates to:
  /// **'Open games they are playing in or organising'**
  String get profile_visitor_upcoming_note;

  /// No description provided for @profile_tag_playing.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get profile_tag_playing;

  /// No description provided for @profile_tag_organising_playing.
  ///
  /// In en, this message translates to:
  /// **'Organising · Playing'**
  String get profile_tag_organising_playing;

  /// KAN-689 icon-only Invite button on another user's profile header (Profiles.dc.html OTHER_ACTIONS calendar-add). Screen-reader label only. Arabic is PROVISIONAL pending content review.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get profile_invite_action_semantic;

  /// No description provided for @profile_stat_games_played_visitor.
  ///
  /// In en, this message translates to:
  /// **'Games played'**
  String get profile_stat_games_played_visitor;

  /// KAN-688 hero label with a sport selected (Profiles.dc.html line 576).
  ///
  /// In en, this message translates to:
  /// **'{sport} matches'**
  String profile_stat_sport_matches_visitor(String sport);

  /// KAN-588 action on a city row in the Change location picker: choose the city on its own, with no area.
  ///
  /// In en, this message translates to:
  /// **'Use city only'**
  String get listing_use_city_only;

  /// KAN-926 title of the blocking screen shown when this app build is older than the server's minimum supported build.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get update_required_title;

  /// KAN-926 one-line explanation on the blocking update screen (iOS/Android).
  ///
  /// In en, this message translates to:
  /// **'This version of Dabbler is no longer supported. Update the app to keep playing.'**
  String get update_required_message_store;

  /// KAN-926 one-line explanation on the blocking update screen (web).
  ///
  /// In en, this message translates to:
  /// **'This version of Dabbler is no longer supported. Reload the page to get the latest version.'**
  String get update_required_message_web;

  /// KAN-926 button that opens the App Store / Play Store listing.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update_required_action_update;

  /// KAN-926 button that reloads the web page to fetch the latest build.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get update_required_action_reload;

  /// KAN-937 host button on game detail that opens the cancel dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel game'**
  String get game_cancel_action;

  /// KAN-937 cancel-game dialog title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this game?'**
  String get game_cancel_title;

  /// KAN-937 cancel-game dialog body.
  ///
  /// In en, this message translates to:
  /// **'Everyone who joined is told the game is off. This cannot be undone.'**
  String get game_cancel_body;

  /// KAN-937 label of the optional cancel reason field.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get game_cancel_reason_label;

  /// KAN-937 placeholder of the optional cancel reason field.
  ///
  /// In en, this message translates to:
  /// **'Let players know why'**
  String get game_cancel_reason_placeholder;

  /// KAN-937 destructive confirm button of the cancel-game dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel game'**
  String get game_cancel_confirm;

  /// KAN-937 dismiss button of the cancel-game dialog.
  ///
  /// In en, this message translates to:
  /// **'Keep game'**
  String get game_cancel_keep;

  /// KAN-937 error when rpc_cancel_game fails.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel the game. Try again.'**
  String get game_cancel_failed;

  /// KAN-937 toast after the host cancels a game.
  ///
  /// In en, this message translates to:
  /// **'Game cancelled'**
  String get game_cancelled_toast;

  /// KAN-939 error when minting a join link for a link-policy game fails.
  ///
  /// In en, this message translates to:
  /// **'Could not create the invite link. Try again.'**
  String get game_share_link_failed;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get act_filter_all;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get act_filter_games;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Meetups'**
  String get act_filter_meetups;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Venues'**
  String get act_filter_venues;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get act_filter_players;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get act_city_all;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Filter by city'**
  String get act_city_sheet_title;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Pick a city to narrow the stream.'**
  String get act_city_sheet_note;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load cities.'**
  String get act_city_sheet_loading_failed;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get act_reset_filters;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Showing {filters}'**
  String act_summary(String filters);

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get act_group_today;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get act_group_yesterday;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get act_empty_title;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Games, meetups and new venues show up here as they happen.'**
  String get act_empty_text;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get act_empty_refresh;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'No activity for these filters'**
  String get act_empty_filtered_title;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Try another city or activity type.'**
  String get act_empty_filtered_text;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load activity'**
  String get act_error_title;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get act_error_text;

  /// KAN-957 Home Active tab (Home Feed.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get act_error_retry;

  /// KAN-959 Home For you sport filter: the first chip, which clears the sport.
  ///
  /// In en, this message translates to:
  /// **'All sports'**
  String get home_sport_all;

  /// KAN-962 Active city sheet note while location access is allowed (actCityNote).
  ///
  /// In en, this message translates to:
  /// **'Only changes this stream. Your location stays the same.'**
  String get act_city_sheet_note_gps;

  /// KAN-962 Home Feed.dc.html tab filters. For you: only the viewer's followed sports.
  ///
  /// In en, this message translates to:
  /// **'My sports'**
  String get home_tag_my_sports;

  /// KAN-962 Home Feed.dc.html tab filters. Nearby: fallback label of the city scope when no city is set.
  ///
  /// In en, this message translates to:
  /// **'My city'**
  String get home_tag_city;

  /// KAN-962 Home Feed.dc.html tab filters. Nearby: fallback label of the country scope when the city has no country.
  ///
  /// In en, this message translates to:
  /// **'My country'**
  String get home_tag_country;

  /// KAN-962 Home Feed.dc.html tab filters. Nearby: no area scope.
  ///
  /// In en, this message translates to:
  /// **'Anywhere'**
  String get home_tag_anywhere;

  /// KAN-962 Home Feed.dc.html tab filters. News: news in the viewer's followed sports.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get home_tag_news_following;

  /// KAN-962 Home Feed.dc.html tab filters. News: every news item.
  ///
  /// In en, this message translates to:
  /// **'All news'**
  String get home_tag_news_all;

  /// KAN-962 empty state of For you "My sports" and News "Following" when the profile follows no sport.
  ///
  /// In en, this message translates to:
  /// **'You don\'t follow any sports yet'**
  String get home_no_followed_sports;

  /// KAN-962 hint under home_no_followed_sports.
  ///
  /// In en, this message translates to:
  /// **'Add sports to your profile to see their posts and news here.'**
  String get home_no_followed_sports_hint;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of a new-player card.
  ///
  /// In en, this message translates to:
  /// **'New player'**
  String get act_kicker_player_joined;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of a new-venue card.
  ///
  /// In en, this message translates to:
  /// **'New on Dabbler'**
  String get act_kicker_venue_added;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of an upcoming game card.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get act_kicker_game_created;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of an upcoming meetup card.
  ///
  /// In en, this message translates to:
  /// **'New meetup'**
  String get act_kicker_meetup_created;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of a game or meetup that is live now, beside the green dot.
  ///
  /// In en, this message translates to:
  /// **'Happening now'**
  String get act_kicker_live;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of a finished game card.
  ///
  /// In en, this message translates to:
  /// **'Final whistle'**
  String get act_kicker_game_ended;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Kicker of a finished meetup card.
  ///
  /// In en, this message translates to:
  /// **'That\'s a wrap'**
  String get act_kicker_meetup_completed;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, new player.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get act_cta_follow;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, new venue.
  ///
  /// In en, this message translates to:
  /// **'View venue'**
  String get act_cta_view_venue;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, upcoming game.
  ///
  /// In en, this message translates to:
  /// **'Join game'**
  String get act_cta_join_game;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, upcoming meetup.
  ///
  /// In en, this message translates to:
  /// **'Join meetup'**
  String get act_cta_join_meetup;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, live game or meetup.
  ///
  /// In en, this message translates to:
  /// **'Join in'**
  String get act_cta_join_in;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, finished game.
  ///
  /// In en, this message translates to:
  /// **'See results'**
  String get act_cta_see_results;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Card action, finished meetup.
  ///
  /// In en, this message translates to:
  /// **'See recap'**
  String get act_cta_see_recap;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Headline of a new-player card; name is the first name.
  ///
  /// In en, this message translates to:
  /// **'Say welcome to {name}'**
  String act_welcome(String name);

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Sub-line of a new-player card; sports is a joined list.
  ///
  /// In en, this message translates to:
  /// **'Plays {sports}'**
  String act_plays(String sports);

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). The host at the end of a game or meetup sub-line; name is the first name.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String act_by(String name);

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Joins the last two sports in act_plays (keep the spaces).
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get act_list_and;

  /// KAN-964 Home Active card (Home Feed.dc.html ActivityCard). Joins the earlier sports in act_plays (keep the space).
  ///
  /// In en, this message translates to:
  /// **', '**
  String get act_list_comma;

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). Joined players over capacity, an upcoming or live game.
  ///
  /// In en, this message translates to:
  /// **'{capacity, plural, =1{{count}/{capacity} player} other{{count}/{capacity} players}}'**
  String act_stat_players_of(int count, int capacity);

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). Free places, after act_stat_players_of and a middle dot.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left} other{{count} spots left}}'**
  String act_stat_spots_left(int count);

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). After act_stat_players_of when no place is left.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get act_stat_full;

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). Joined players of a game with open capacity.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 player} other{{count} players}}'**
  String act_stat_players(int count);

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). Players of a finished game.
  ///
  /// In en, this message translates to:
  /// **'{count} played'**
  String act_stat_played(int count);

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). RSVPs going, an upcoming or live meetup.
  ///
  /// In en, this message translates to:
  /// **'{count} going'**
  String act_stat_going(int count);

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). Attendees of a finished meetup.
  ///
  /// In en, this message translates to:
  /// **'{count} went'**
  String act_stat_went(int count);

  /// KAN-964 Home Active card stat line (ActivityCard.dc.html, actCard statText). Active spaces of a new venue, in its sub line.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 court} other{{count} courts}}'**
  String act_venue_spaces(int count);

  /// KAN-965 Home Active card time under an hour (ActivityCard e.time, "3 min ago"; AR "قبل 3 د").
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String act_time_minutes(int count);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Type chip: trending sports and hashtags.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get act_filter_trending;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Trending sport'**
  String get act_kicker_trending_sport;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Trending hashtag'**
  String get act_kicker_trending_hashtag;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Player of the week'**
  String get act_kicker_player_week;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Player of the month'**
  String get act_kicker_player_month;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Venue of the week'**
  String get act_kicker_venue_week;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Venue of the month'**
  String get act_kicker_venue_month;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'New venue rating'**
  String get act_kicker_venue_rating;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Kicker.
  ///
  /// In en, this message translates to:
  /// **'Recommended · venue of the day'**
  String get act_kicker_venue_day;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Action, trending sport.
  ///
  /// In en, this message translates to:
  /// **'See games'**
  String get act_cta_see_games;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Action, trending hashtag.
  ///
  /// In en, this message translates to:
  /// **'See posts'**
  String get act_cta_see_posts;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Action, player of the week or month.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get act_cta_view_profile;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Action, venue of the week or month.
  ///
  /// In en, this message translates to:
  /// **'Book a court'**
  String get act_cta_book_court;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Action, new venue rating.
  ///
  /// In en, this message translates to:
  /// **'Read reviews'**
  String get act_cta_read_reviews;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Action, venue of the day.
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get act_cta_book_now;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Time of a trending card.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get act_time_now;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). The award week (ISO week number), as the badge and the time.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String act_week(int week);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Trending sport figure.
  ///
  /// In en, this message translates to:
  /// **'+{pct}% games this week'**
  String act_metric_games_growth(int pct);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Trending sport figure.
  ///
  /// In en, this message translates to:
  /// **'+{pct}% players'**
  String act_metric_players_growth(int pct);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Trending hashtag figure.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 post today} other{{count} posts today}}'**
  String act_metric_posts_today(int count);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Trending hashtag figure.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 post yesterday} other{{count} posts yesterday}}'**
  String act_metric_posts_yesterday(int count);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Stat strip label. The design leaves it untranslated in AR; this is the AR word for games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get act_stat_label_games;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Stat strip label.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get act_stat_label_bookings;

  /// KAN-967 Home Active card stat strip label (CEO 2026-11-16: players show Games / Rating / Hosted). Games the player hosted.
  ///
  /// In en, this message translates to:
  /// **'Hosted'**
  String get act_stat_label_hosted;

  /// KAN-969 Player of the week stat label: MVP votes received.
  ///
  /// In en, this message translates to:
  /// **'MVP votes'**
  String get act_stat_label_mvp_votes;

  /// KAN-969 Player of the month stat label: games won.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get act_stat_label_wins;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Stat strip label.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get act_stat_label_rating;

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Photo rating pill; rating has one decimal.
  ///
  /// In en, this message translates to:
  /// **'{rating} · {count} reviews'**
  String act_rating_reviews(String rating, int count);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Accessible name of the review stars.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} out of 5'**
  String act_rating_label(String rating);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Rated venue detail, after the area.
  ///
  /// In en, this message translates to:
  /// **'{rating} from {count} ratings'**
  String act_rating_from(String rating, int count);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Under the rater; day is the weekday name.
  ///
  /// In en, this message translates to:
  /// **'Played here on {day}'**
  String act_played_here(String day);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Venue of the day detail, after the area.
  ///
  /// In en, this message translates to:
  /// **'{km} km from you'**
  String act_km_from_you(String km);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Reason chip.
  ///
  /// In en, this message translates to:
  /// **'Courts free from {time}'**
  String act_reason_free_from(String time);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Reason chip. The design leaves it untranslated in AR.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String act_reason_km(String km);

  /// KAN-967 Home Active card (ActivityCard.dc.html, ACT_LOOK / ACT_ACTION / actCardNew). Reason chip.
  ///
  /// In en, this message translates to:
  /// **'AED {price} per court'**
  String act_reason_price(String price);

  /// KAN-978: server template arena.payment_required (title).
  ///
  /// In en, this message translates to:
  /// **'Payment required for your booking'**
  String get notif_t_arena_payment_required;

  /// KAN-978: server template arena.payment_required (body).
  ///
  /// In en, this message translates to:
  /// **'Complete the payment to keep your booking.'**
  String get notif_b_arena_payment_required;

  /// KAN-1010: server template booking.pending (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Booking request sent to {venue}'**
  String notif_t_booking_pending(String venue);

  /// KAN-1010: server template booking.pending (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'We\'ll tell you when they confirm.'**
  String get notif_b_booking_pending;

  /// KAN-1010: server template booking.confirmed (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed by {venue}'**
  String notif_t_booking_confirmed(String venue);

  /// KAN-1010: server template booking.confirmed (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'See your booking for {slot}.'**
  String notif_b_booking_confirmed(String slot);

  /// KAN-1010: server template booking.rejected (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'{venue} couldn\'t take your booking'**
  String notif_t_booking_rejected(String venue);

  /// KAN-1010: server template booking.rejected (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Find another slot.'**
  String get notif_b_booking_rejected;

  /// KAN-1010: server template booking.hold_expiring (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Your hold at {venue} ends {when}'**
  String notif_t_booking_hold_expiring(String venue, String when);

  /// KAN-1010: server template booking.hold_expiring (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Complete your booking to keep the slot.'**
  String get notif_b_booking_hold_expiring;

  /// KAN-1010: server template booking.changed (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Your booking at {venue} changed'**
  String notif_t_booking_changed(String venue);

  /// KAN-1010: server template booking.changed (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Was {oldValue}, now {newValue}.'**
  String notif_b_booking_changed(String oldValue, String newValue);

  /// KAN-1010: server template booking.cancelled (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Your booking at {venue} was cancelled'**
  String notif_t_booking_cancelled(String venue);

  /// KAN-1010: server template booking.cancelled (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Any refund is shown separately.'**
  String get notif_b_booking_cancelled;

  /// KAN-1010: server template venue.feedback_request (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'How was {venue}?'**
  String notif_t_venue_feedback_request(String venue);

  /// KAN-1010: server template venue.feedback_request (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Rate your visit.'**
  String get notif_b_venue_feedback_request;

  /// KAN-1010: server template payment.pending (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Payment needed for your booking · {amount}'**
  String notif_t_payment_pending(String amount);

  /// KAN-1010: server template payment.pending (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Complete the payment to keep your booking.'**
  String get notif_b_payment_pending;

  /// KAN-1010: server template payment.succeeded (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Payment received · {amount}'**
  String notif_t_payment_succeeded(String amount);

  /// KAN-1010: server template payment.succeeded (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Your booking is paid.'**
  String get notif_b_payment_succeeded;

  /// KAN-1010: server template payment.failed (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Payment didn\'t go through · {amount}'**
  String notif_t_payment_failed(String amount);

  /// KAN-1010: server template payment.failed (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Try again or get help.'**
  String get notif_b_payment_failed;

  /// KAN-1010: server template refund.processing (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Refund on its way · {amount}'**
  String notif_t_refund_processing(String amount);

  /// KAN-1010: server template refund.processing (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Banks can take a few days.'**
  String get notif_b_refund_processing;

  /// KAN-1010: server template refund.completed (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Refund completed · {amount}'**
  String notif_t_refund_completed(String amount);

  /// KAN-1010: server template refund.completed (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'It\'s back on your payment method.'**
  String get notif_b_refund_completed;

  /// KAN-1010: server template refund.failed (title); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t refund {amount}'**
  String notif_t_refund_failed(String amount);

  /// KAN-1010: server template refund.failed (body); booking is not live (F-12).
  ///
  /// In en, this message translates to:
  /// **'Get help to sort it out.'**
  String get notif_b_refund_failed;

  /// KAN-978: server template auth.welcome (title).
  ///
  /// In en, this message translates to:
  /// **'Welcome to Dabbler'**
  String get notif_t_auth_welcome;

  /// KAN-978: server template auth.welcome (body).
  ///
  /// In en, this message translates to:
  /// **'Set up your profile to find games near you.'**
  String get notif_b_auth_welcome;

  /// KAN-978: server template friend.accepted (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} followed you back'**
  String notif_t_friend_accepted(String actor);

  /// KAN-978: server template friend.accepted (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see their profile.'**
  String get notif_b_friend_accepted;

  /// KAN-978: server template friend.requested (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} wants to connect'**
  String notif_t_friend_requested(String actor);

  /// KAN-978: server template friend.requested (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see their profile.'**
  String get notif_b_friend_requested;

  /// KAN-978: server template game.invited (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} invited you to a game'**
  String notif_t_game_invited(String actor);

  /// KAN-978: server template game.invited (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the game and reply.'**
  String get notif_b_game_invited;

  /// KAN-978: server template game.join_accepted (title).
  ///
  /// In en, this message translates to:
  /// **'Your request to join was accepted'**
  String get notif_t_game_join_accepted;

  /// KAN-978: server template game.join_accepted (body).
  ///
  /// In en, this message translates to:
  /// **'You\'re in. See the game details.'**
  String get notif_b_game_join_accepted;

  /// KAN-978: server template game.join_request (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} wants to join your game'**
  String notif_t_game_join_request(String actor);

  /// KAN-978: server template game.join_request (body).
  ///
  /// In en, this message translates to:
  /// **'Review the request.'**
  String get notif_b_game_join_request;

  /// KAN-978: server template game.player_joined (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} joined your game'**
  String notif_t_game_player_joined(String actor);

  /// KAN-978: server template game.player_joined (body).
  ///
  /// In en, this message translates to:
  /// **'See who\'s playing.'**
  String get notif_b_game_player_joined;

  /// KAN-978: server template game.reminder (title).
  ///
  /// In en, this message translates to:
  /// **'Your game starts soon'**
  String get rem_t_game_reminder;

  /// KAN-978: server template game.reminder (body).
  ///
  /// In en, this message translates to:
  /// **'Get ready and check the time and venue.'**
  String get rem_b_game_reminder;

  /// KAN-978: server template game.removed (title).
  ///
  /// In en, this message translates to:
  /// **'You were removed from a game'**
  String get notif_t_game_removed;

  /// KAN-978: server template game.removed (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the details.'**
  String get notif_b_game_removed;

  /// KAN-978: server template game.updated (title).
  ///
  /// In en, this message translates to:
  /// **'A game you joined was updated'**
  String get notif_t_game_updated;

  /// KAN-978: server template game.updated (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see what changed.'**
  String get notif_b_game_updated;

  /// KAN-978: server template game.waitlist_promoted (title).
  ///
  /// In en, this message translates to:
  /// **'You\'ve been promoted from the waitlist'**
  String get notif_t_game_waitlist_promoted;

  /// KAN-978: server template game.waitlist_promoted (body).
  ///
  /// In en, this message translates to:
  /// **'You have a place in the game now.'**
  String get notif_b_game_waitlist_promoted;

  /// KAN-978: server template meetup.cancelled (title).
  ///
  /// In en, this message translates to:
  /// **'A meet-up you signed up for was cancelled'**
  String get notif_t_meetup_cancelled;

  /// KAN-978: server template meetup.cancelled (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the details.'**
  String get notif_b_meetup_cancelled;

  /// KAN-978: server template meetup.invited (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} invited you to a meet-up'**
  String notif_t_meetup_invited(String actor);

  /// KAN-978: server template meetup.invited (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the meet-up and reply.'**
  String get notif_b_meetup_invited;

  /// KAN-978: server template meetup.player_joined (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} joined your meet-up'**
  String notif_t_meetup_player_joined(String actor);

  /// KAN-978: server template meetup.player_joined (body).
  ///
  /// In en, this message translates to:
  /// **'See who\'s coming.'**
  String get notif_b_meetup_player_joined;

  /// KAN-978: server template meetup.request_approved (title).
  ///
  /// In en, this message translates to:
  /// **'Your request to join a meet-up was approved'**
  String get notif_t_meetup_request_approved;

  /// KAN-978: server template meetup.request_approved (body).
  ///
  /// In en, this message translates to:
  /// **'You\'re in. See the meet-up details.'**
  String get notif_b_meetup_request_approved;

  /// KAN-978: server template meetup.request_declined (title).
  ///
  /// In en, this message translates to:
  /// **'Your request to join a meet-up was declined'**
  String get notif_t_meetup_request_declined;

  /// KAN-978: server template meetup.request_declined (body).
  ///
  /// In en, this message translates to:
  /// **'Find another meet-up near you.'**
  String get notif_b_meetup_request_declined;

  /// KAN-978: server template meetup.request_received (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} asked to join your meet-up'**
  String notif_t_meetup_request_received(String actor);

  /// KAN-978: server template meetup.request_received (body).
  ///
  /// In en, this message translates to:
  /// **'Review the request.'**
  String get notif_b_meetup_request_received;

  /// KAN-978: server template meetup.rsvp_received (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} is going to your meet-up'**
  String notif_t_meetup_rsvp_received(String actor);

  /// KAN-978: server template meetup.rsvp_received (body).
  ///
  /// In en, this message translates to:
  /// **'See who\'s coming.'**
  String get notif_b_meetup_rsvp_received;

  /// KAN-978: server template message.received (title).
  ///
  /// In en, this message translates to:
  /// **'New message from {actor}'**
  String notif_t_message_received(String actor);

  /// KAN-978: server template message.received (body).
  ///
  /// In en, this message translates to:
  /// **'Open the chat to read it.'**
  String get notif_b_message_received;

  /// KAN-978: server template moderation.report_submitted (title).
  ///
  /// In en, this message translates to:
  /// **'New content report'**
  String get notif_t_moderation_report_submitted;

  /// KAN-978: server template moderation.report_submitted (body).
  ///
  /// In en, this message translates to:
  /// **'Review it in the moderation queue.'**
  String get notif_b_moderation_report_submitted;

  /// KAN-978: server template moderation.user_blocked (title).
  ///
  /// In en, this message translates to:
  /// **'User block recorded'**
  String get notif_t_moderation_user_blocked;

  /// KAN-978: server template moderation.user_blocked (body).
  ///
  /// In en, this message translates to:
  /// **'A user blocked another user.'**
  String get notif_b_moderation_user_blocked;

  /// KAN-978: server template reward.badge_awarded (title).
  ///
  /// In en, this message translates to:
  /// **'You earned a new badge!'**
  String get notif_t_reward_badge_awarded;

  /// KAN-978: server template reward.badge_awarded (body).
  ///
  /// In en, this message translates to:
  /// **'See it on your rewards page.'**
  String get notif_b_reward_badge_awarded;

  /// KAN-978: server template social.circle_joined (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} joined your circle'**
  String notif_t_social_circle_joined(String actor);

  /// KAN-978: server template social.circle_joined (body).
  ///
  /// In en, this message translates to:
  /// **'Say hello.'**
  String get notif_b_social_circle_joined;

  /// KAN-978: server template social.comment_liked (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} liked your comment'**
  String notif_t_social_comment_liked(String actor);

  /// KAN-978: server template social.comment_liked (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the comment.'**
  String get notif_b_social_comment_liked;

  /// KAN-978: server template social.followed (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} started following you'**
  String notif_t_social_followed(String actor);

  /// KAN-978: server template social.followed (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see their profile.'**
  String get notif_b_social_followed;

  /// KAN-978: server template social.friend_accepted (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} followed you back'**
  String notif_t_social_friend_accepted(String actor);

  /// KAN-978: server template social.friend_accepted (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see their profile.'**
  String get notif_b_social_friend_accepted;

  /// KAN-978: server template social.friend_request (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} wants to connect'**
  String notif_t_social_friend_request(String actor);

  /// KAN-978: server template social.friend_request (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see their profile.'**
  String get notif_b_social_friend_request;

  /// KAN-978: server template social.mentioned_in_comment (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} mentioned you in a comment'**
  String notif_t_social_mentioned_in_comment(String actor);

  /// KAN-978: server template social.mentioned_in_comment (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the comment.'**
  String get notif_b_social_mentioned_in_comment;

  /// KAN-978: server template social.mentioned_in_post (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} mentioned you in a post'**
  String notif_t_social_mentioned_in_post(String actor);

  /// KAN-978: server template social.mentioned_in_post (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the post.'**
  String get notif_b_social_mentioned_in_post;

  /// KAN-978: server template social.post_commented (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} commented on your post'**
  String notif_t_social_post_commented(String actor);

  /// KAN-978: server template social.post_commented (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to read the comment.'**
  String get notif_b_social_post_commented;

  /// KAN-978: server template social.post_liked (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} liked your post'**
  String notif_t_social_post_liked(String actor);

  /// KAN-978: server template social.post_liked (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the post.'**
  String get notif_b_social_post_liked;

  /// KAN-978: server template social.post_reacted (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} reacted to your post'**
  String notif_t_social_post_reacted(String actor);

  /// KAN-978: server template social.post_reacted (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the post.'**
  String get notif_b_social_post_reacted;

  /// KAN-978: server template squad.invited (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} invited you to a squad'**
  String notif_t_squad_invited(String actor);

  /// KAN-978: server template squad.invited (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the squad and reply.'**
  String get notif_b_squad_invited;

  /// KAN-978: server template system.announcement (title).
  ///
  /// In en, this message translates to:
  /// **'Announcement from Dabbler'**
  String get notif_t_system_announcement;

  /// KAN-978: server template system.announcement (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to read it.'**
  String get notif_b_system_announcement;

  /// KAN-978: server template game.join_declined (title).
  ///
  /// In en, this message translates to:
  /// **'Your request to join {title} was declined'**
  String notif_t_game_join_declined(String title);

  /// KAN-978: server template game.join_declined (body).
  ///
  /// In en, this message translates to:
  /// **'Find another game near you.'**
  String get notif_b_game_join_declined;

  /// KAN-978: server template game.invite_accepted (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} accepted your invite to {title}'**
  String notif_t_game_invite_accepted(String actor, String title);

  /// KAN-978: server template game.invite_accepted (body).
  ///
  /// In en, this message translates to:
  /// **'See who\'s playing.'**
  String get notif_b_game_invite_accepted;

  /// KAN-978: server template game.invite_declined (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} declined your invite to {title}'**
  String notif_t_game_invite_declined(String actor, String title);

  /// KAN-978: server template game.invite_declined (body).
  ///
  /// In en, this message translates to:
  /// **'You can invite someone else.'**
  String get notif_b_game_invite_declined;

  /// KAN-978: server template game.invite_withdrawn (title).
  ///
  /// In en, this message translates to:
  /// **'Your invite to {title} was withdrawn'**
  String notif_t_game_invite_withdrawn(String title);

  /// KAN-978: server template game.invite_withdrawn (body).
  ///
  /// In en, this message translates to:
  /// **'The organiser withdrew the invite.'**
  String get notif_b_game_invite_withdrawn;

  /// KAN-978: server template game.invite_expired (title).
  ///
  /// In en, this message translates to:
  /// **'Your invite to {title} expired'**
  String notif_t_game_invite_expired(String title);

  /// KAN-978: server template game.invite_expired (body).
  ///
  /// In en, this message translates to:
  /// **'The invite is no longer valid.'**
  String get notif_b_game_invite_expired;

  /// KAN-978: server template game.player_left (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} left {title}'**
  String notif_t_game_player_left(String actor, String title);

  /// KAN-978: server template game.player_left (body).
  ///
  /// In en, this message translates to:
  /// **'A place is open in your game.'**
  String get notif_b_game_player_left;

  /// KAN-978: server template game.full (title).
  ///
  /// In en, this message translates to:
  /// **'{title} is full'**
  String notif_t_game_full(String title);

  /// KAN-978: server template game.full (body).
  ///
  /// In en, this message translates to:
  /// **'Every place in your game is taken.'**
  String get notif_b_game_full;

  /// KAN-978: server template game.waitlist_joined (title).
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist for {title}'**
  String notif_t_game_waitlist_joined(String title);

  /// KAN-978: server template game.waitlist_joined (body).
  ///
  /// In en, this message translates to:
  /// **'We\'ll tell you if a place opens.'**
  String get notif_b_game_waitlist_joined;

  /// KAN-978: server template game.waitlist_position_changed (title).
  ///
  /// In en, this message translates to:
  /// **'You moved up the waitlist for {title}'**
  String notif_t_game_waitlist_position_changed(String title);

  /// KAN-978: server template game.waitlist_position_changed (body).
  ///
  /// In en, this message translates to:
  /// **'You\'re now number {position}.'**
  String notif_b_game_waitlist_position_changed(String position);

  /// KAN-978: server template meetup.removed (title).
  ///
  /// In en, this message translates to:
  /// **'You were removed from {title}'**
  String notif_t_meetup_removed(String title);

  /// KAN-978: server template meetup.removed (body).
  ///
  /// In en, this message translates to:
  /// **'{organiser} removed you: {reason}'**
  String notif_b_meetup_removed(String organiser, String reason);

  /// KAN-978: server template meetup.player_left (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} left {title}'**
  String notif_t_meetup_player_left(String actor, String title);

  /// KAN-978: server template meetup.player_left (body).
  ///
  /// In en, this message translates to:
  /// **'A place is open in your meet-up.'**
  String get notif_b_meetup_player_left;

  /// KAN-978: server template meetup.rsvp_interested (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} is interested in {title}'**
  String notif_t_meetup_rsvp_interested(String actor, String title);

  /// KAN-978: server template meetup.rsvp_interested (body).
  ///
  /// In en, this message translates to:
  /// **'See who\'s interested.'**
  String get notif_b_meetup_rsvp_interested;

  /// KAN-978: server template meetup.wants_to_join_full (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} asked to come to {title}, but it\'s full'**
  String notif_t_meetup_wants_to_join_full(String actor, String title);

  /// KAN-978: server template meetup.wants_to_join_full (body).
  ///
  /// In en, this message translates to:
  /// **'They\'ll get a place if one opens.'**
  String get notif_b_meetup_wants_to_join_full;

  /// KAN-978: server template game.cancelled (title).
  ///
  /// In en, this message translates to:
  /// **'{title} was cancelled'**
  String notif_t_game_cancelled(String title);

  /// KAN-978: server template game.cancelled (body).
  ///
  /// In en, this message translates to:
  /// **'The organiser cancelled this game.'**
  String get notif_b_game_cancelled;

  /// KAN-978: server template game.time_changed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} has a new time'**
  String notif_t_game_time_changed(String title);

  /// KAN-978: server template game.time_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Was {oldValue}, now {newValue}.'**
  String notif_b_game_time_changed(String oldValue, String newValue);

  /// KAN-978: server template game.venue_changed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} has a new venue'**
  String notif_t_game_venue_changed(String title);

  /// KAN-978: server template game.venue_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Was {oldValue}, now {newValue}.'**
  String notif_b_game_venue_changed(String oldValue, String newValue);

  /// KAN-978: server template game.details_changed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} was updated'**
  String notif_t_game_details_changed(String title);

  /// KAN-978: server template game.details_changed (body).
  ///
  /// In en, this message translates to:
  /// **'{field} changed from {oldValue} to {newValue}.'**
  String notif_b_game_details_changed(
    String field,
    String oldValue,
    String newValue,
  );

  /// KAN-978: server template game.occurrence_cancelled (title).
  ///
  /// In en, this message translates to:
  /// **'{title} on {when} was cancelled'**
  String notif_t_game_occurrence_cancelled(String title, String when);

  /// KAN-978: server template game.occurrence_cancelled (body).
  ///
  /// In en, this message translates to:
  /// **'Only this date is cancelled. The series continues.'**
  String get notif_b_game_occurrence_cancelled;

  /// KAN-978: server template game.series_changed (title).
  ///
  /// In en, this message translates to:
  /// **'The {title} series was updated'**
  String notif_t_game_series_changed(String title);

  /// KAN-978: server template game.series_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see what changed in the upcoming dates.'**
  String get notif_b_game_series_changed;

  /// KAN-978: server template game.series_cancelled (title).
  ///
  /// In en, this message translates to:
  /// **'All upcoming {title} games were cancelled'**
  String notif_t_game_series_cancelled(String title);

  /// KAN-978: server template game.series_cancelled (body).
  ///
  /// In en, this message translates to:
  /// **'The organiser cancelled the whole series.'**
  String get notif_b_game_series_cancelled;

  /// KAN-978: server template meetup.time_changed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} has a new time'**
  String notif_t_meetup_time_changed(String title);

  /// KAN-978: server template meetup.time_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Was {oldValue}, now {newValue}.'**
  String notif_b_meetup_time_changed(String oldValue, String newValue);

  /// KAN-978: server template meetup.venue_changed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} has a new venue'**
  String notif_t_meetup_venue_changed(String title);

  /// KAN-978: server template meetup.venue_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Was {oldValue}, now {newValue}.'**
  String notif_b_meetup_venue_changed(String oldValue, String newValue);

  /// KAN-978: server template meetup.details_changed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} was updated'**
  String notif_t_meetup_details_changed(String title);

  /// KAN-978: server template meetup.details_changed (body).
  ///
  /// In en, this message translates to:
  /// **'{field} changed from {oldValue} to {newValue}.'**
  String notif_b_meetup_details_changed(
    String field,
    String oldValue,
    String newValue,
  );

  /// KAN-978: server template meetup.occurrence_cancelled (title).
  ///
  /// In en, this message translates to:
  /// **'{title} on {when} was cancelled'**
  String notif_t_meetup_occurrence_cancelled(String title, String when);

  /// KAN-978: server template meetup.occurrence_cancelled (body).
  ///
  /// In en, this message translates to:
  /// **'Only this date is cancelled. The series continues.'**
  String get notif_b_meetup_occurrence_cancelled;

  /// KAN-978: server template meetup.series_changed (title).
  ///
  /// In en, this message translates to:
  /// **'The {title} series was updated'**
  String notif_t_meetup_series_changed(String title);

  /// KAN-978: server template meetup.series_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see what changed in the upcoming dates.'**
  String get notif_b_meetup_series_changed;

  /// KAN-978: server template meetup.reminder (title).
  ///
  /// In en, this message translates to:
  /// **'{title} starts {when}'**
  String rem_t_meetup_reminder(String title, String when);

  /// KAN-978: server template meetup.reminder (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the details and get ready.'**
  String get rem_b_meetup_reminder;

  /// KAN-978: server template meetup.confirm_attendance (title).
  ///
  /// In en, this message translates to:
  /// **'{title} is today at {time}'**
  String rem_t_meetup_confirm_attendance(String title, String time);

  /// KAN-978: server template meetup.confirm_attendance (body).
  ///
  /// In en, this message translates to:
  /// **'Are you going?'**
  String get rem_b_meetup_confirm_attendance;

  /// KAN-978: server template activity.checkin_open (title).
  ///
  /// In en, this message translates to:
  /// **'Check-in is open for {title}'**
  String att_t_activity_checkin_open(String title);

  /// KAN-978: server template activity.checkin_open (body).
  ///
  /// In en, this message translates to:
  /// **'Check in before {closeTime}.'**
  String att_b_activity_checkin_open(String closeTime);

  /// KAN-978: server template activity.checkin_closing (title).
  ///
  /// In en, this message translates to:
  /// **'Check-in for {title} closes soon'**
  String att_t_activity_checkin_closing(String title);

  /// KAN-978: server template activity.checkin_closing (body).
  ///
  /// In en, this message translates to:
  /// **'Check in now so you\'re counted.'**
  String get att_b_activity_checkin_closing;

  /// KAN-978: server template activity.checked_in (title).
  ///
  /// In en, this message translates to:
  /// **'You checked in to {title}'**
  String att_t_activity_checked_in(String title);

  /// KAN-978: server template activity.checked_in (body).
  ///
  /// In en, this message translates to:
  /// **'Have a great game.'**
  String get att_b_activity_checked_in;

  /// KAN-978: server template activity.attendance_corrected (title).
  ///
  /// In en, this message translates to:
  /// **'Your attendance for {title} was updated'**
  String att_t_activity_attendance_corrected(String title);

  /// KAN-978: server template activity.attendance_corrected (body).
  ///
  /// In en, this message translates to:
  /// **'{organiser} changed it to {status}.'**
  String att_b_activity_attendance_corrected(String organiser, String status);

  /// KAN-978: server template activity.no_show_pending (title).
  ///
  /// In en, this message translates to:
  /// **'You were marked as not attended at {title}'**
  String att_t_activity_no_show_pending(String title);

  /// KAN-978: server template activity.no_show_pending (body).
  ///
  /// In en, this message translates to:
  /// **'This confirms in 48h unless you ask for a review.'**
  String get att_b_activity_no_show_pending;

  /// KAN-978: server template activity.review_requested (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} asked to review their attendance at {title}'**
  String att_t_activity_review_requested(String actor, String title);

  /// KAN-978: server template activity.review_requested (body).
  ///
  /// In en, this message translates to:
  /// **'Accept the correction or keep your decision.'**
  String get att_b_activity_review_requested;

  /// KAN-978: server template activity.review_accepted (title).
  ///
  /// In en, this message translates to:
  /// **'Your attendance at {title} was corrected'**
  String att_t_activity_review_accepted(String title);

  /// KAN-978: server template activity.review_accepted (body).
  ///
  /// In en, this message translates to:
  /// **'The organiser accepted your review request.'**
  String get att_b_activity_review_accepted;

  /// KAN-978: server template activity.review_kept (title).
  ///
  /// In en, this message translates to:
  /// **'Your no-show at {title} stands'**
  String att_t_activity_review_kept(String title);

  /// KAN-978: server template activity.review_kept (body).
  ///
  /// In en, this message translates to:
  /// **'The organiser kept the original decision.'**
  String get att_b_activity_review_kept;

  /// KAN-978: server template activity.no_show_confirmed (title).
  ///
  /// In en, this message translates to:
  /// **'Your no-show at {title} is confirmed'**
  String att_t_activity_no_show_confirmed(String title);

  /// KAN-978: server template activity.no_show_confirmed (body).
  ///
  /// In en, this message translates to:
  /// **'It now counts toward your show-up rate.'**
  String get att_b_activity_no_show_confirmed;

  /// KAN-978: server template activity.showup_rate_updated (title).
  ///
  /// In en, this message translates to:
  /// **'Your show-up rate is now {rate}%'**
  String att_t_activity_showup_rate_updated(String rate);

  /// KAN-978: server template activity.showup_rate_updated (body).
  ///
  /// In en, this message translates to:
  /// **'Based on {count} confirmed games and meet-ups.'**
  String att_b_activity_showup_rate_updated(String count);

  /// KAN-978: server template activity.confirm_end (title).
  ///
  /// In en, this message translates to:
  /// **'Did {title} end?'**
  String res_t_activity_confirm_end(String title);

  /// KAN-978: server template activity.confirm_end (body).
  ///
  /// In en, this message translates to:
  /// **'Confirm the end so players can submit results.'**
  String get res_b_activity_confirm_end;

  /// KAN-978: server template activity.confirm_end_reminder (title).
  ///
  /// In en, this message translates to:
  /// **'Reminder: confirm {title} has ended'**
  String res_t_activity_confirm_end_reminder(String title);

  /// KAN-978: server template activity.confirm_end_reminder (body).
  ///
  /// In en, this message translates to:
  /// **'Otherwise it closes as \"scheduled time ended\".'**
  String get res_b_activity_confirm_end_reminder;

  /// KAN-978: server template activity.auto_closed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} closed'**
  String res_t_activity_auto_closed(String title);

  /// KAN-978: server template activity.auto_closed (body).
  ///
  /// In en, this message translates to:
  /// **'The scheduled time ended.'**
  String get res_b_activity_auto_closed;

  /// KAN-978: server template activity.ended (title).
  ///
  /// In en, this message translates to:
  /// **'{title} has ended'**
  String res_t_activity_ended(String title);

  /// KAN-978: server template activity.ended (body).
  ///
  /// In en, this message translates to:
  /// **'Thanks for playing.'**
  String get res_b_activity_ended;

  /// KAN-978: server template activity.post_activity (title).
  ///
  /// In en, this message translates to:
  /// **'How did {title} go?'**
  String res_t_activity_post_activity(String title);

  /// KAN-978: server template activity.post_activity (body).
  ///
  /// In en, this message translates to:
  /// **'Enter the score and rate the players. Closes in 48h.'**
  String get res_b_activity_post_activity;

  /// KAN-978: server template activity.result_ready (title).
  ///
  /// In en, this message translates to:
  /// **'Approve the result for {title}'**
  String res_t_activity_result_ready(String title);

  /// KAN-978: server template activity.result_ready (body).
  ///
  /// In en, this message translates to:
  /// **'Most players said {score}. Approve or reject within 24h.'**
  String res_b_activity_result_ready(String score);

  /// KAN-978: server template activity.result_enter_final (title).
  ///
  /// In en, this message translates to:
  /// **'Enter the final score for {title}'**
  String res_t_activity_result_enter_final(String title);

  /// KAN-978: server template activity.result_enter_final (body).
  ///
  /// In en, this message translates to:
  /// **'Players didn\'t agree on a score. You have 24h.'**
  String get res_b_activity_result_enter_final;

  /// KAN-978: server template activity.result_confirmed (title).
  ///
  /// In en, this message translates to:
  /// **'Final result for {title}: {score}'**
  String res_t_activity_result_confirmed(String title, String score);

  /// KAN-978: server template activity.result_confirmed (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the result.'**
  String get res_b_activity_result_confirmed;

  /// KAN-978: server template activity.result_corrected (title).
  ///
  /// In en, this message translates to:
  /// **'The organiser set the final result for {title}: {score}'**
  String res_t_activity_result_corrected(String title, String score);

  /// KAN-978: server template activity.result_corrected (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the result.'**
  String get res_b_activity_result_corrected;

  /// KAN-978: server template activity.result_closed (title).
  ///
  /// In en, this message translates to:
  /// **'{title} closed with no result'**
  String res_t_activity_result_closed(String title);

  /// KAN-978: server template activity.result_closed (body).
  ///
  /// In en, this message translates to:
  /// **'No final score was entered in time.'**
  String get res_b_activity_result_closed;

  /// KAN-978: server template activity.rating_reminder (title).
  ///
  /// In en, this message translates to:
  /// **'Rate {title} before it closes'**
  String res_t_activity_rating_reminder(String title);

  /// KAN-978: server template activity.rating_reminder (body).
  ///
  /// In en, this message translates to:
  /// **'Your ratings help everyone. The window closes soon.'**
  String get res_b_activity_rating_reminder;

  /// KAN-978: server template activity.summary (title).
  ///
  /// In en, this message translates to:
  /// **'Your summary for {title} is ready'**
  String res_t_activity_summary(String title);

  /// KAN-978: server template activity.summary (body).
  ///
  /// In en, this message translates to:
  /// **'See your result and ratings.'**
  String get res_b_activity_summary;

  /// KAN-978: server template security.new_signin (title).
  ///
  /// In en, this message translates to:
  /// **'New sign-in to your Dabbler account'**
  String get sec_t_security_new_signin;

  /// KAN-978: server template security.new_signin (body).
  ///
  /// In en, this message translates to:
  /// **'Was this you? Tap to review.'**
  String get sec_b_security_new_signin;

  /// KAN-978: server template security.password_changed (title).
  ///
  /// In en, this message translates to:
  /// **'Your password was changed'**
  String get sec_t_security_password_changed;

  /// KAN-978: server template security.password_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Wasn\'t you? Secure your account now.'**
  String get sec_b_security_password_changed;

  /// KAN-978: server template security.email_changed (title).
  ///
  /// In en, this message translates to:
  /// **'Your email address was changed'**
  String get sec_t_security_email_changed;

  /// KAN-978: server template security.email_changed (body).
  ///
  /// In en, this message translates to:
  /// **'Wasn\'t you? Secure your account now.'**
  String get sec_b_security_email_changed;

  /// KAN-978: server template social.comment_replied (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} replied to your comment'**
  String notif_t_social_comment_replied(String actor);

  /// KAN-978: server template social.comment_replied (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to read the reply.'**
  String get notif_b_social_comment_replied;

  /// KAN-978: server template social.post_reposted (title).
  ///
  /// In en, this message translates to:
  /// **'{actor} reposted your post'**
  String notif_t_social_post_reposted(String actor);

  /// KAN-978: server template social.post_reposted (body).
  ///
  /// In en, this message translates to:
  /// **'Tap to see the post.'**
  String get notif_b_social_post_reposted;

  /// No description provided for @notif_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get notif_back;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get notif_refresh;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String notif_unread_count(int count);

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get notif_chip_unread;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Needs action'**
  String get notif_chip_needs_action;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notif_chip_messages;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Meetups'**
  String get notif_chip_meetups;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get notif_chip_system;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Earlier this week'**
  String get notif_section_this_week;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get notif_highlight_label;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Invitations, replies and game updates will show up here.'**
  String get notif_empty_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {filter}'**
  String notif_empty_filter_title(String filter);

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Try another filter or show everything.'**
  String get notif_empty_filter_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get notif_show_all;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing notifications saved at {time}. Actions are unavailable.'**
  String notif_offline_banner(String time);

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Actions are unavailable.'**
  String get notif_offline_banner_unsaved;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh. Showing your earlier list.'**
  String get notif_refresh_failed;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load notifications'**
  String get notif_load_failed_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get notif_load_failed_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get notif_try_again;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Refreshing'**
  String get notif_refreshing;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Load earlier notifications'**
  String get notif_load_earlier;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get notif_loading;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up'**
  String get notif_all_caught_up;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Back to notifications'**
  String get notif_target_back;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'This is no longer available'**
  String get notif_target_deleted_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'It was deleted after this notification was sent.'**
  String get notif_target_deleted_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'This was cancelled'**
  String get notif_target_cancelled_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'The organiser cancelled it. Pending actions no longer apply.'**
  String get notif_target_cancelled_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'This has expired'**
  String get notif_target_expired_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'The time to respond has passed.'**
  String get notif_target_expired_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have access'**
  String get notif_target_no_access_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'You can no longer view this. No details are shown.'**
  String get notif_target_no_access_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Already handled'**
  String get notif_target_resolved_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'You responded to this on another device.'**
  String get notif_target_resolved_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this'**
  String get notif_target_failed_title;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get notif_target_failed_hint;

  /// KAN-989 Notification Center shell.
  ///
  /// In en, this message translates to:
  /// **'{count} unread'**
  String notif_bell_unread(int count);

  /// KAN-988 notification row (NotificationRow.dc.html). Row action: decline an invite or a request.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get notif_action_decline;

  /// KAN-988 notification row (NotificationRow.dc.html). Row action on a waitlist promotion.
  ///
  /// In en, this message translates to:
  /// **'Cancel my place (no penalty)'**
  String get notif_action_cancel_place;

  /// KAN-988 notification row (NotificationRow.dc.html). The ⋯ button.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get notif_menu_more;

  /// KAN-988 notification row (NotificationRow.dc.html). Row menu.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get notif_menu_mark_read;

  /// KAN-988 notification row (NotificationRow.dc.html). Row menu.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get notif_menu_mark_unread;

  /// KAN-988 notification row (NotificationRow.dc.html). Row menu: mutes this kind.
  ///
  /// In en, this message translates to:
  /// **'Turn off notifications like this'**
  String get notif_menu_mute_kind;

  /// KAN-988 notification row (NotificationRow.dc.html). Row menu on a message.
  ///
  /// In en, this message translates to:
  /// **'Mute this conversation'**
  String get notif_menu_mute_conversation;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after muting the kind.
  ///
  /// In en, this message translates to:
  /// **'You won’t get notifications like this.'**
  String get notif_res_muted;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after muting the conversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation muted.'**
  String get notif_res_conversation_muted;

  /// KAN-988 notification row (NotificationRow.dc.html). Result link.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get notif_res_undo;

  /// KAN-988 notification row (NotificationRow.dc.html). Result link.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get notif_res_retry;

  /// KAN-988 notification row (NotificationRow.dc.html). Pending line.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get notif_pending_sending;

  /// KAN-988 notification row (NotificationRow.dc.html). Pending line for a decline.
  ///
  /// In en, this message translates to:
  /// **'Declining…'**
  String get notif_pending_declining;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after a failed action.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t do that. Check your connection.'**
  String get notif_res_failed;

  /// KAN-988 notification row (NotificationRow.dc.html). Result when the server says it was already done.
  ///
  /// In en, this message translates to:
  /// **'Already handled on another device'**
  String get notif_res_elsewhere;

  /// Notification row result when the server refuses an inline action (not a network failure); no Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t do that here. Open it to continue.'**
  String get notif_res_refused;

  /// KAN-988 notification row (NotificationRow.dc.html). Result for an action without a backend yet.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get notif_res_unavailable;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after Follow back.
  ///
  /// In en, this message translates to:
  /// **'Following {name}'**
  String notif_res_following(String name);

  /// KAN-988 notification row (NotificationRow.dc.html). A follow row when the viewer already follows back.
  ///
  /// In en, this message translates to:
  /// **'You follow each other'**
  String get notif_res_mutual;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after approving a join request.
  ///
  /// In en, this message translates to:
  /// **'{name} is in'**
  String notif_res_approved(String name);

  /// KAN-988 notification row (NotificationRow.dc.html). Result after declining a request.
  ///
  /// In en, this message translates to:
  /// **'Request declined'**
  String get notif_res_request_declined;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after declining an invite.
  ///
  /// In en, this message translates to:
  /// **'Invitation declined'**
  String get notif_res_invite_declined;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after Going.
  ///
  /// In en, this message translates to:
  /// **'You’re going · normal reminders continue'**
  String get notif_res_going;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after Not going.
  ///
  /// In en, this message translates to:
  /// **'Not going · reminders stopped'**
  String get notif_res_not_going;

  /// KAN-988 notification row (NotificationRow.dc.html). Result after Cancel my place.
  ///
  /// In en, this message translates to:
  /// **'Place given up · no penalty. The next person gets it.'**
  String get notif_res_place_given_up;

  /// KAN-988 notification row (NotificationRow.dc.html). The target was deleted or access was withdrawn.
  ///
  /// In en, this message translates to:
  /// **'This is no longer available'**
  String get notif_res_gone;

  /// KAN-988 notification row (NotificationRow.dc.html). The event started; the action no longer applies.
  ///
  /// In en, this message translates to:
  /// **'This has started'**
  String get notif_res_expired;

  /// KAN-988 notification row (NotificationRow.dc.html). Aggregation toggle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{See 1 person} other{See all {count} people}}'**
  String notif_people_see_all(int count);

  /// KAN-988 notification row (NotificationRow.dc.html). Aggregation toggle when open.
  ///
  /// In en, this message translates to:
  /// **'Hide people'**
  String get notif_people_hide;

  /// KAN-988 notification row (NotificationRow.dc.html). Aggregated actor; the name stays as entered.
  ///
  /// In en, this message translates to:
  /// **'{name} and {count, plural, =1{1 other} other{{count} others}}'**
  String notif_actor_and_others(String name, int count);

  /// KAN-988 notification row (NotificationRow.dc.html). Urgent pill.
  ///
  /// In en, this message translates to:
  /// **'Action needed'**
  String get notif_urgent_action;

  /// KAN-988 notification row (NotificationRow.dc.html). Change label.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get notif_change_time;

  /// KAN-988 notification row (NotificationRow.dc.html). Change label.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get notif_change_venue;

  /// KAN-988 notification row (NotificationRow.dc.html). Change label (waitlist).
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get notif_change_position;

  /// KAN-988 notification row (NotificationRow.dc.html). Excerpt label.
  ///
  /// In en, this message translates to:
  /// **'Your post'**
  String get notif_ex_your_post;

  /// KAN-988 notification row (NotificationRow.dc.html). Excerpt label.
  ///
  /// In en, this message translates to:
  /// **'Your comment'**
  String get notif_ex_your_comment;

  /// KAN-988 notification row (NotificationRow.dc.html). Meta: mutual followers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mutual follower} other{{count} mutual followers}}'**
  String notif_meta_mutual(int count);

  /// KAN-988 notification row (NotificationRow.dc.html). Meta: roster.
  ///
  /// In en, this message translates to:
  /// **'{count}/{capacity} players'**
  String notif_meta_players(int count, int capacity);

  /// KAN-992 push on device.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get notif_action_reply;

  /// KAN-992 push on device.
  ///
  /// In en, this message translates to:
  /// **'Give up your place?'**
  String get notif_push_cancel_place_title;

  /// KAN-992 push on device.
  ///
  /// In en, this message translates to:
  /// **'No penalty. The next player on the waitlist gets it.'**
  String get notif_push_cancel_place_hint;

  /// KAN-992 push on device.
  ///
  /// In en, this message translates to:
  /// **'Give up my place'**
  String get notif_push_cancel_place_confirm;

  /// KAN-992 push on device.
  ///
  /// In en, this message translates to:
  /// **'Keep my place'**
  String get notif_push_keep_place;

  /// KAN-1001 profile show-up rate, section label.
  ///
  /// In en, this message translates to:
  /// **'Show-up rate'**
  String get showup_rate_title;

  /// KAN-1001 the server's show-up percentage.
  ///
  /// In en, this message translates to:
  /// **'{rate}%'**
  String showup_rate_percent(int rate);

  /// KAN-1001 basis under the rate (games and meetups).
  ///
  /// In en, this message translates to:
  /// **'from {count, plural, =1{1 confirmed game} other{{count} confirmed games}}'**
  String showup_rate_basis(int count);

  /// KAN-1001 fewer than 3 confirmed games or meetups.
  ///
  /// In en, this message translates to:
  /// **'Not enough games yet'**
  String get showup_rate_not_enough;

  /// KAN-1001 own profile only: shows the rule.
  ///
  /// In en, this message translates to:
  /// **'How it\'s counted'**
  String get showup_rate_how_counted;

  /// KAN-1001 the counting rule, own profile.
  ///
  /// In en, this message translates to:
  /// **'Your rate is the share of your confirmed games and meetups you attended. Cancelled events, excused withdrawals and events that did not happen are not counted. It shows after 3 confirmed games or meetups.'**
  String get showup_rate_rule;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get g04_title;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get g04_cta;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Checking in…'**
  String get g04_submitting;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Opens {time}'**
  String g04_opens(String time);

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Open until {time}'**
  String g04_open_until(String time);

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String g04_starts(String time);

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Check-in opens 30 minutes before the start.'**
  String get g04_before_body;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Here already? Check in so the organiser knows.'**
  String get g04_open_body;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'You\'re checked in'**
  String get g04_checked_in;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Checked in at {time}'**
  String g04_checked_in_at(String time);

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Check-in is closed'**
  String get g04_closed;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Check-in ran until {time}. The organiser can still mark you as attended.'**
  String g04_closed_body(String time);

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'You\'re not on the roster'**
  String get g04_not_eligible;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Only confirmed players can check in. Players on the waitlist can\'t.'**
  String get g04_not_eligible_body;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'This was cancelled'**
  String get g04_cancelled;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load check-in'**
  String get g04_load_failed;

  /// KAN-998 G-04 check-in screen.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check in. Try again.'**
  String get g04_failed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get g05_title;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Check-ins, corrections and reviews'**
  String get g05_entry_note;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Check-in is open until {time}. You can correct attendance after it closes.'**
  String g05_during_window(String time);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Check-in closed. Tap a player to correct their attendance, then finalize.'**
  String get g05_after_window;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attendance is final. Players marked as no-show have 48h to ask for a review.'**
  String get g05_finalized;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Finalized automatically 24h after the end. Check-ins count as recorded; nobody was marked as no-show.'**
  String get g05_auto_finalized;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get g05_status_checked_in;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Not checked in'**
  String get g05_status_not;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Corrected: attended'**
  String get g05_status_corrected_attended;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Corrected: no-show'**
  String get g05_status_corrected_no_show;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get g05_status_attended;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get g05_status_pending_review;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Review requested'**
  String get g05_status_review_requested;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'No-show confirmed'**
  String get g05_status_no_show_confirmed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get g05_status_not_recorded;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String g05_reason_line(String reason);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Finalize'**
  String get g05_finalize;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attendance finalized'**
  String get g05_finalized_toast;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Change attendance'**
  String get g05_edit_title;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Mark attended'**
  String get g05_mark_attended;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Mark no-show'**
  String get g05_mark_no_show;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get g05_reason_label;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Shown to the player'**
  String get g05_reason_hint;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Add a reason'**
  String get g05_reason_required;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get g05_save;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attendance updated'**
  String get g05_saved;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update attendance. Try again.'**
  String get g05_failed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load attendance'**
  String get g05_load_failed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Only the organiser can see attendance'**
  String get g05_not_organiser;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'No players on the roster'**
  String get g05_empty;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Check-in is still open. Try again after it closes.'**
  String get g05_err_window_not_closed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attendance is already final.'**
  String get g05_err_finalized;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'This player is no longer on the roster.'**
  String get g05_err_not_participant;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'This was cancelled.'**
  String get g05_err_cancelled;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get g05_unknown_player;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'asked to review their attendance'**
  String get g06_review_verb;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get g06_note_label;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Accept correction'**
  String get g06_accept;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get g06_keep;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Decide within {hours}h, or it\'s accepted'**
  String g06_review_due(int hours);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Marked as attended. {name} was told.'**
  String g06_accepted_result(String name);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'No-show kept. {name} was told.'**
  String g06_kept_result(String name);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get g06_sending;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Marked as not attended'**
  String get g06_marked;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Confirms in {hours}h unless you ask for a review'**
  String g06_confirms_in(int hours);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Request review'**
  String get g06_request;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Request a review'**
  String get g06_sheet_title;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'The organiser sees your request and decides. If they don\'t answer in 48h, it\'s accepted.'**
  String get g06_sheet_body;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get g06_note_optional;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get g06_send;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Review requested'**
  String get g06_requested;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'The organiser decides within {hours}h. If they don\'t, it\'s accepted.'**
  String g06_requested_body(int hours);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Counted as attended'**
  String get g06_accepted;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'The organiser accepted your review.'**
  String get g06_accepted_body;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'The organiser didn\'t answer in 48h, so it counts as attended.'**
  String get g06_expired_body;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'No-show kept'**
  String get g06_kept;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'The organiser reviewed it and kept the no-show.'**
  String get g06_kept_body;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'No-show confirmed'**
  String get g06_confirmed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'48 hours passed without a review request.'**
  String get g06_confirmed_body;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get g06_not_recorded;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Attendance was finalized automatically. This doesn\'t count for or against you.'**
  String get g06_not_recorded_body;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Nothing to review'**
  String get g06_none;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the request. Try again.'**
  String get g06_failed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'The 48 hours to ask for a review have passed.'**
  String get g06_err_closed;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'There\'s no no-show to review.'**
  String get g06_err_no_pending;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'Organiser\'s reason: {reason}'**
  String g06_organiser_reason(String reason);

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'This didn\'t take place, so there\'s no attendance to finalize.'**
  String get g05_err_did_not_happen;

  /// KAN-999 G-05/G-06 attendance and no-show review.
  ///
  /// In en, this message translates to:
  /// **'This review was already decided.'**
  String get g06_err_already_decided;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Scheduled until {time}'**
  String lc_scheduled_until(String time);

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Started {time}'**
  String lc_started_at(String time);

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get lc_start;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Scheduled to end {time}'**
  String lc_awaiting(String time);

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Confirm the end, or mark it as did not happen.'**
  String get lc_awaiting_body_host;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the organiser to confirm the end.'**
  String get lc_awaiting_body_guest;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Confirm end'**
  String get lc_confirm_end;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Did not happen'**
  String get lc_did_not_happen;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Ended {time}'**
  String lc_confirmed(String time);

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Scheduled time ended'**
  String get lc_time_ended;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update. Try again.'**
  String get lc_failed;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'This activity is already closed.'**
  String get lc_already_closed;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'You can start once the scheduled time begins.'**
  String get lc_not_started_yet;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'This activity was cancelled'**
  String get lc_cancelled;

  /// KAN-1002 W2-F5 lifecycle card.
  ///
  /// In en, this message translates to:
  /// **'Closes automatically at {time}'**
  String lc_auto_close_at(String time);

  /// KAN-1002 W2-F5 lifecycle card: the first read failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the activity status.'**
  String get lc_load_failed;

  /// KAN-1002 W2-F5 lifecycle card: scheduled, no end time known.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get lc_scheduled;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'How did it go?'**
  String get g02_title;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Closes in {hours}h'**
  String g02_closes_in(int hours);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String g02_step_of(int step, int total);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get g02_step_score;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get g02_step_players;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Organiser'**
  String get g02_step_organiser;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get g02_step_venue;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Enter the final score and the side you played on.'**
  String get g02_score_hint;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Side A'**
  String get g02_side_a;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Side B'**
  String get g02_side_b;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'I played on'**
  String get g02_my_side;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Final score: {score}'**
  String g02_score_final(String score);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'The result is final, so the score can\'t be changed.'**
  String get g02_score_locked;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Rate the players you played with. Each one is optional.'**
  String get g02_players_hint;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Rate the organiser.'**
  String get g02_organiser_hint;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Rate the venue.'**
  String get g02_venue_hint;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get g02_next;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Skip step'**
  String get g02_skip;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get g02_submit;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get g02_back;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Submitted · waiting for others'**
  String get g02_submitted;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} have entered the score'**
  String g02_submitted_count(int done, int total);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Your ratings are in.'**
  String get g02_submitted_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get g02_closed;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'The 48 hours are over. This is what you gave.'**
  String get g02_closed_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Not eligible'**
  String get g02_not_eligible;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Your attendance for this activity wasn\'t recorded as attended, so there\'s nothing to rate.'**
  String get g02_not_eligible_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Not open yet'**
  String get g02_not_open;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'This opens once the organiser finalizes attendance.'**
  String get g02_not_open_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this.'**
  String get g02_load_failed;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get g02_unnamed;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'The 48 hours are over.'**
  String get g02_err_window_closed;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'You\'re not eligible for this activity.'**
  String get g02_err_not_eligible;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'The result is already final.'**
  String get g02_err_result_final;

  /// KAN-1027 post-activity score step: the event is not ended yet.
  ///
  /// In en, this message translates to:
  /// **'The score opens when the organiser confirms the game ended. You can rate the organiser and venue now.'**
  String get g02_score_not_ended;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'This activity hasn\'t ended yet.'**
  String get g02_err_not_ended;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'This activity was cancelled.'**
  String get g02_err_cancelled;

  /// KAN-968 post-activity MVP vote step.
  ///
  /// In en, this message translates to:
  /// **'MVP'**
  String get g02_step_mvp;

  /// KAN-968 post-activity MVP vote step.
  ///
  /// In en, this message translates to:
  /// **'Who was the best player? Pick one, or skip.'**
  String get g02_mvp_hint;

  /// KAN-968 post-activity MVP vote step.
  ///
  /// In en, this message translates to:
  /// **'You can\'t vote for yourself.'**
  String get g02_err_mvp_self;

  /// KAN-968 post-activity MVP vote step.
  ///
  /// In en, this message translates to:
  /// **'That player can\'t be voted for. Pick another.'**
  String get g02_err_mvp_player;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Try again.'**
  String get g02_err_generic;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get g03_title;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for scores'**
  String get g03_waiting;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} players have entered the score.'**
  String g03_waiting_body(int done, int total);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'{votes} of {total} said {score}'**
  String g03_majority(int votes, int total, String score);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Confirms automatically in {hours}h'**
  String g03_confirms_in(int hours);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Other scores'**
  String get g03_spread;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'{score} · {votes}'**
  String g03_spread_row(String score, int votes);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get g03_approve;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get g03_reject;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get g03_approved;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Final score entered'**
  String get g03_rejected;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Confirmed after 24h'**
  String get g03_auto;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Final score {score}.'**
  String g03_final_body(String score);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Closed with no result'**
  String get g03_closed_no_result;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'No final score was entered within 24h.'**
  String get g03_closed_no_result_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Tie: no majority'**
  String get g03_tie;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'The votes are tied. Enter the final score within {hours}h, or it closes with no result.'**
  String g03_tie_body(int hours);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Enter final score'**
  String get g03_enter_final;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'The organiser has the last word.'**
  String get g03_player_note;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'No score for this activity'**
  String get g03_non_competitive;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Result approved'**
  String get g03_approved_toast;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'There\'s no majority score to approve.'**
  String get g03_err_no_majority;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'No one has entered a score yet.'**
  String get g03_err_no_submissions;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Only the organiser can do this.'**
  String get g03_err_not_organiser;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Final score'**
  String get g03f_title;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Enter the final score. It\'s final for everyone.'**
  String get g03f_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Enter by {time}'**
  String g03f_deadline(String time);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Confirm final score'**
  String get g03f_confirm;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Final score saved'**
  String get g03f_saved;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid score.'**
  String get g03f_err_invalid;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Closes in {minutes} min'**
  String g02_closes_in_min(int minutes);

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the score.'**
  String get g02_score_load_failed;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again'**
  String get g02_dismiss;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get g02_dismissed_title;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'You won\'t be asked about this activity again.'**
  String get g02_dismissed;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Only the organiser sets the final score'**
  String get g03f_organiser_only;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'You\'ll see the result once it\'s confirmed.'**
  String get g03f_organiser_only_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for players\' scores'**
  String get g03f_waiting;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'You can set the final score once players have sent theirs.'**
  String get g03f_waiting_body;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Rate and score'**
  String get pa_entry_rate;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Open for 48 hours after the activity'**
  String get pa_entry_rate_note;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Review result'**
  String get pa_entry_review;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Approve it or set the final score'**
  String get pa_entry_review_note;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get notif_action_dismiss;

  /// KAN-1000 G-02/G-03 post-activity flow and result approval.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get notif_res_rating_dismissed;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Review sign-in'**
  String get sec6_review_title;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Sign-ins and devices'**
  String get sec6_list_title;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'New sign-in'**
  String get sec6_new_signin;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'{date} · {time}'**
  String sec6_at(String date, String time);

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Approximate city unavailable'**
  String get sec6_place_unknown;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get sec6_device_unknown;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Secure my account'**
  String get sec6_secure;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Wasn\'t you? Secure your account'**
  String get sec6_wasnt_you;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'You confirmed this was you'**
  String get sec6_confirmed;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'That device was signed out. Change your password next.'**
  String get sec6_secured;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get sec6_change_password;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Confirm this from another device you use.'**
  String get sec6_confirm_elsewhere;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'This is the device you\'re using now.'**
  String get sec6_current_note;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your answer. Try again.'**
  String get sec6_failed;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'This sign-in was already handled.'**
  String get sec6_already;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your sign-ins.'**
  String get sec6_load_failed;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'This sign-in is no longer in your list.'**
  String get sec6_not_found;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sec6_sending;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Changed {when}'**
  String sec6_changed_at(String when);

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'If you made this change, there\'s nothing to do.'**
  String get sec6_change_hint;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Signed in now'**
  String get sec6_active;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Recent sign-ins'**
  String get sec6_recent;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get sec6_this_device;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get sec6_sign_out;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get sec6_signed_out;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Signed out of {device}'**
  String sec6_signed_out_toast(String device);

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'No sign-ins yet'**
  String get sec6_empty;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Security notices are always on and can\'t be muted.'**
  String get sec6_always_on;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Sign-ins and devices'**
  String get sec6_acct_row;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'See where your account is signed in'**
  String get sec6_acct_row_sub;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Last sign-in · {when} · {device}'**
  String sec6_last_sign_in(String when, String device);

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Review sign-ins'**
  String get sec6_review_sign_ins;

  /// KAN-1003 W2-F6 security screens.
  ///
  /// In en, this message translates to:
  /// **'Known device, nothing to do'**
  String get sec6_known;

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Starts in {minutes} min'**
  String oc_starts_in(int minutes);

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Starting now'**
  String get oc_starting_now;

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Scheduled time running'**
  String get oc_time_running;

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Changed: {old} → {now}'**
  String oc_changed(String old, String now);

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String oc_more(int count);

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Your activities now'**
  String get oc_sheet_title;

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get oc_game;

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'Meetup'**
  String get oc_meetup;

  /// KAN-1008 W3-F1 ongoing card.
  ///
  /// In en, this message translates to:
  /// **'You\'re organising'**
  String get oc_organiser;

  /// KAN-1008 W3-F1 ongoing card: the organiser confirmed the end. No time: the server has no actual end.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get oc_ended;

  /// No description provided for @g02_organiser_title.
  ///
  /// In en, this message translates to:
  /// **'You organised this activity'**
  String get g02_organiser_title;

  /// No description provided for @g02_organiser_body.
  ///
  /// In en, this message translates to:
  /// **'Players rate it; you can review the result.'**
  String get g02_organiser_body;

  /// KAN-1000 organiser body on a meetup or a non-competitive game, which has no result to review.
  ///
  /// In en, this message translates to:
  /// **'Players can rate it.'**
  String get g02_organiser_body_no_result;

  /// No description provided for @g02_organiser_result.
  ///
  /// In en, this message translates to:
  /// **'Review the result'**
  String get g02_organiser_result;

  /// Check-in CTA: the bottom bar of a game or meetup detail.
  ///
  /// In en, this message translates to:
  /// **'Leave game'**
  String get game_leave;

  /// Check-in CTA: the bottom bar of a game or meetup detail.
  ///
  /// In en, this message translates to:
  /// **'Leaving…'**
  String get game_leaving;

  /// Check-in CTA: the bottom bar of a game or meetup detail.
  ///
  /// In en, this message translates to:
  /// **'Leave game?'**
  String get game_leave_title;

  /// Check-in CTA: the bottom bar of a game or meetup detail.
  ///
  /// In en, this message translates to:
  /// **'You will lose your spot and may not be able to rejoin.'**
  String get game_leave_body;

  /// Check-in CTA: the bottom bar of a game or meetup detail.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get game_leave_confirm;

  /// Check-in CTA: the bottom bar of a game or meetup detail.
  ///
  /// In en, this message translates to:
  /// **'Can\'t make it'**
  String get meetups_cant_make_it;

  /// Title of the in-place check-in confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Check in now?'**
  String get g04_confirm_title;

  /// Confirms the check-in in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Yes, check in'**
  String get g04_confirm_yes;

  /// Closes the check-in sheet without checking in.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get g04_confirm_no;

  /// Home game card: the game is past its start, no scheduled end.
  ///
  /// In en, this message translates to:
  /// **'Under way'**
  String get hc_under_way;

  /// Home game card: the game is past its start; time is the scheduled end.
  ///
  /// In en, this message translates to:
  /// **'Under way · until {time}'**
  String hc_under_way_until(String time);

  /// Home game card: small status once the player checked in.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get hc_checked_in;

  /// Home game card: start and end time on one line.
  ///
  /// In en, this message translates to:
  /// **'{start} until {end}'**
  String hc_time_range(String start, String end);

  /// Home game card: check-in window is open for the player.
  ///
  /// In en, this message translates to:
  /// **'Check in available'**
  String get hc_check_in_available;

  /// Home game card: check-in window has closed without a check-in.
  ///
  /// In en, this message translates to:
  /// **'Check in closed'**
  String get hc_check_in_closed;

  /// Settings: heading of the 12/24-hour clock choice.
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get settings_time_format_title;

  /// Settings: follow the device's 12/24-hour setting.
  ///
  /// In en, this message translates to:
  /// **'Follow device'**
  String get settings_time_format_system;

  /// Settings: show times as 2:45 PM.
  ///
  /// In en, this message translates to:
  /// **'12-hour'**
  String get settings_time_format_12;

  /// Settings: show times as 14:45.
  ///
  /// In en, this message translates to:
  /// **'24-hour'**
  String get settings_time_format_24;

  /// KAN-971 hashtag page follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get hashtag_follow;

  /// KAN-971 hashtag page follow.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get hashtag_following;

  /// KAN-971 hashtag page follow.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update this hashtag. Try again.'**
  String get hashtag_follow_failed;

  /// KAN-971 hashtag page follow.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get hashtag_follow_retry;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String ban_remove_title(String name);

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'They will lose their spot and be notified. If the game has a waitlist, the first player in line takes their place.'**
  String get ban_remove_game_body;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Remove only'**
  String get ban_remove_only;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Remove and ban from this event'**
  String get ban_remove_event;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Remove and ban from this series'**
  String get ban_remove_series;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Remove and ban from all my events'**
  String get ban_remove_all;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get ban_reason_label;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get ban_remove_confirm;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'You can\'t join this event.'**
  String get ban_join_refused;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Banned people'**
  String get ban_list_title;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'People you banned from your events'**
  String get ban_list_sub;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t banned anyone.'**
  String get ban_list_empty;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load banned people.'**
  String get ban_list_load_failed;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'All your events'**
  String get ban_scope_all;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Event: {title}'**
  String ban_scope_event(String title);

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Series: {title}'**
  String ban_scope_series(String title);

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'One event'**
  String get ban_scope_one_event;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get ban_unknown_person;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Unban'**
  String get ban_unban;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Unban {name}?'**
  String ban_unban_title(String name);

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'They will be able to join again.'**
  String get ban_unban_body;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Ban lifted'**
  String get ban_unbanned;

  /// KAN-1014 organiser bans.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t lift the ban. Try again.'**
  String get ban_unban_failed;

  /// No description provided for @notif_channels_group_games.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get notif_channels_group_games;

  /// No description provided for @notif_channels_group_meetups.
  ///
  /// In en, this message translates to:
  /// **'Meet-ups'**
  String get notif_channels_group_meetups;

  /// No description provided for @notif_channels_group_activities.
  ///
  /// In en, this message translates to:
  /// **'Check-in & results'**
  String get notif_channels_group_activities;

  /// No description provided for @notif_channels_group_messages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notif_channels_group_messages;

  /// No description provided for @notif_channels_group_social.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get notif_channels_group_social;

  /// No description provided for @notif_channels_group_booking.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get notif_channels_group_booking;

  /// No description provided for @notif_channels_group_security.
  ///
  /// In en, this message translates to:
  /// **'Account & security'**
  String get notif_channels_group_security;

  /// No description provided for @notif_channels_group_system.
  ///
  /// In en, this message translates to:
  /// **'Dabbler'**
  String get notif_channels_group_system;

  /// No description provided for @notif_channels_all.
  ///
  /// In en, this message translates to:
  /// **'All \'{group}\''**
  String notif_channels_all(String group);

  /// No description provided for @notif_channels_locked_note.
  ///
  /// In en, this message translates to:
  /// **'Security alerts protect your account and cannot be turned off.'**
  String get notif_channels_locked_note;

  /// No description provided for @notif_channels_update_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that change. Try again.'**
  String get notif_channels_update_failed;

  /// No description provided for @manage_sports_add_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add this sport. Try again.'**
  String get manage_sports_add_failed;

  /// No description provided for @manage_sports_remove_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove this sport. Try again.'**
  String get manage_sports_remove_failed;

  /// No description provided for @manage_sports_remove_primary.
  ///
  /// In en, this message translates to:
  /// **'Your primary sport can\'t be removed. Change your primary sport first.'**
  String get manage_sports_remove_primary;

  /// No description provided for @manage_sports_title.
  ///
  /// In en, this message translates to:
  /// **'Manage Sports'**
  String get manage_sports_title;

  /// No description provided for @manage_sports_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a sport to add or remove it from your profile.'**
  String get manage_sports_subtitle;

  /// No description provided for @manage_sports_search.
  ///
  /// In en, this message translates to:
  /// **'Search sports'**
  String get manage_sports_search;

  /// No description provided for @manage_sports_no_match.
  ///
  /// In en, this message translates to:
  /// **'No sports match your search'**
  String get manage_sports_no_match;

  /// No description provided for @manage_sports_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sports'**
  String get manage_sports_load_failed;

  /// No description provided for @manage_sports_last_sport.
  ///
  /// In en, this message translates to:
  /// **'You must have at least one sport'**
  String get manage_sports_last_sport;

  /// KAN-1061: Manage Sports section for the sports the user plays (active sport cards)
  ///
  /// In en, this message translates to:
  /// **'My sports'**
  String get manage_sports_section_mine;

  /// KAN-1061: Manage Sports section for followed sports (interests)
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get manage_sports_section_following;

  /// KAN-1061: unfollow blocked because the sport is still in My sports
  ///
  /// In en, this message translates to:
  /// **'Remove it from your sports first'**
  String get manage_sports_unfollow_in_my_sports;

  /// KAN-1062 notification-permission sheet (Home).
  ///
  /// In en, this message translates to:
  /// **'Stay Updated'**
  String get notif_perm_title;

  /// KAN-1062 notification-permission sheet (Home).
  ///
  /// In en, this message translates to:
  /// **'Get notified about game invites, squad updates, and messages. Never miss out on the action!'**
  String get notif_perm_body;

  /// KAN-1062 notification-permission sheet (Home).
  ///
  /// In en, this message translates to:
  /// **'Enable Notifications'**
  String get notif_perm_enable;

  /// KAN-1062 notification-permission sheet (Home).
  ///
  /// In en, this message translates to:
  /// **'Remind Me Later'**
  String get notif_perm_remind_later;

  /// KAN-1062 notification-permission sheet (Home).
  ///
  /// In en, this message translates to:
  /// **'No Thanks'**
  String get notif_perm_no_thanks;

  /// KAN-1062 notification-permission sheet (Home).
  ///
  /// In en, this message translates to:
  /// **'Notifications enabled!'**
  String get notif_perm_enabled_toast;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Remove it from your sports first'**
  String get sport_overview_unfollow_in_my_sports;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Add to my sports'**
  String get sport_overview_add_to_my_sports;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'In my sports'**
  String get sport_overview_in_my_sports;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Remove {sport} from your sports?'**
  String sport_overview_remove_from_my_sports_title(String sport);

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Your {sport} card is hidden and its stats are kept. You still follow {sport}.'**
  String sport_overview_remove_from_my_sports_text(String sport);

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get sport_overview_remove_from_my_sports_confirm;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Added to your sports'**
  String get sport_overview_added_to_my_sports;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Removed from your sports'**
  String get sport_overview_removed_from_my_sports;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update your sports. Try again.'**
  String get sport_overview_my_sports_failed;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'This is your last sport, so you can\'t remove it.'**
  String get sport_overview_remove_last;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'This is your primary sport, so you can\'t remove it.'**
  String get sport_overview_remove_primary;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Player} other{Players}}'**
  String sport_overview_players_label(int count);

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Add {sport} to your sports'**
  String sport_overview_join_add_title(String sport);

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Set your {sport} level'**
  String sport_overview_join_level_title(String sport);

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Pick your level to join. You can change it later.'**
  String get sport_overview_join_level_text;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Add and join'**
  String get sport_overview_join_add_confirm;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Save and join'**
  String get sport_overview_join_level_confirm;

  /// KAN-1060 sport page and join gate.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your sport, so you haven\'t joined. Try again.'**
  String get sport_overview_join_failed;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Squads'**
  String get squads_title;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Your squads, invites and requests'**
  String get squads_profile_row_sub;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Create squad'**
  String get squads_create;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'No squads yet'**
  String get squads_empty_title;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Create a squad for one of your sports and invite players.'**
  String get squads_empty_text;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Captain'**
  String get squads_badge_captain;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Founder'**
  String get squads_badge_founder;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Squad invites'**
  String get squads_invites_title;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'No pending invites'**
  String get squads_invites_empty;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get squads_accept;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get squads_decline;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You joined the squad'**
  String get squads_accepted;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Invite declined'**
  String get squads_declined;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load squads.'**
  String get squads_load_failed;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get squads_retry;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Squad name'**
  String get squads_field_name;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get squads_field_sport;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'City or area'**
  String get squads_field_city;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Max members (optional)'**
  String get squads_field_max;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 60 characters.'**
  String get squads_name_invalid;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Pick a sport.'**
  String get squads_sport_required;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 2 to 200.'**
  String get squads_max_invalid;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Add a sport to your profile first.'**
  String get squads_no_sports;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Squad created'**
  String get squads_created;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Roster'**
  String get squads_roster;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You founded this squad'**
  String get squads_role_founder;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You\'re a captain'**
  String get squads_role_captain;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You\'re a member'**
  String get squads_role_member;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You\'re not in this squad'**
  String get squads_role_none;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Invite players'**
  String get squads_invite_players;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Leave squad'**
  String get squads_leave;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You left the squad'**
  String get squads_left;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Request to join'**
  String get squads_request_join;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get squads_request_pending;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Make captain'**
  String get squads_make_captain;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Remove captain role'**
  String get squads_remove_captain;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Remove from squad'**
  String get squads_remove_member;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Join requests'**
  String get squads_requests_title;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get squads_saved;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This squad isn\'t available.'**
  String get squads_not_found;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Search players by name or username'**
  String get squads_invite_search;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Your followers'**
  String get squads_invite_followers;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get squads_invite_send;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get squads_invite_sent;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'No players found.'**
  String get squads_invite_none;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get squads_unknown_player;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Only player profiles can do this.'**
  String get squads_err_not_player;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Your account is on the bench or frozen, so you can\'t do this now.'**
  String get squads_err_benched;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'You already founded a squad for this sport.'**
  String get squads_err_founder_limit;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'That sport isn\'t available.'**
  String get squads_err_invalid_sport;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Only the squad\'s captains can do this.'**
  String get squads_err_not_authorized;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Only the founder can change captains.'**
  String get squads_err_not_owner;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This squad is full.'**
  String get squads_err_full;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This squad is invite only.'**
  String get squads_err_invite_only;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This squad isn\'t taking new members.'**
  String get squads_err_closed;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This invite is no longer available.'**
  String get squads_err_invite_gone;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'That player isn\'t in the squad.'**
  String get squads_err_not_member;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get squads_err_generic;

  /// KAN-1065 Squads: member count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 member} other{{count} members}}'**
  String squads_members_count(int count);

  /// KAN-1067: Dabbler rating count next to the stars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{(1 rating)} other{({count} ratings)}}'**
  String venue_rating_count(int count);

  /// KAN-1067: label on a venue's Google rating fallback.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get venue_rating_google;

  /// KAN-1067: venue detail rating tile with no rating.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get venue_rating_none;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Request declined'**
  String get squads_decline_request_done;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This player is on the bench or frozen, so they can\'t join now.'**
  String get squads_err_requester_benched;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer available.'**
  String get squads_err_request_gone;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'Make another member captain before you leave.'**
  String get squads_err_founder_cannot_leave;

  /// KAN-1065 Squads.
  ///
  /// In en, this message translates to:
  /// **'The founder can\'t be removed.'**
  String get squads_err_cannot_remove_founder;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String venue_distance_km(String km);

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'{m} m'**
  String venue_distance_m(String m);

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Members lounge'**
  String get venue_amenity_members_lounge;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Cricket nets'**
  String get venue_amenity_cricket_nets;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Prayer room'**
  String get venue_amenity_prayer_room;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Pro shop'**
  String get venue_amenity_pro_shop;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Spa'**
  String get venue_amenity_spa;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Steam room'**
  String get venue_amenity_steam_room;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Jacuzzi'**
  String get venue_amenity_jacuzzi;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Kids area'**
  String get venue_amenity_kids_area;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Juice bar'**
  String get venue_amenity_juice_bar;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Sauna'**
  String get venue_amenity_sauna;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Water station'**
  String get venue_amenity_water;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Ice bath'**
  String get venue_amenity_ice_bath;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Valet parking'**
  String get venue_amenity_valet_parking;

  /// KAN-1072 venue distance / facility label.
  ///
  /// In en, this message translates to:
  /// **'Swimming pool'**
  String get venue_amenity_swimming_pool;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get venue_hours_closed;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Open until {time}'**
  String venue_hours_open_until(String time);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Open until midnight'**
  String get venue_hours_open_until_midnight;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Open 24 hours'**
  String get venue_hours_open_24h;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get venue_hours_daily;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get venue_hours_group_weekdays;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get venue_hours_group_fri;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get venue_hours_group_sat;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get venue_hours_group_sun;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'{days} {open} – {close}'**
  String venue_hours_group_range(String days, String open, String close);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'{days}: closed'**
  String venue_hours_group_closed(String days);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'{days}: 24 hours'**
  String venue_hours_group_all_day(String days);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 space} other{{count} spaces}}'**
  String venue_spaces_count(int count);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Bookable areas'**
  String get venue_bookable_areas;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Spaces'**
  String get venue_spaces_title;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bookable area} other{{count} bookable areas}}'**
  String venue_spaces_subtitle(int count);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get venue_free;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'{currency} {price} / hour'**
  String venue_price_per_hour_value(String currency, String price);

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'per hour'**
  String get venue_per_hour;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Facilities'**
  String get venue_facilities;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get venue_where;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Map of the venue'**
  String get venue_map_semantic;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Address unavailable'**
  String get venue_address_unavailable;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Open map'**
  String get venue_open_map;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get venue_phone;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get venue_website;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Save venue'**
  String get venue_save;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Unsave venue'**
  String get venue_unsave;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Share venue'**
  String get venue_share;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Failed to load venue'**
  String get venue_load_failed;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and try again.'**
  String get venue_load_failed_text;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get venue_retry;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save venues'**
  String get venue_sign_in_to_save;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Could not open link'**
  String get venue_link_failed;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Phone number not available'**
  String get venue_phone_unavailable;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Calling not supported on this device'**
  String get venue_call_unsupported;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Could not open phone dialer'**
  String get venue_dialer_failed;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Football'**
  String get venue_sport_football;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Basketball'**
  String get venue_sport_basketball;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Tennis'**
  String get venue_sport_tennis;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Padel'**
  String get venue_sport_padel;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Cricket'**
  String get venue_sport_cricket;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Swimming'**
  String get venue_sport_swimming;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get venue_sport_running;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Gym & Fitness'**
  String get venue_sport_gym;

  /// KAN-1154: where Book, Join or RSVP would be, for a Partner.
  ///
  /// In en, this message translates to:
  /// **'Partner profiles can\'t book or join yet. This is coming soon.'**
  String get partner_cant_join;

  /// KAN-1081 sport name.
  ///
  /// In en, this message translates to:
  /// **'Badminton'**
  String get venue_sport_badminton;

  /// KAN-1081 sport name.
  ///
  /// In en, this message translates to:
  /// **'Volleyball'**
  String get venue_sport_volleyball;

  /// KAN-1081 sport name.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get venue_sport_cycling;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Yoga'**
  String get venue_sport_yoga;

  /// KAN-1073 venue detail.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get venue_sport_other;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get gd_status_upcoming;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get gd_status_live;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get gd_status_ended;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get gd_status_cancelled;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{count} of {capacity} players in'**
  String gd_players_in(int count, int capacity);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get gd_full;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left} other{{count} spots left}}'**
  String gd_spots_left(int count);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open spot} other{{count} open spots}}'**
  String gd_open_spots(int count);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String gd_until(String time);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get gd_free;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get gd_paid;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get gd_entry;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Entry · No fees'**
  String get gd_entry_no_fees;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Hosted by'**
  String get gd_hosted_by;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get gd_host;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 join request} other{{count} join requests}}'**
  String gd_join_requests(int count);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Wants to join'**
  String get gd_wants_to_join;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Approve {name}'**
  String gd_approve(String name);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Deny {name}'**
  String gd_deny(String name);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from game'**
  String gd_remove_player(String name);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'No players yet — be the first to join!'**
  String get gd_no_players;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Waitlisted'**
  String get gd_waitlisted;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get gd_where;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Join game'**
  String get gd_join_game;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Join waitlist'**
  String get gd_join_waitlist;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Request to join'**
  String get gd_request_join;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Join (invited)'**
  String get gd_join_invited;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Joining…'**
  String get gd_joining;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Requesting…'**
  String get gd_requesting;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get gd_cancelling;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get gd_cancel_request;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Game not found'**
  String get gd_not_found;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get gd_go_back;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Dabbler is better in the app'**
  String get gd_app_banner;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Open app'**
  String get gd_open_app;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{m}m'**
  String gd_duration_m(int m);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{h}h'**
  String gd_duration_h(int h);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{h}h {m}m'**
  String gd_duration_hm(int h, int m);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get gd_untitled_game;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 view} other{{count} views}}'**
  String post_detail_views_n(int n, String count);

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get nav_create_action;

  /// KAN-1074 QA fixes.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get nav_close_menu;

  /// KAN-1075 Squads delete.
  ///
  /// In en, this message translates to:
  /// **'Delete squad'**
  String get squads_delete;

  /// KAN-1075 Squads delete.
  ///
  /// In en, this message translates to:
  /// **'Delete this squad?'**
  String get squads_delete_confirm_title;

  /// KAN-1075 Squads delete.
  ///
  /// In en, this message translates to:
  /// **'You are the only member. Deleting removes the squad for good.'**
  String get squads_delete_confirm_body;

  /// KAN-1075 Squads delete.
  ///
  /// In en, this message translates to:
  /// **'Squad deleted'**
  String get squads_deleted;

  /// KAN-1075 Squads delete.
  ///
  /// In en, this message translates to:
  /// **'You are the only member. Delete the squad instead.'**
  String get squads_err_founder_only_member;

  /// KAN-1075 Squads delete.
  ///
  /// In en, this message translates to:
  /// **'Remove the other members before deleting the squad.'**
  String get squads_err_has_members;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get explore_title;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get explore_sport_all;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Equestrian'**
  String get explore_sport_equestrian;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Shooting'**
  String get explore_sport_shooting;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Location not available'**
  String get explore_location_unavailable;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get explore_library;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Search games and venues'**
  String get explore_search_games_venues;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Search venues'**
  String get explore_search_venues;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Sort: Soonest first'**
  String get explore_sort_soonest;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Sort: Latest first'**
  String get explore_sort_latest;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Sort: Closest first'**
  String get explore_sort_closest;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Sort: Farthest first'**
  String get explore_sort_farthest;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Enable Location'**
  String get explore_enable_location;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'No {sport} games found'**
  String explore_no_games(String sport);

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Be the first to create one!'**
  String get explore_no_games_hint;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'No {sport} venues found around you'**
  String explore_no_venues(String sport);

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Try a nearby location or add a new venue'**
  String get explore_no_venues_hint;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Filter Results'**
  String get explore_filter_title;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get explore_filter_area;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Select Area'**
  String get explore_filter_select_area;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Price Range (AED)'**
  String get explore_filter_price;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'AED {low} - AED {high}'**
  String explore_filter_price_value(int low, int high);

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Minimum Rating'**
  String get explore_filter_min_rating;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Any rating'**
  String get explore_filter_any_rating;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'{rating}+ stars'**
  String explore_filter_rating_value(String rating);

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Amenities'**
  String get explore_filter_amenities;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get explore_amenity_parking;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Showers'**
  String get explore_amenity_showers;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get explore_amenity_indoor;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get explore_amenity_outdoor;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Cafeteria'**
  String get explore_amenity_cafeteria;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get explore_filter_apply;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Game Type'**
  String get explore_filter_game_type;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Surface Type'**
  String get explore_filter_surface_type;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Match Format'**
  String get explore_filter_match_format;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Ball Type'**
  String get explore_filter_ball_type;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Over Format'**
  String get explore_filter_over_format;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Pitch Type'**
  String get explore_filter_pitch_type;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Court Type'**
  String get explore_filter_court_type;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'{count} Overs'**
  String explore_filter_overs(int count);

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sheet_close;

  /// No description provided for @sheet_dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get sheet_dismiss;

  /// No description provided for @time_picker_hour.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get time_picker_hour;

  /// No description provided for @time_picker_minute.
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get time_picker_minute;

  /// No description provided for @time_picker_period.
  ///
  /// In en, this message translates to:
  /// **'AM or PM'**
  String get time_picker_period;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Futsal'**
  String get explore_opt_futsal;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Competitive'**
  String get explore_opt_competitive;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Casual'**
  String get explore_opt_casual;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Grass'**
  String get explore_opt_grass;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Artificial Turf'**
  String get explore_opt_artificial_turf;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Indoor Court'**
  String get explore_opt_indoor_court;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Concrete'**
  String get explore_opt_concrete;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Test Match'**
  String get explore_opt_test_match;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Box Cricket'**
  String get explore_opt_box_cricket;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Tennis Ball'**
  String get explore_opt_tennis_ball;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Leather Ball'**
  String get explore_opt_leather_ball;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Season Ball'**
  String get explore_opt_season_ball;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Soft Ball'**
  String get explore_opt_soft_ball;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Turf'**
  String get explore_opt_turf;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Matting'**
  String get explore_opt_matting;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Astro Turf'**
  String get explore_opt_astro_turf;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Singles'**
  String get explore_opt_singles;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Doubles'**
  String get explore_opt_doubles;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Mixed Doubles'**
  String get explore_opt_mixed_doubles;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get explore_opt_indoor;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get explore_opt_outdoor;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Covered'**
  String get explore_opt_covered;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Artificial Grass'**
  String get explore_opt_artificial_grass;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Cement'**
  String get explore_opt_cement;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Porcelain'**
  String get explore_opt_porcelain;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Half Court'**
  String get explore_opt_half_court;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Social Ride'**
  String get explore_opt_social_ride;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Training Ride'**
  String get explore_opt_training_ride;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Group Ride'**
  String get explore_opt_group_ride;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Long Run'**
  String get explore_opt_long_run;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Intervals'**
  String get explore_opt_intervals;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Trail'**
  String get explore_opt_trail;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Pool Training'**
  String get explore_opt_pool_training;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Lane Session'**
  String get explore_opt_lane_session;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Open Water'**
  String get explore_opt_open_water;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Indoor 6v6'**
  String get explore_opt_indoor_6v6;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Beach 2v2'**
  String get explore_opt_beach_2v2;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Beach 4v4'**
  String get explore_opt_beach_4v4;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get explore_opt_strength;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get explore_opt_circuit;

  /// KAN-1081 QA: Explore / sheets.
  ///
  /// In en, this message translates to:
  /// **'Mobility'**
  String get explore_opt_mobility;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Invite player'**
  String get inv_invite_player;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Invite a player'**
  String get inv_sheet_title;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Search by name or username'**
  String get inv_search_hint;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 letters'**
  String get inv_search_min;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'No players found'**
  String get inv_no_results;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get inv_invite;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Invite sent to {name}'**
  String inv_sent(String name);

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the invite. Try again.'**
  String get inv_failed;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Only players can be invited.'**
  String get inv_err_not_player;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'They\'re already in.'**
  String get inv_err_on_roster;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You can\'t invite this person.'**
  String get inv_err_blocked;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Only the organiser can do this.'**
  String get inv_err_not_host;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue.'**
  String get inv_err_auth;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'re invited'**
  String get inv_pending_title;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'{name} invited you to join.'**
  String inv_pending_body(String name);

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been invited to join.'**
  String get inv_pending_body_anon;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get inv_accept;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get inv_decline;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'re in!'**
  String get inv_joined;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist (#{position}).'**
  String inv_waitlisted(int position);

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist.'**
  String get inv_waitlisted_plain;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'re already in.'**
  String get inv_already_in;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Invite declined.'**
  String get inv_declined;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t answer the invite. Try again.'**
  String get inv_accept_failed;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'This invite no longer exists.'**
  String get inv_err_not_found;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You already declined this invite.'**
  String get inv_err_declined;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'The organiser withdrew this invite.'**
  String get inv_err_withdrawn;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'This invite has expired.'**
  String get inv_err_expired;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You accepted this invite and later left.'**
  String get inv_err_accepted_left;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'This was cancelled.'**
  String get inv_err_cancelled;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'This has already started.'**
  String get inv_err_started;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Your account is frozen.'**
  String get inv_err_frozen;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Switch to your player profile to accept.'**
  String get inv_err_not_a_player;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'You can\'t join this.'**
  String get inv_err_banned;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile first.'**
  String get inv_err_no_profile;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get inv_waitlist_title;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the waitlist.'**
  String get inv_waitlist_failed;

  /// KAN-1085 invites and waitlist.
  ///
  /// In en, this message translates to:
  /// **'#{position}'**
  String inv_waitlist_position(int position);

  /// KAN-1084 confirm deleting own post.
  ///
  /// In en, this message translates to:
  /// **'Delete post?'**
  String get post_delete_confirm_title;

  /// No description provided for @post_delete_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get post_delete_confirm_body;

  /// No description provided for @post_delete_confirm_action.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get post_delete_confirm_action;

  /// No description provided for @nav_classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get nav_classes;

  /// No description provided for @nav_create_class.
  ///
  /// In en, this message translates to:
  /// **'Create class'**
  String get nav_create_class;

  /// No description provided for @classes_title.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get classes_title;

  /// No description provided for @classes_view_list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get classes_view_list;

  /// No description provided for @classes_view_calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get classes_view_calendar;

  /// No description provided for @classes_all_sports.
  ///
  /// In en, this message translates to:
  /// **'All sports'**
  String get classes_all_sports;

  /// No description provided for @classes_tag_class.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get classes_tag_class;

  /// No description provided for @classes_tag_course.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get classes_tag_course;

  /// No description provided for @classes_level_beginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get classes_level_beginner;

  /// No description provided for @classes_level_intermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get classes_level_intermediate;

  /// No description provided for @classes_level_advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get classes_level_advanced;

  /// No description provided for @classes_level_all.
  ///
  /// In en, this message translates to:
  /// **'All levels'**
  String get classes_level_all;

  /// No description provided for @classes_session_of.
  ///
  /// In en, this message translates to:
  /// **'Session {index} of {count}'**
  String classes_session_of(int index, int count);

  /// No description provided for @classes_spots_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot left} other{{count} spots left}}'**
  String classes_spots_left(int count);

  /// No description provided for @classes_full_waitlist.
  ///
  /// In en, this message translates to:
  /// **'Full · waitlist open'**
  String get classes_full_waitlist;

  /// No description provided for @classes_status_booked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get classes_status_booked;

  /// No description provided for @classes_status_waitlisted.
  ///
  /// In en, this message translates to:
  /// **'Waitlisted #{position}'**
  String classes_status_waitlisted(int position);

  /// No description provided for @classes_status_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get classes_status_cancelled;

  /// No description provided for @classes_price_aed.
  ///
  /// In en, this message translates to:
  /// **'AED {price}'**
  String classes_price_aed(String price);

  /// No description provided for @classes_today.
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String classes_today(String date);

  /// No description provided for @classes_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow · {date}'**
  String classes_tomorrow(String date);

  /// No description provided for @classes_on_day.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class on {date}} other{{count} classes on {date}}}'**
  String classes_on_day(int count, String date);

  /// No description provided for @classes_day_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class} other{{count} classes}}'**
  String classes_day_count(num count);

  /// No description provided for @classes_day_booked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} booked}}'**
  String classes_day_booked(num count);

  /// No description provided for @classes_legend_booked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get classes_legend_booked;

  /// No description provided for @classes_legend_sports.
  ///
  /// In en, this message translates to:
  /// **'Sports that day'**
  String get classes_legend_sports;

  /// No description provided for @classes_day_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No classes on this day'**
  String get classes_day_empty_title;

  /// No description provided for @classes_month_empty_title.
  ///
  /// In en, this message translates to:
  /// **'No classes this month'**
  String get classes_month_empty_title;

  /// No description provided for @classes_clear_filters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get classes_clear_filters;

  /// No description provided for @classes_load_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load classes'**
  String get classes_load_failed;

  /// No description provided for @classes_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get classes_retry;

  /// No description provided for @classes_hosted_by.
  ///
  /// In en, this message translates to:
  /// **'Hosted by'**
  String get classes_hosted_by;

  /// No description provided for @classes_view_course.
  ///
  /// In en, this message translates to:
  /// **'View course'**
  String get classes_view_course;

  /// No description provided for @classes_duration_min.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String classes_duration_min(int minutes);

  /// No description provided for @classes_venue.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get classes_venue;

  /// No description provided for @classes_open_maps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get classes_open_maps;

  /// No description provided for @classes_per_session.
  ///
  /// In en, this message translates to:
  /// **'per session'**
  String get classes_per_session;

  /// No description provided for @classes_pay_at_venue.
  ///
  /// In en, this message translates to:
  /// **'Pay at venue'**
  String get classes_pay_at_venue;

  /// No description provided for @classes_pay_at_venue_note.
  ///
  /// In en, this message translates to:
  /// **'You pay the coach on arrival. No card needed in the app.'**
  String get classes_pay_at_venue_note;

  /// No description provided for @classes_players.
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get classes_players;

  /// No description provided for @classes_booked_of.
  ///
  /// In en, this message translates to:
  /// **'{booked} of {capacity} booked'**
  String classes_booked_of(int booked, int capacity);

  /// No description provided for @classes_about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get classes_about;

  /// No description provided for @classes_book.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get classes_book;

  /// No description provided for @classes_join_waitlist.
  ///
  /// In en, this message translates to:
  /// **'Join waitlist'**
  String get classes_join_waitlist;

  /// No description provided for @classes_on_waitlist.
  ///
  /// In en, this message translates to:
  /// **'You\'re #{position} on the waitlist'**
  String classes_on_waitlist(int position);

  /// No description provided for @classes_leave_waitlist.
  ///
  /// In en, this message translates to:
  /// **'Leave waitlist'**
  String get classes_leave_waitlist;

  /// No description provided for @classes_booked_title.
  ///
  /// In en, this message translates to:
  /// **'You\'re booked'**
  String get classes_booked_title;

  /// No description provided for @classes_hours_left.
  ///
  /// In en, this message translates to:
  /// **'{hours} h left to leave'**
  String classes_hours_left(int hours);

  /// No description provided for @classes_leave_class.
  ///
  /// In en, this message translates to:
  /// **'Leave class'**
  String get classes_leave_class;

  /// No description provided for @classes_leave_locked_note.
  ///
  /// In en, this message translates to:
  /// **'Less than 12 hours to start. Message the coach if you can\'t make it.'**
  String get classes_leave_locked_note;

  /// No description provided for @classes_leave_locked.
  ///
  /// In en, this message translates to:
  /// **'Leave locked'**
  String get classes_leave_locked;

  /// No description provided for @classes_cancelled_title.
  ///
  /// In en, this message translates to:
  /// **'This class was cancelled'**
  String get classes_cancelled_title;

  /// No description provided for @classes_find_another.
  ///
  /// In en, this message translates to:
  /// **'Find another class'**
  String get classes_find_another;

  /// No description provided for @classes_started.
  ///
  /// In en, this message translates to:
  /// **'This class has started'**
  String get classes_started;

  /// No description provided for @classes_manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get classes_manage;

  /// No description provided for @classes_open_chat.
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get classes_open_chat;

  /// No description provided for @classes_chat_after_booking.
  ///
  /// In en, this message translates to:
  /// **'Book this class to chat with the coach'**
  String get classes_chat_after_booking;

  /// No description provided for @classes_filter_sport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get classes_filter_sport;

  /// No description provided for @classes_filter_day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get classes_filter_day;

  /// No description provided for @classes_show_classes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 class} other{Show {count} classes}}'**
  String classes_show_classes(int count);

  /// No description provided for @classes_show_classes_plain.
  ///
  /// In en, this message translates to:
  /// **'Show classes'**
  String get classes_show_classes_plain;

  /// No description provided for @classes_schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get classes_schedule;

  /// No description provided for @classes_course_or_dropin.
  ///
  /// In en, this message translates to:
  /// **'Course or drop-in'**
  String get classes_course_or_dropin;

  /// No description provided for @classes_course_only.
  ///
  /// In en, this message translates to:
  /// **'Course only'**
  String get classes_course_only;

  /// No description provided for @classes_dropin_only.
  ///
  /// In en, this message translates to:
  /// **'Drop-in only'**
  String get classes_dropin_only;

  /// No description provided for @classes_enrolled_left.
  ///
  /// In en, this message translates to:
  /// **'{enrolled} enrolled · {left} left'**
  String classes_enrolled_left(int enrolled, int left);

  /// No description provided for @classes_full_course.
  ///
  /// In en, this message translates to:
  /// **'Full course'**
  String get classes_full_course;

  /// No description provided for @classes_drop_in.
  ///
  /// In en, this message translates to:
  /// **'Drop-in'**
  String get classes_drop_in;

  /// No description provided for @classes_save_vs_dropin.
  ///
  /// In en, this message translates to:
  /// **'Save AED {amount} vs drop-in'**
  String classes_save_vs_dropin(String amount);

  /// No description provided for @classes_sessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get classes_sessions;

  /// No description provided for @classes_sessions_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String classes_sessions_count(int count);

  /// No description provided for @classes_session_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get classes_session_done;

  /// No description provided for @classes_session_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get classes_session_next;

  /// No description provided for @classes_book_course.
  ///
  /// In en, this message translates to:
  /// **'Book full course'**
  String get classes_book_course;

  /// No description provided for @classes_drop_in_session.
  ///
  /// In en, this message translates to:
  /// **'Drop in to a session'**
  String get classes_drop_in_session;

  /// No description provided for @classes_leave_course.
  ///
  /// In en, this message translates to:
  /// **'Leave course'**
  String get classes_leave_course;

  /// No description provided for @classes_course_booked.
  ///
  /// In en, this message translates to:
  /// **'You\'re enrolled in this course'**
  String get classes_course_booked;

  /// No description provided for @classes_course_cancelled.
  ///
  /// In en, this message translates to:
  /// **'This course was cancelled'**
  String get classes_course_cancelled;

  /// No description provided for @classes_schedule_line.
  ///
  /// In en, this message translates to:
  /// **'{days} · {time} · {minutes} min · {sessions} from {date}'**
  String classes_schedule_line(
    String days,
    String time,
    int minutes,
    String sessions,
    String date,
  );

  /// No description provided for @classes_step_of.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String classes_step_of(int step, int total);

  /// No description provided for @classes_what_running.
  ///
  /// In en, this message translates to:
  /// **'What are you running?'**
  String get classes_what_running;

  /// No description provided for @classes_type_single.
  ///
  /// In en, this message translates to:
  /// **'Single class'**
  String get classes_type_single;

  /// No description provided for @classes_type_single_sub.
  ///
  /// In en, this message translates to:
  /// **'One session at a set date and time.'**
  String get classes_type_single_sub;

  /// No description provided for @classes_type_course_sub.
  ///
  /// In en, this message translates to:
  /// **'A series of sessions on fixed weekdays.'**
  String get classes_type_course_sub;

  /// No description provided for @classes_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get classes_continue;

  /// No description provided for @classes_sport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get classes_sport;

  /// No description provided for @classes_title_label.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get classes_title_label;

  /// No description provided for @classes_title_hint.
  ///
  /// In en, this message translates to:
  /// **'Kids football, ages 10–14'**
  String get classes_title_hint;

  /// No description provided for @classes_level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get classes_level;

  /// No description provided for @classes_optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get classes_optional;

  /// No description provided for @classes_location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get classes_location;

  /// No description provided for @classes_location_pick.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get classes_location_pick;

  /// No description provided for @classes_location_map.
  ///
  /// In en, this message translates to:
  /// **'Choose on map'**
  String get classes_location_map;

  /// No description provided for @classes_description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get classes_description;

  /// No description provided for @classes_date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get classes_date;

  /// No description provided for @classes_weekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get classes_weekdays;

  /// No description provided for @classes_start_time.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get classes_start_time;

  /// No description provided for @classes_duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get classes_duration;

  /// No description provided for @classes_start_date.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get classes_start_date;

  /// No description provided for @classes_session_count.
  ///
  /// In en, this message translates to:
  /// **'Number of sessions'**
  String get classes_session_count;

  /// No description provided for @classes_last_session.
  ///
  /// In en, this message translates to:
  /// **'Last session {date}'**
  String classes_last_session(String date);

  /// No description provided for @classes_capacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get classes_capacity;

  /// No description provided for @classes_booking_mode.
  ///
  /// In en, this message translates to:
  /// **'Booking mode'**
  String get classes_booking_mode;

  /// No description provided for @classes_prices.
  ///
  /// In en, this message translates to:
  /// **'Prices'**
  String get classes_prices;

  /// No description provided for @classes_price.
  ///
  /// In en, this message translates to:
  /// **'Price per session (AED)'**
  String get classes_price;

  /// No description provided for @classes_course_price.
  ///
  /// In en, this message translates to:
  /// **'Course price (AED)'**
  String get classes_course_price;

  /// No description provided for @classes_dropin_price.
  ///
  /// In en, this message translates to:
  /// **'Drop-in price (AED)'**
  String get classes_dropin_price;

  /// No description provided for @classes_pay_note_partner.
  ///
  /// In en, this message translates to:
  /// **'Players pay you at the venue. You mark who paid.'**
  String get classes_pay_note_partner;

  /// No description provided for @classes_review.
  ///
  /// In en, this message translates to:
  /// **'Review & publish'**
  String get classes_review;

  /// No description provided for @classes_review_changes.
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get classes_review_changes;

  /// No description provided for @classes_players_count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 player} other{{count} players}}'**
  String classes_players_count(int count);

  /// No description provided for @classes_edit_class.
  ///
  /// In en, this message translates to:
  /// **'Edit class'**
  String get classes_edit_class;

  /// No description provided for @classes_edit_course.
  ///
  /// In en, this message translates to:
  /// **'Edit course'**
  String get classes_edit_course;

  /// No description provided for @classes_save_changes.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get classes_save_changes;

  /// No description provided for @classes_saved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get classes_saved;

  /// No description provided for @classes_locked.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be changed after publishing'**
  String get classes_locked;

  /// No description provided for @classes_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get classes_edit;

  /// No description provided for @classes_publish_class.
  ///
  /// In en, this message translates to:
  /// **'Publish class'**
  String get classes_publish_class;

  /// No description provided for @classes_publish_course.
  ///
  /// In en, this message translates to:
  /// **'Publish course'**
  String get classes_publish_course;

  /// No description provided for @classes_choose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get classes_choose;

  /// No description provided for @classes_err_sport.
  ///
  /// In en, this message translates to:
  /// **'Choose a sport'**
  String get classes_err_sport;

  /// No description provided for @classes_err_title.
  ///
  /// In en, this message translates to:
  /// **'Title must be 3 to 80 characters'**
  String get classes_err_title;

  /// No description provided for @classes_err_location.
  ///
  /// In en, this message translates to:
  /// **'Choose a location'**
  String get classes_err_location;

  /// No description provided for @classes_err_date.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get classes_err_date;

  /// No description provided for @classes_err_time.
  ///
  /// In en, this message translates to:
  /// **'Choose a start time'**
  String get classes_err_time;

  /// No description provided for @classes_err_weekdays.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one weekday'**
  String get classes_err_weekdays;

  /// No description provided for @classes_err_sessions.
  ///
  /// In en, this message translates to:
  /// **'1 to 104 sessions'**
  String get classes_err_sessions;

  /// No description provided for @classes_err_capacity.
  ///
  /// In en, this message translates to:
  /// **'1 to 500 players'**
  String get classes_err_capacity;

  /// No description provided for @classes_err_price.
  ///
  /// In en, this message translates to:
  /// **'Enter a price'**
  String get classes_err_price;

  /// No description provided for @classes_created.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get classes_created;

  /// No description provided for @classes_manage_class.
  ///
  /// In en, this message translates to:
  /// **'Manage class'**
  String get classes_manage_class;

  /// No description provided for @classes_manage_course.
  ///
  /// In en, this message translates to:
  /// **'Manage course'**
  String get classes_manage_course;

  /// No description provided for @classes_partner_view.
  ///
  /// In en, this message translates to:
  /// **'Partner view'**
  String get classes_partner_view;

  /// No description provided for @classes_stat_booked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get classes_stat_booked;

  /// No description provided for @classes_stat_paid.
  ///
  /// In en, this message translates to:
  /// **'paid'**
  String get classes_stat_paid;

  /// No description provided for @classes_stat_waitlist.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get classes_stat_waitlist;

  /// No description provided for @classes_roster.
  ///
  /// In en, this message translates to:
  /// **'Roster'**
  String get classes_roster;

  /// No description provided for @classes_paid_of.
  ///
  /// In en, this message translates to:
  /// **'{paid} of {booked} paid'**
  String classes_paid_of(int paid, int booked);

  /// No description provided for @classes_paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get classes_paid;

  /// No description provided for @classes_promote.
  ///
  /// In en, this message translates to:
  /// **'Promote'**
  String get classes_promote;

  /// No description provided for @classes_message_group.
  ///
  /// In en, this message translates to:
  /// **'Message group'**
  String get classes_message_group;

  /// No description provided for @classes_cancel_class.
  ///
  /// In en, this message translates to:
  /// **'Cancel class'**
  String get classes_cancel_class;

  /// No description provided for @classes_cancel_course.
  ///
  /// In en, this message translates to:
  /// **'Cancel course'**
  String get classes_cancel_course;

  /// No description provided for @classes_cancel_title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this class?'**
  String get classes_cancel_title;

  /// No description provided for @classes_cancel_course_title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this course?'**
  String get classes_cancel_course_title;

  /// No description provided for @classes_cancel_body.
  ///
  /// In en, this message translates to:
  /// **'{booked} booked players and {waiting} on the waitlist will be notified. This can\'t be undone.'**
  String classes_cancel_body(int booked, int waiting);

  /// No description provided for @classes_cancel_course_body.
  ///
  /// In en, this message translates to:
  /// **'Everyone booked will be notified. This can\'t be undone.'**
  String get classes_cancel_course_body;

  /// No description provided for @classes_cancel_reason.
  ///
  /// In en, this message translates to:
  /// **'Reason (shared with players)'**
  String get classes_cancel_reason;

  /// No description provided for @classes_keep_class.
  ///
  /// In en, this message translates to:
  /// **'Keep class'**
  String get classes_keep_class;

  /// No description provided for @classes_keep_course.
  ///
  /// In en, this message translates to:
  /// **'Keep course'**
  String get classes_keep_course;

  /// No description provided for @classes_sessions_roster.
  ///
  /// In en, this message translates to:
  /// **'Sessions roster'**
  String get classes_sessions_roster;

  /// No description provided for @classes_roster_empty.
  ///
  /// In en, this message translates to:
  /// **'Nobody booked yet'**
  String get classes_roster_empty;

  /// No description provided for @classes_session_label.
  ///
  /// In en, this message translates to:
  /// **'Session {index} · {date}'**
  String classes_session_label(int index, String date);

  /// No description provided for @classes_my.
  ///
  /// In en, this message translates to:
  /// **'My classes'**
  String get classes_my;

  /// No description provided for @classes_hosting.
  ///
  /// In en, this message translates to:
  /// **'Hosting'**
  String get classes_hosting;

  /// No description provided for @classes_booked_tab.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get classes_booked_tab;

  /// No description provided for @classes_upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get classes_upcoming;

  /// No description provided for @classes_past.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get classes_past;

  /// No description provided for @classes_cancelled_by_coach.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by coach'**
  String get classes_cancelled_by_coach;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get games_history;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'Games history'**
  String get games_history_title;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'Organised'**
  String get games_history_organised;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get games_history_played;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your past games'**
  String get games_history_failed;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'per player'**
  String get games_history_per_player;

  /// KAN-1117 Games history (Listings design).
  ///
  /// In en, this message translates to:
  /// **'{joined} of {total} players'**
  String games_history_players(int joined, int total);

  /// No description provided for @classes_history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get classes_history;

  /// No description provided for @classes_history_title.
  ///
  /// In en, this message translates to:
  /// **'Classes history'**
  String get classes_history_title;

  /// No description provided for @classes_history_booked.
  ///
  /// In en, this message translates to:
  /// **'booked'**
  String get classes_history_booked;

  /// No description provided for @classes_mine_hosting.
  ///
  /// In en, this message translates to:
  /// **'Hosting'**
  String get classes_mine_hosting;

  /// No description provided for @classes_mine_booked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get classes_mine_booked;

  /// No description provided for @classes_unit_days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day} other{days}}'**
  String classes_unit_days(int count);

  /// No description provided for @classes_unit_hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{hour} other{hours}}'**
  String classes_unit_hours(int count);

  /// No description provided for @classes_unit_min.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get classes_unit_min;

  /// No description provided for @classes_my_empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get classes_my_empty;

  /// No description provided for @classes_toast_booked.
  ///
  /// In en, this message translates to:
  /// **'Booked! Bring cash or card for the coach.'**
  String get classes_toast_booked;

  /// No description provided for @classes_toast_waitlisted.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist · #{position}'**
  String classes_toast_waitlisted(int position);

  /// No description provided for @classes_toast_left.
  ///
  /// In en, this message translates to:
  /// **'You left'**
  String get classes_toast_left;

  /// No description provided for @classes_leave_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Leave this class?'**
  String get classes_leave_confirm_title;

  /// No description provided for @classes_leave_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'Your spot goes to the next person on the waitlist.'**
  String get classes_leave_confirm_body;

  /// No description provided for @classes_stay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get classes_stay;

  /// No description provided for @classes_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get classes_leave;

  /// No description provided for @classes_toast_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get classes_toast_cancelled;

  /// No description provided for @classes_booked_see_you.
  ///
  /// In en, this message translates to:
  /// **'Booked! See you {day}'**
  String classes_booked_see_you(String day);

  /// No description provided for @classes_booked_body.
  ///
  /// In en, this message translates to:
  /// **'Bring cash or card for the coach. You can leave until {when}.'**
  String classes_booked_body(String when);

  /// No description provided for @classes_booked_body_free.
  ///
  /// In en, this message translates to:
  /// **'You can leave until {when}.'**
  String classes_booked_body_free(String when);

  /// No description provided for @classes_add_to_calendar.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get classes_add_to_calendar;

  /// No description provided for @classes_your_position.
  ///
  /// In en, this message translates to:
  /// **'Your position'**
  String get classes_your_position;

  /// No description provided for @classes_waitlist_title.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waitlist'**
  String get classes_waitlist_title;

  /// No description provided for @classes_waitlist_body.
  ///
  /// In en, this message translates to:
  /// **'We\'ll notify you the moment a spot opens. Nothing to pay until you\'re in.'**
  String get classes_waitlist_body;

  /// No description provided for @classes_waitlist_step_leaves.
  ///
  /// In en, this message translates to:
  /// **'A booked player leaves'**
  String get classes_waitlist_step_leaves;

  /// No description provided for @classes_waitlist_step_notified.
  ///
  /// In en, this message translates to:
  /// **'You get a notification'**
  String get classes_waitlist_step_notified;

  /// No description provided for @classes_waitlist_step_moved.
  ///
  /// In en, this message translates to:
  /// **'You\'re moved in automatically'**
  String get classes_waitlist_step_moved;

  /// No description provided for @classes_got_it.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get classes_got_it;

  /// No description provided for @classes_cancelled_by_partner.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled this class. Nothing to pay.'**
  String classes_cancelled_by_partner(String name);

  /// No description provided for @classes_cancelled_nothing_to_pay.
  ///
  /// In en, this message translates to:
  /// **'This class was cancelled. Nothing to pay.'**
  String get classes_cancelled_nothing_to_pay;

  /// No description provided for @classes_err_generic.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get classes_err_generic;

  /// No description provided for @classes_err_not_authenticated.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue.'**
  String get classes_err_not_authenticated;

  /// No description provided for @classes_err_profile_not_owned.
  ///
  /// In en, this message translates to:
  /// **'This profile isn\'t yours.'**
  String get classes_err_profile_not_owned;

  /// No description provided for @classes_err_not_partner.
  ///
  /// In en, this message translates to:
  /// **'Only partners can create classes.'**
  String get classes_err_not_partner;

  /// No description provided for @classes_err_not_player.
  ///
  /// In en, this message translates to:
  /// **'Your profile can\'t book classes.'**
  String get classes_err_not_player;

  /// No description provided for @classes_err_not_owner.
  ///
  /// In en, this message translates to:
  /// **'Only the partner can do this.'**
  String get classes_err_not_owner;

  /// No description provided for @classes_err_sport_not_active.
  ///
  /// In en, this message translates to:
  /// **'This sport isn\'t available.'**
  String get classes_err_sport_not_active;

  /// No description provided for @classes_err_invalid_level.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid level.'**
  String get classes_err_invalid_level;

  /// No description provided for @classes_err_location_venue_space_or_pin.
  ///
  /// In en, this message translates to:
  /// **'Choose one location.'**
  String get classes_err_location_venue_space_or_pin;

  /// No description provided for @classes_err_venue_space_not_found.
  ///
  /// In en, this message translates to:
  /// **'That venue isn\'t available.'**
  String get classes_err_venue_space_not_found;

  /// No description provided for @classes_err_start_in_past.
  ///
  /// In en, this message translates to:
  /// **'The start must be in the future.'**
  String get classes_err_start_in_past;

  /// No description provided for @classes_err_price_is_on_course.
  ///
  /// In en, this message translates to:
  /// **'The price is set on the course.'**
  String get classes_err_price_is_on_course;

  /// No description provided for @classes_err_reason_too_long.
  ///
  /// In en, this message translates to:
  /// **'The reason is too long (500 characters max).'**
  String get classes_err_reason_too_long;

  /// No description provided for @classes_err_capacity_below_booked.
  ///
  /// In en, this message translates to:
  /// **'Capacity can\'t go below the players already booked.'**
  String get classes_err_capacity_below_booked;

  /// No description provided for @classes_err_cancelled.
  ///
  /// In en, this message translates to:
  /// **'This class was cancelled.'**
  String get classes_err_cancelled;

  /// No description provided for @classes_err_started.
  ///
  /// In en, this message translates to:
  /// **'This class has already started.'**
  String get classes_err_started;

  /// No description provided for @classes_err_own_class.
  ///
  /// In en, this message translates to:
  /// **'You can\'t book your own class.'**
  String get classes_err_own_class;

  /// No description provided for @classes_err_course_only.
  ///
  /// In en, this message translates to:
  /// **'This course is booked as a whole.'**
  String get classes_err_course_only;

  /// No description provided for @classes_err_drop_in_only.
  ///
  /// In en, this message translates to:
  /// **'This course is drop-in only.'**
  String get classes_err_drop_in_only;

  /// No description provided for @classes_err_no_future_sessions.
  ///
  /// In en, this message translates to:
  /// **'No sessions left to book.'**
  String get classes_err_no_future_sessions;

  /// No description provided for @classes_err_too_late_to_leave.
  ///
  /// In en, this message translates to:
  /// **'Less than 12 hours to start: you can\'t leave now.'**
  String get classes_err_too_late_to_leave;

  /// No description provided for @classes_err_not_booked.
  ///
  /// In en, this message translates to:
  /// **'You\'re not booked.'**
  String get classes_err_not_booked;

  /// No description provided for @classes_err_not_on_waitlist.
  ///
  /// In en, this message translates to:
  /// **'They\'re no longer on the waitlist.'**
  String get classes_err_not_on_waitlist;

  /// No description provided for @classes_err_not_found.
  ///
  /// In en, this message translates to:
  /// **'This class isn\'t available.'**
  String get classes_err_not_found;

  /// No description provided for @classes_err_course_not_found.
  ///
  /// In en, this message translates to:
  /// **'This course isn\'t available.'**
  String get classes_err_course_not_found;

  /// No description provided for @classes_err_class_full.
  ///
  /// In en, this message translates to:
  /// **'The class is full.'**
  String get classes_err_class_full;

  /// No description provided for @classes_err_frozen.
  ///
  /// In en, this message translates to:
  /// **'Your account is frozen.'**
  String get classes_err_frozen;

  /// No description provided for @classes_err_banned.
  ///
  /// In en, this message translates to:
  /// **'You can\'t join this partner\'s classes.'**
  String get classes_err_banned;

  /// No description provided for @classes_err_blocked.
  ///
  /// In en, this message translates to:
  /// **'You can\'t book with this partner.'**
  String get classes_err_blocked;

  /// KAN-1153: booking refused, the player is under the minimum age.
  ///
  /// In en, this message translates to:
  /// **'This class is for ages {age} and over.'**
  String classes_err_min_age(int age);

  /// KAN-1153: booking refused, the player is under the minimum age.
  ///
  /// In en, this message translates to:
  /// **'This course is for ages {age} and over.'**
  String classes_err_course_min_age(int age);

  /// No description provided for @classes_err_under_min_age.
  ///
  /// In en, this message translates to:
  /// **'You\'re under the minimum age.'**
  String get classes_err_under_min_age;

  /// No description provided for @classes_status_on_waitlist.
  ///
  /// In en, this message translates to:
  /// **'On the waitlist'**
  String get classes_status_on_waitlist;

  /// No description provided for @classes_legend_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get classes_legend_today;

  /// No description provided for @classes_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get classes_share;

  /// No description provided for @classes_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get classes_undo;

  /// No description provided for @classes_toast_left_named.
  ///
  /// In en, this message translates to:
  /// **'You left {title}'**
  String classes_toast_left_named(String title);

  /// No description provided for @classes_toast_waitlist_added.
  ///
  /// In en, this message translates to:
  /// **'Added to waitlist · you\'re #{position}'**
  String classes_toast_waitlist_added(int position);

  /// No description provided for @classes_toast_class_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Class cancelled · players notified'**
  String get classes_toast_class_cancelled;

  /// No description provided for @classes_price_full_course.
  ///
  /// In en, this message translates to:
  /// **'full course'**
  String get classes_price_full_course;

  /// No description provided for @classes_price_drop_in.
  ///
  /// In en, this message translates to:
  /// **'drop-in'**
  String get classes_price_drop_in;

  /// QA KAN-1090 rework.
  ///
  /// In en, this message translates to:
  /// **'No one is on the waitlist yet.'**
  String get inv_waitlist_empty;

  /// QA KAN-1090 rework.
  ///
  /// In en, this message translates to:
  /// **'User blocked. Their content is now hidden.'**
  String get post_detail_block_done;

  /// QA KAN-1090 rework.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t block this user. Try again.'**
  String get post_detail_block_failed;

  /// QA KAN-1090 rework.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Try again.'**
  String get post_detail_upload_failed;

  /// No description provided for @play_group_city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get play_group_city;

  /// No description provided for @play_city_change.
  ///
  /// In en, this message translates to:
  /// **'Change city'**
  String get play_city_change;

  /// No description provided for @play_sort_lowest_price.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get play_sort_lowest_price;

  /// No description provided for @play_empty_all_title.
  ///
  /// In en, this message translates to:
  /// **'No games or meetups available'**
  String get play_empty_all_title;

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'No {sport} games yet'**
  String play_empty_games_title(String sport);

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'Be the first: create a {sport} game and players nearby will see it.'**
  String play_empty_games_text(String sport);

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'No {sport} meetups yet'**
  String play_empty_meetups_title(String sport);

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'Be the first: create a {sport} meetup and people nearby will see it.'**
  String play_empty_meetups_text(String sport);

  /// No description provided for @play_empty_swim_text.
  ///
  /// In en, this message translates to:
  /// **'Be the first: create a swimming meetup and swimmers nearby will see it.'**
  String get play_empty_swim_text;

  /// No description provided for @play_badge_team_game.
  ///
  /// In en, this message translates to:
  /// **'Team game'**
  String get play_badge_team_game;

  /// No description provided for @play_badge_meetup.
  ///
  /// In en, this message translates to:
  /// **'Meetup'**
  String get play_badge_meetup;

  /// No description provided for @play_filtered_all_title.
  ///
  /// In en, this message translates to:
  /// **'No games or meetups with these filters'**
  String get play_filtered_all_title;

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'No {sport} games with these filters'**
  String play_filtered_games_title(String sport);

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'No {sport} meetups with these filters'**
  String play_filtered_meetups_title(String sport);

  /// No description provided for @play_filtered_games_text.
  ///
  /// In en, this message translates to:
  /// **'Try changing the filters, or create a game yourself.'**
  String get play_filtered_games_text;

  /// No description provided for @play_filtered_text.
  ///
  /// In en, this message translates to:
  /// **'Try changing the filters, or create one yourself.'**
  String get play_filtered_text;

  /// No description provided for @play_clear_filters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get play_clear_filters;

  /// No description provided for @play_tips_title.
  ///
  /// In en, this message translates to:
  /// **'While you wait, get ready to play'**
  String get play_tips_title;

  /// KAN-1092 Play listing.
  ///
  /// In en, this message translates to:
  /// **'Tip {index} of {count}'**
  String play_tips_page(String index, String count);

  /// No description provided for @play_tip_level_title.
  ///
  /// In en, this message translates to:
  /// **'Find your level'**
  String get play_tip_level_title;

  /// No description provided for @play_tip_level_text.
  ///
  /// In en, this message translates to:
  /// **'Pick games and meetups that match your level. It is more fun for everyone.'**
  String get play_tip_level_text;

  /// No description provided for @play_tip_bring_title.
  ///
  /// In en, this message translates to:
  /// **'What to bring'**
  String get play_tip_bring_title;

  /// No description provided for @play_tip_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Water, the right shoes and a towel cover most sports.'**
  String get play_tip_bring_text;

  /// No description provided for @play_tip_warmup_title.
  ///
  /// In en, this message translates to:
  /// **'Warm up'**
  String get play_tip_warmup_title;

  /// No description provided for @play_tip_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes of light movement before you start helps avoid injuries.'**
  String get play_tip_warmup_text;

  /// No description provided for @play_tip_start_title.
  ///
  /// In en, this message translates to:
  /// **'Start something'**
  String get play_tip_start_title;

  /// No description provided for @play_tip_start_text.
  ///
  /// In en, this message translates to:
  /// **'Nobody has posted here yet. Create one and people will join.'**
  String get play_tip_start_text;

  /// No description provided for @play_tip_first_title.
  ///
  /// In en, this message translates to:
  /// **'First time with new people'**
  String get play_tip_first_title;

  /// No description provided for @play_tip_first_text.
  ///
  /// In en, this message translates to:
  /// **'Arrive 10 minutes early, be honest about your level, and tell them early if you can\'t come.'**
  String get play_tip_first_text;

  /// No description provided for @play_tip_mistake_title.
  ///
  /// In en, this message translates to:
  /// **'Common beginner mistake'**
  String get play_tip_mistake_title;

  /// No description provided for @play_tip_padel_rules_title.
  ///
  /// In en, this message translates to:
  /// **'Rules in a minute'**
  String get play_tip_padel_rules_title;

  /// No description provided for @play_tip_padel_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Two against two, scored like tennis. The ball must bounce on your floor first; after that it can hit the glass and stay in play.'**
  String get play_tip_padel_rules_text;

  /// No description provided for @play_tip_padel_bring_text.
  ///
  /// In en, this message translates to:
  /// **'A racket, shoes with good grip and water. No racket? Ask the venue, many rent them.'**
  String get play_tip_padel_bring_text;

  /// No description provided for @play_tip_padel_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: a light jog, loosen your shoulders and wrists, then a few easy shots.'**
  String get play_tip_padel_warmup_text;

  /// No description provided for @play_tip_padel_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Hitting everything hard. Padel rewards position and patience.'**
  String get play_tip_padel_mistake_text;

  /// No description provided for @play_tip_swim_rules_title.
  ///
  /// In en, this message translates to:
  /// **'Pool rules'**
  String get play_tip_swim_rules_title;

  /// No description provided for @play_tip_swim_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Shower before you swim, wear a cap, and keep to the pace of your lane.'**
  String get play_tip_swim_rules_text;

  /// No description provided for @play_tip_swim_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Goggles, a cap, a towel and flip-flops.'**
  String get play_tip_swim_bring_text;

  /// No description provided for @play_tip_swim_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'A few minutes of arm circles, then some easy lengths before you push.'**
  String get play_tip_swim_warmup_text;

  /// No description provided for @play_tip_swim_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Holding your breath. Breathe out under water and in above it.'**
  String get play_tip_swim_mistake_text;

  /// No description provided for @play_tip_football_rules_text.
  ///
  /// In en, this message translates to:
  /// **'No hands, except the goalkeeper inside their own area. Small-sided games often skip offside, so agree on the rules before you start.'**
  String get play_tip_football_rules_text;

  /// No description provided for @play_tip_football_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Boots or trainers that suit the pitch, shin pads and water. A light and a dark shirt make it easy to split the teams.'**
  String get play_tip_football_bring_text;

  /// No description provided for @play_tip_football_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: a light jog, a few leg swings, then some short passes.'**
  String get play_tip_football_warmup_text;

  /// No description provided for @play_tip_football_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Everyone chasing the ball. Spread out, find space and pass early.'**
  String get play_tip_football_mistake_text;

  /// No description provided for @play_tip_basketball_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Bounce the ball while you move. Once you hold it, pass or shoot; you can\'t dribble again. Shots from behind the arc are worth more.'**
  String get play_tip_basketball_rules_text;

  /// No description provided for @play_tip_basketball_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Shoes with good grip, comfortable shorts, water and a small towel.'**
  String get play_tip_basketball_bring_text;

  /// No description provided for @play_tip_basketball_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: jog the court, a few side steps, then easy shots from close in.'**
  String get play_tip_basketball_warmup_text;

  /// No description provided for @play_tip_basketball_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Dribbling with your eyes on the ball. Look up, and pass when someone is free.'**
  String get play_tip_basketball_mistake_text;

  /// No description provided for @play_tip_volleyball_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Usually six against six, with up to three touches before the ball goes back over the net. No catching, and no hitting it twice in a row.'**
  String get play_tip_volleyball_rules_text;

  /// No description provided for @play_tip_volleyball_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Shoes with good grip, knee pads if you have them, and water. Playing on sand? Leave the shoes.'**
  String get play_tip_volleyball_bring_text;

  /// No description provided for @play_tip_volleyball_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: a light jog, arm circles and a few small jumps, then easy passes in pairs.'**
  String get play_tip_volleyball_warmup_text;

  /// No description provided for @play_tip_volleyball_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Swinging your arms at a low ball. Keep them straight and still, and let your legs lift it.'**
  String get play_tip_volleyball_mistake_text;

  /// No description provided for @play_tip_cricket_rules_text.
  ///
  /// In en, this message translates to:
  /// **'One team bats for runs while the other bowls and fields, then you swap. The team with more runs wins.'**
  String get play_tip_cricket_rules_text;

  /// No description provided for @play_tip_cricket_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Shoes with good grip, a cap and plenty of water. Playing with a hard ball? You need pads, gloves and a helmet.'**
  String get play_tip_cricket_bring_text;

  /// No description provided for @play_tip_cricket_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: a light jog, loosen your shoulders, then a few easy throws and catches.'**
  String get play_tip_cricket_warmup_text;

  /// No description provided for @play_tip_cricket_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Trying to smash every ball. Watch it all the way onto the bat and take the easy runs.'**
  String get play_tip_cricket_mistake_text;

  /// No description provided for @play_tip_tennis_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Serve diagonally. The ball can bounce once on your side before you hit it back. Points go 15, 30, 40, then game.'**
  String get play_tip_tennis_rules_text;

  /// No description provided for @play_tip_tennis_bring_text.
  ///
  /// In en, this message translates to:
  /// **'A racket, tennis shoes, a few balls and water. Playing outdoors? Add a cap.'**
  String get play_tip_tennis_bring_text;

  /// No description provided for @play_tip_tennis_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: a light jog, side steps and arm circles, then easy shots close to the net.'**
  String get play_tip_tennis_warmup_text;

  /// No description provided for @play_tip_tennis_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Going for the winning shot too soon. Keep the ball in play and wait for your chance.'**
  String get play_tip_tennis_mistake_text;

  /// No description provided for @play_tip_badminton_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Land the shuttle on the other side before it lands on yours. Every rally is worth a point, whoever served.'**
  String get play_tip_badminton_rules_text;

  /// No description provided for @play_tip_badminton_bring_text.
  ///
  /// In en, this message translates to:
  /// **'A racket, indoor shoes that don\'t mark the floor, a few shuttles and water.'**
  String get play_tip_badminton_bring_text;

  /// No description provided for @play_tip_badminton_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: quick light steps, loosen your wrists and shoulders, then some easy high shots.'**
  String get play_tip_badminton_warmup_text;

  /// No description provided for @play_tip_badminton_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Hitting with your whole arm. Hold the racket loosely and let your forearm do the work.'**
  String get play_tip_badminton_mistake_text;

  /// No description provided for @play_tip_running_rules_title.
  ///
  /// In en, this message translates to:
  /// **'Running etiquette'**
  String get play_tip_running_rules_title;

  /// No description provided for @play_tip_running_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Keep to the path. If there isn\'t one, run facing the traffic. Go two across at most, so others can pass.'**
  String get play_tip_running_rules_text;

  /// No description provided for @play_tip_running_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Running shoes you have already worn in, light clothes and water. Running after dark? Wear something reflective.'**
  String get play_tip_running_bring_text;

  /// No description provided for @play_tip_running_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes: walk briskly, add a few leg swings, then ease into a slow jog.'**
  String get play_tip_running_warmup_text;

  /// No description provided for @play_tip_running_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Starting too fast. If you can\'t chat while you run, slow down.'**
  String get play_tip_running_mistake_text;

  /// No description provided for @play_tip_cycling_rules_title.
  ///
  /// In en, this message translates to:
  /// **'Riding etiquette'**
  String get play_tip_cycling_rules_title;

  /// No description provided for @play_tip_cycling_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Wear a helmet, ride with the traffic and hold a steady line. Point out holes, and call out before you stop.'**
  String get play_tip_cycling_rules_text;

  /// No description provided for @play_tip_cycling_bring_text.
  ///
  /// In en, this message translates to:
  /// **'A helmet, water, a spare tube and a small pump. Add front and back lights if it might get dark.'**
  String get play_tip_cycling_bring_text;

  /// No description provided for @play_tip_cycling_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Check your brakes and tyres, then ride the first ten minutes in an easy gear.'**
  String get play_tip_cycling_warmup_text;

  /// No description provided for @play_tip_cycling_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Pushing a heavy gear. Shift down and pedal lighter and quicker, especially before a climb.'**
  String get play_tip_cycling_mistake_text;

  /// No description provided for @play_tip_gym_rules_title.
  ///
  /// In en, this message translates to:
  /// **'Gym etiquette'**
  String get play_tip_gym_rules_title;

  /// No description provided for @play_tip_gym_rules_text.
  ///
  /// In en, this message translates to:
  /// **'Wipe the equipment when you finish, put the weights back, and share the machine between your sets.'**
  String get play_tip_gym_rules_text;

  /// No description provided for @play_tip_gym_bring_text.
  ///
  /// In en, this message translates to:
  /// **'Closed training shoes, a towel, water and clothes you can move in.'**
  String get play_tip_gym_bring_text;

  /// No description provided for @play_tip_gym_warmup_text.
  ///
  /// In en, this message translates to:
  /// **'Five minutes on a bike or treadmill, then a light set before you add weight.'**
  String get play_tip_gym_warmup_text;

  /// No description provided for @play_tip_gym_mistake_text.
  ///
  /// In en, this message translates to:
  /// **'Lifting too heavy too soon. Get the movement right first, then add weight little by little.'**
  String get play_tip_gym_mistake_text;

  /// No description provided for @play_join_game_or_meetup.
  ///
  /// In en, this message translates to:
  /// **'Join a game or meetup'**
  String get play_join_game_or_meetup;

  /// KAN-1103 shared Play and Classes empty state.
  ///
  /// In en, this message translates to:
  /// **'Join a {sport} game'**
  String play_join_sport_game(String sport);

  /// KAN-1103 shared Play and Classes empty state.
  ///
  /// In en, this message translates to:
  /// **'Join a {sport} meetup'**
  String play_join_sport_meetup(String sport);

  /// No description provided for @classes_none_badge.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get classes_none_badge;

  /// KAN-1103 shared Play and Classes empty state.
  ///
  /// In en, this message translates to:
  /// **'No {sport} classes yet'**
  String classes_none_sport_title(String sport);

  /// No description provided for @classes_none_sport_text.
  ///
  /// In en, this message translates to:
  /// **'Classes show up here as soon as a coach posts one.'**
  String get classes_none_sport_text;

  /// No description provided for @classes_none_all_title.
  ///
  /// In en, this message translates to:
  /// **'No classes available'**
  String get classes_none_all_title;

  /// No description provided for @classes_tip_start_text.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have to wait for a class. Create a game and people will join.'**
  String get classes_tip_start_text;

  /// No description provided for @classes_filtered_all_title.
  ///
  /// In en, this message translates to:
  /// **'No classes with these filters'**
  String get classes_filtered_all_title;

  /// KAN-1103 shared Play and Classes empty state.
  ///
  /// In en, this message translates to:
  /// **'No {sport} classes with these filters'**
  String classes_filtered_sport_title(String sport);

  /// No description provided for @classes_filtered_text.
  ///
  /// In en, this message translates to:
  /// **'Try changing the filters, or clear them to see every class.'**
  String get classes_filtered_text;

  /// KAN-1092 Play empty state: opens Step 0.
  ///
  /// In en, this message translates to:
  /// **'Create game or meetup'**
  String get play_create_game_or_meetup;

  /// KAN-1092 Play empty sport tab.
  ///
  /// In en, this message translates to:
  /// **'Create a {sport} game'**
  String play_create_sport_game(String sport);

  /// KAN-1092 Play empty sport tab.
  ///
  /// In en, this message translates to:
  /// **'Create a {sport} meetup'**
  String play_create_sport_meetup(String sport);

  /// KAN-1092 Screen-reader label of a filter chip's remove button.
  ///
  /// In en, this message translates to:
  /// **'Remove {filter}'**
  String play_remove_filter(String filter);

  /// No description provided for @city_dubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get city_dubai;

  /// No description provided for @city_abu_dhabi.
  ///
  /// In en, this message translates to:
  /// **'Abu Dhabi'**
  String get city_abu_dhabi;

  /// No description provided for @city_sharjah.
  ///
  /// In en, this message translates to:
  /// **'Sharjah'**
  String get city_sharjah;

  /// No description provided for @city_ajman.
  ///
  /// In en, this message translates to:
  /// **'Ajman'**
  String get city_ajman;

  /// No description provided for @city_ras_al_khaimah.
  ///
  /// In en, this message translates to:
  /// **'Ras Al Khaimah'**
  String get city_ras_al_khaimah;

  /// No description provided for @city_fujairah.
  ///
  /// In en, this message translates to:
  /// **'Fujairah'**
  String get city_fujairah;

  /// No description provided for @city_umm_al_quwain.
  ///
  /// In en, this message translates to:
  /// **'Umm Al Quwain'**
  String get city_umm_al_quwain;

  /// No description provided for @calendar_previous_month.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendar_previous_month;

  /// No description provided for @calendar_next_month.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendar_next_month;

  /// No description provided for @page_dots_label.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String page_dots_label(String page, String count);

  /// No description provided for @classes_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get classes_close;

  /// No description provided for @classes_price_short.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get classes_price_short;

  /// No description provided for @classes_course_price_short.
  ///
  /// In en, this message translates to:
  /// **'Course price'**
  String get classes_course_price_short;

  /// No description provided for @classes_dropin_price_short.
  ///
  /// In en, this message translates to:
  /// **'Drop-in price'**
  String get classes_dropin_price_short;

  /// No description provided for @classes_decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get classes_decrease;

  /// No description provided for @classes_increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get classes_increase;

  /// No description provided for @classes_loc_venue.
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get classes_loc_venue;

  /// No description provided for @classes_loc_pin.
  ///
  /// In en, this message translates to:
  /// **'Drop a pin'**
  String get classes_loc_pin;

  /// No description provided for @classes_weekday_letters.
  ///
  /// In en, this message translates to:
  /// **'Mon,Tue,Wed,Thu,Fri,Sat,Sun'**
  String get classes_weekday_letters;

  /// No description provided for @classes_paid_ratio.
  ///
  /// In en, this message translates to:
  /// **'{paid}/{booked} paid'**
  String classes_paid_ratio(int paid, int booked);

  /// No description provided for @classes_waitlist_when_full.
  ///
  /// In en, this message translates to:
  /// **'Waitlist when full'**
  String get classes_waitlist_when_full;

  /// No description provided for @notif_t_class_joined.
  ///
  /// In en, this message translates to:
  /// **'New booking'**
  String get notif_t_class_joined;

  /// No description provided for @notif_t_class_full.
  ///
  /// In en, this message translates to:
  /// **'Class is full'**
  String get notif_t_class_full;

  /// No description provided for @notif_t_class_waitlist_moved.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get notif_t_class_waitlist_moved;

  /// No description provided for @notif_t_class_payments_pending.
  ///
  /// In en, this message translates to:
  /// **'Mark payments'**
  String get notif_t_class_payments_pending;

  /// No description provided for @notif_t_class_left.
  ///
  /// In en, this message translates to:
  /// **'{actor} left {title}'**
  String notif_t_class_left(String actor, String title);

  /// No description provided for @notif_t_class_booked.
  ///
  /// In en, this message translates to:
  /// **'You\'re booked for {title}'**
  String notif_t_class_booked(String title);

  /// No description provided for @notif_t_class_waitlist_promoted.
  ///
  /// In en, this message translates to:
  /// **'You got a place in {title}'**
  String notif_t_class_waitlist_promoted(String title);

  /// No description provided for @notif_t_class_cancelled.
  ///
  /// In en, this message translates to:
  /// **'{title} was cancelled'**
  String notif_t_class_cancelled(String title);

  /// No description provided for @notif_t_class_reminder.
  ///
  /// In en, this message translates to:
  /// **'{title} starts {when}'**
  String notif_t_class_reminder(String title, String when);

  /// No description provided for @notif_b_class_joined.
  ///
  /// In en, this message translates to:
  /// **'{actor} booked {title} · {booked}/{capacity}'**
  String notif_b_class_joined(
    String actor,
    String title,
    String booked,
    String capacity,
  );

  /// No description provided for @notif_b_class_full.
  ///
  /// In en, this message translates to:
  /// **'{title} is full. {n} on the waitlist.'**
  String notif_b_class_full(String title, int n);

  /// No description provided for @notif_b_class_waitlist_moved.
  ///
  /// In en, this message translates to:
  /// **'{actor} left · {moved} moved in from waitlist'**
  String notif_b_class_waitlist_moved(String actor, String moved);

  /// No description provided for @notif_b_class_payments_pending.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Session ended · 1 player not marked paid} other{Session ended · {n} players not marked paid}}'**
  String notif_b_class_payments_pending(int n);

  /// No description provided for @notif_b_class_left.
  ///
  /// In en, this message translates to:
  /// **'A place is open in your class.'**
  String get notif_b_class_left;

  /// No description provided for @notif_b_class_booked.
  ///
  /// In en, this message translates to:
  /// **'See the time and place. Payment is arranged with the partner.'**
  String get notif_b_class_booked;

  /// No description provided for @notif_b_class_booked_free.
  ///
  /// In en, this message translates to:
  /// **'See the time and place.'**
  String get notif_b_class_booked_free;

  /// No description provided for @notif_b_class_waitlist_promoted.
  ///
  /// In en, this message translates to:
  /// **'A place opened and it\'s yours. Can\'t make it? Leave up to 12 hours before it starts.'**
  String get notif_b_class_waitlist_promoted;

  /// No description provided for @notif_t_class_rescheduled.
  ///
  /// In en, this message translates to:
  /// **'{title} has a new time'**
  String notif_t_class_rescheduled(String title);

  /// No description provided for @notif_b_class_reminder.
  ///
  /// In en, this message translates to:
  /// **'Get ready and check the time and place.'**
  String get notif_b_class_reminder;

  /// No description provided for @notif_b_class_rescheduled.
  ///
  /// In en, this message translates to:
  /// **'New time: {when} (was {oldWhen}). {leaveLine}'**
  String notif_b_class_rescheduled(
    String when,
    String oldWhen,
    String leaveLine,
  );

  /// KAN-1098 Activities filter chip.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get activities_filter_booking;

  /// KAN-1098 Activities filter chip.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get activities_filter_payment;

  /// KAN-1098 tab label.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get tab_tracker;

  /// KAN-1098 tab label.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get tab_history;

  /// KAN-1098 tab label.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get tab_bookmarks;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Create class or course'**
  String get class_create_step0_label;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Choose sport'**
  String get class_create_choose_sport;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Swipe to change sport'**
  String get class_create_swipe_hint;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Continue · {sport}'**
  String class_create_continue_sport(String sport);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Next: type'**
  String get class_create_next_type;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Choose type'**
  String get class_create_choose_type;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Single class'**
  String get class_create_single_title;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'One session at a set date and time.'**
  String get class_create_single_line;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get class_create_course_title;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'A series of sessions on fixed weekdays.'**
  String get class_create_course_line;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Next: place and level'**
  String get class_create_next_place;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} class'**
  String class_create_label_class(String sport);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} course'**
  String class_create_label_course(String sport);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Place and level'**
  String get class_create_place_level;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get class_create_place;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Venue'**
  String get class_create_venue;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Pick from the list'**
  String get class_create_venue_line;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Drop a pin'**
  String get class_create_pin;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Anywhere on the map'**
  String get class_create_pin_line;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Selected venue'**
  String get class_create_venue_selected;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get class_create_change;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Move the map to adjust'**
  String get class_create_pin_adjust;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get class_create_level;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get class_create_optional;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Next: schedule'**
  String get class_create_next_schedule;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get class_create_schedule;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get class_create_date;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get class_create_start_date;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get class_create_start_time;

  /// KAN-1123: the link beside Start time that opens the time picker.
  ///
  /// In en, this message translates to:
  /// **'Other time'**
  String get class_create_other_time;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get class_create_duration;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Repeats on'**
  String get class_create_repeats_on;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get class_create_sessions;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}'**
  String class_create_pair(String first, String second);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **', '**
  String get class_create_list_sep;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{rest} and {last}'**
  String class_create_list_last(String rest, String last);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String class_create_range(String from, String to);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String class_create_sessions_count(int count);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'One session, {minutes} min'**
  String class_create_one_session(int minutes);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get class_create_wd_1;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get class_create_wd_2;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get class_create_wd_3;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get class_create_wd_4;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get class_create_wd_5;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get class_create_wd_6;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get class_create_wd_7;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Mondays'**
  String get class_create_days_1;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Tuesdays'**
  String get class_create_days_2;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Wednesdays'**
  String get class_create_days_3;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Thursdays'**
  String get class_create_days_4;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Fridays'**
  String get class_create_days_5;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Saturdays'**
  String get class_create_days_6;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Sundays'**
  String get class_create_days_7;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get class_create_fewer;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get class_create_more;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Next: spots and price'**
  String get class_create_next_price;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Spots and price'**
  String get class_create_spots_price;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Players'**
  String get class_create_players;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Waitlist when full'**
  String get class_create_waitlist;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'How players book'**
  String get class_create_how_book;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'The full course or a single session'**
  String get class_create_mode_both_line;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The 1 session} other{All {count} sessions together}}'**
  String class_create_mode_course_line(int count);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'One session at a time'**
  String get class_create_mode_dropin_line;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Price per player'**
  String get class_create_price_per_player;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Enter your price'**
  String get class_create_enter_price;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'AED'**
  String get class_create_currency;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Paid at the venue'**
  String get class_create_paid_at_venue;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Full course'**
  String get class_create_full_course;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'One session'**
  String get class_create_one_session_label;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'AED {price} ÷ {sessions}'**
  String class_create_session_split(String price, String sessions);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'From the course price'**
  String get class_create_session_from_course;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Was AED {price}.'**
  String class_create_session_was(String price);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get class_create_reset;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Enter a price to continue'**
  String get class_create_enter_price_continue;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Next: name and description'**
  String get class_create_next_name;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Name and description'**
  String get class_create_name_desc;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Suggested from your details'**
  String get class_create_suggested;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Suggest another'**
  String get class_create_suggest_another;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get class_create_name;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get class_create_description;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Add if you like'**
  String get class_create_add_if;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Minimum age'**
  String get class_create_min_age;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'What to bring'**
  String get class_create_what_to_bring;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Coach bio'**
  String get class_create_coach_bio;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Next: review'**
  String get class_create_next_review;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get class_create_review;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Publish class'**
  String get class_create_publish_class;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Publish course'**
  String get class_create_publish_course;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get class_create_booking;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get class_create_price;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Up to {count}, waitlist on'**
  String class_create_up_to_waitlist(int count);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Up to {count}, no waitlist'**
  String class_create_up_to(int count);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'AED {price} per player'**
  String class_create_price_player_value(String price);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'AED {price} course'**
  String class_create_price_course_value(String price);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'AED {price} session'**
  String class_create_price_session_value(String price);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'for beginners'**
  String get class_create_lvl_beginner;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'for intermediate players'**
  String get class_create_lvl_intermediate;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'for advanced players'**
  String get class_create_lvl_advanced;

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} class {level}'**
  String class_create_name_level_class(String sport, String level);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} course {level}'**
  String class_create_name_level_course(String sport, String level);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} class at {place}'**
  String class_create_name_at_class(String sport, String place);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} course at {place}'**
  String class_create_name_at_course(String sport, String place);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} class with {host}'**
  String class_create_name_with_class(String sport, String host);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sport} course with {host}'**
  String class_create_name_with_course(String sport, String host);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'One {minutes}-minute {sport} class{level} at {place}. {day} at {time}, up to {players}.'**
  String class_create_desc_class(
    int minutes,
    String sport,
    String level,
    String place,
    String day,
    String time,
    String players,
  );

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 {sport} session} other{{count} {sport} sessions}}'**
  String class_create_desc_sessions(int count, String sport);

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'{sessions}{level} at {place}. {days} at {time}, from {range}, up to {players}.'**
  String class_create_desc_course(
    String sessions,
    String level,
    String place,
    String days,
    String time,
    String range,
    String players,
  );

  /// KAN-1093 class and course creation flow (Creation design).
  ///
  /// In en, this message translates to:
  /// **'Add {field}'**
  String class_create_detail_hint(String field);

  /// KAN-1100 profile games sections (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Games you joined and games you organise'**
  String get profile_upcoming_note_own;

  /// KAN-1100 profile games sections (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get profile_calendar;

  /// KAN-1100 profile games sections (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks, {when}'**
  String profile_when_biweekly(String when);

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'{sport} games & meetups'**
  String profile_stat_sport_games_meetups(String sport);

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get profile_attention_title;

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Only you can see this'**
  String get profile_attention_note;

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'{day} {sport}'**
  String profile_attention_game(String day, String sport);

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'{game} is {count, plural, =1{one player} =2{two players} other{{count} players}} short'**
  String profile_attention_short(int count, String game);

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Invite people you have played with'**
  String get profile_attention_invite;

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'Needs players'**
  String get profile_attention_tag;

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String profile_attention_days(int count);

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String profile_attention_hours(int count);

  /// KAN-1101 Contributor profile (Profiles.dc.html contributor frames).
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get profile_attention_left;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Partners'**
  String get profile_stat_partners;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Your first post shows up here.'**
  String get profile_empty_posts_sub;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Replies to other players show up here.'**
  String get profile_empty_replies_sub;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Posts you like show up here.'**
  String get profile_empty_liked_sub;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Share a post to your followers and it lands here.'**
  String get profile_empty_reposts_sub;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Follows, joins and game updates appear here.'**
  String get profile_empty_activity_sub;

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Followed by {a}'**
  String profile_mutual_one(String a);

  /// KAN-1113 Contributor profile (Profiles.dc.html).
  ///
  /// In en, this message translates to:
  /// **'Followed by {a} and {b}'**
  String profile_mutual_two(String a, String b);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Follower} other{Followers}}'**
  String profile_partner_followers(int count);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profile_partner_following;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Post} other{Posts}}'**
  String profile_partner_posts(int count);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get profile_partner_tab_posts;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get profile_partner_tab_replies;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get profile_partner_tab_liked;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Reposts'**
  String get profile_partner_tab_reposts;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get profile_partner_no_posts;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Your first post shows up here.'**
  String get profile_partner_no_posts_sub;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Sports they play'**
  String get profile_partner_sports_he_plays;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Follows — news and results, no stats'**
  String get profile_partner_follows_note;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get profile_partner_message;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Followed by {a}, {b} and {count, plural, one{{count} other you know} other{{count} others you know}}'**
  String profile_partner_mutual_many(String a, String b, int count);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Venues I manage'**
  String get profile_partner_venues_own;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Venues managed'**
  String get profile_partner_venues_visitor;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Add venue'**
  String get profile_partner_add_venue;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Classes & courses'**
  String get profile_partner_classes;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} class} other{{count} classes}}'**
  String profile_partner_class_count(int count);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} course} other{{count} courses}}'**
  String profile_partner_course_count(int count);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'People booked'**
  String get profile_partner_people_booked;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Games organised'**
  String get profile_partner_games_own;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Games organised'**
  String get profile_partner_games_visitor;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Your classes, courses and games'**
  String get profile_partner_upcoming_note;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Classes I created'**
  String get profile_partner_classes_created;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Classes and courses'**
  String get profile_partner_classes_created_note;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Create class'**
  String get profile_partner_create_class;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Games I organise'**
  String get profile_partner_games_organise;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Recurring and one-off'**
  String get profile_partner_games_note;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Hosting'**
  String get profile_partner_hosting_own;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Hosting'**
  String get profile_partner_hosting_visitor;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Organising'**
  String get profile_partner_organising_own;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Organising'**
  String get profile_partner_organising_visitor;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get profile_partner_open;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get profile_partner_full;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get profile_partner_ended;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get profile_partner_course;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'booked'**
  String get profile_partner_booked;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'filled'**
  String get profile_partner_filled;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'rating'**
  String get profile_partner_rating;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get profile_partner_unrated;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get profile_partner_in_review;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Create your first class or add your venue.'**
  String get profile_partner_empty;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the profile'**
  String get profile_partner_load_failed;

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'Weekly, {days} {time}'**
  String profile_partner_weekly(String days, String time);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day}, {time}'**
  String profile_partner_on_date(String weekday, String day, String time);

  /// KAN-1115 Partner profile (Profiles.dc.html, partner frames).
  ///
  /// In en, this message translates to:
  /// **'{day, select, d1{Mon} d2{Tue} d3{Wed} d4{Thu} d5{Fri} d6{Sat} other{Sun}}'**
  String profile_partner_weekday(String day);

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get history_upcoming;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get history_completed;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get history_cancelled;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get history_clear_filter;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Full} =1{1 spot left} other{{count} spots left}}'**
  String history_spots_left(int count);

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'All games'**
  String get games_history_all;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get games_history_missed;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get games_history_tag_missed;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Games I organised'**
  String get games_history_list_organised;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Games I played'**
  String get games_history_list_played;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Upcoming games'**
  String get games_history_list_upcoming;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Games I missed'**
  String get games_history_list_missed;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Completed games'**
  String get games_history_list_completed;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Cancelled games'**
  String get games_history_list_cancelled;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'No games yet'**
  String get games_history_none;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Find a game'**
  String get games_history_find;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Create game'**
  String get games_history_create;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get classes_history_all;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get classes_history_paid;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Not paid'**
  String get classes_history_not_paid;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Everyone paid'**
  String get classes_history_everyone_paid;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Payment missing'**
  String get classes_history_payment_missing;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Upcoming classes'**
  String get classes_history_list_upcoming;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Completed classes'**
  String get classes_history_list_completed;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Paid classes'**
  String get classes_history_list_paid;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Classes not paid'**
  String get classes_history_list_not_paid;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Cancelled classes'**
  String get classes_history_list_cancelled;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String classes_history_sessions(int count);

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'AED {amount}'**
  String classes_history_price(String amount);

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'No classes yet'**
  String get classes_history_none;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Browse classes'**
  String get classes_history_browse;

  /// KAN-1119 history (Listings, Classes & Courses designs).
  ///
  /// In en, this message translates to:
  /// **'Create class'**
  String get classes_history_create;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get profile_stat_played_visitor;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Organised'**
  String get profile_stat_organised_visitor;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Minutes played'**
  String get profile_stat_minutes_contributor;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get profile_tag_playing_visitor;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Organising · Playing'**
  String get profile_tag_organising_playing_visitor;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String profile_sport_level(String level);

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'{tier, select, challenger{Challenger} rookie{Rookie} bronze{Bronze} silver{Silver} gold{Gold} elite{Elite} other{{name}}}'**
  String profile_sport_tier(String tier, String name);

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'Only games and meetups where attendance was confirmed. A no-show counts after its 48h review window closes. Cancelled activities and ones that didn\'t happen don\'t count.'**
  String get showup_rate_counted;

  /// KAN-1119 profile boxes, sheets and lists; calendar empty states.
  ///
  /// In en, this message translates to:
  /// **'See next class'**
  String get classes_see_next;

  /// KAN-1131 wide window: the pane beside the list while nothing is open.
  ///
  /// In en, this message translates to:
  /// **'No conversation open'**
  String get messaging_none_open_title;

  /// KAN-1131 wide window: the pane beside the list while nothing is open.
  ///
  /// In en, this message translates to:
  /// **'Choose one from the list and it opens here.'**
  String get messaging_none_open_text;

  /// KAN-1131 wide window: the pane beside the list while nothing is open.
  ///
  /// In en, this message translates to:
  /// **'Nothing open yet'**
  String get settings_none_open_title;

  /// KAN-1131 wide window: the pane beside the list while nothing is open.
  ///
  /// In en, this message translates to:
  /// **'Choose from the menu and it opens here.'**
  String get settings_none_open_text;

  /// Shown for every no-connection, dropped-connection or timeout failure, as a toast or as the line under an error card's title.
  ///
  /// In en, this message translates to:
  /// **'There\'s a problem with the connection. Check your internet and try again.'**
  String get error_connection;

  /// Toast when Sign in with Apple fails.
  ///
  /// In en, this message translates to:
  /// **'Apple sign-in failed. Please try again.'**
  String get auth_apple_failed;

  /// Change-email refusal: the address belongs to another account.
  ///
  /// In en, this message translates to:
  /// **'Another account already uses this email.'**
  String get acct_email_taken;

  /// Change-password refusal: the server judged the password weak.
  ///
  /// In en, this message translates to:
  /// **'This password is too weak. Try a longer one with letters and numbers.'**
  String get acct_password_err_weak;

  /// Email verification: resending failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the confirmation email. Try again.'**
  String get email_verify_resend_failed;

  /// Email verification: the profile could not be created.
  ///
  /// In en, this message translates to:
  /// **'Your email is confirmed, but we couldn\'t create your profile. Try again.'**
  String get email_verify_profile_failed;

  /// Email verification: the status check failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your email. Try again.'**
  String get email_verify_check_failed;

  /// Forgot password: sending the reset email failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the reset email. Try again.'**
  String get forgot_password_failed;

  /// Toast when the share sheet or the image to share fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share this. Try again.'**
  String get share_failed;

  /// Dialog on a wide window: closing a form that has unsaved input.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get form_discard_title;

  /// Body of the discard dialog.
  ///
  /// In en, this message translates to:
  /// **'What you typed won\'t be saved.'**
  String get form_discard_body;

  /// Discard dialog: stay on the form.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get form_discard_keep;

  /// Discard dialog: close the form without saving.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get form_discard_action;

  /// Title of a news story's page until the story is loaded.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get news_page_title;

  /// A news story opened by its address failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this story'**
  String get news_load_failed;

  /// A news story that doesn't exist or isn't published.
  ///
  /// In en, this message translates to:
  /// **'This story isn\'t available.'**
  String get news_not_found;

  /// Activity log row: the user created a game.
  ///
  /// In en, this message translates to:
  /// **'Created game'**
  String get activity_title_game_created;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Joined game'**
  String get activity_title_game_joined;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Left game'**
  String get activity_title_game_left;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Shared a post'**
  String get activity_title_post_posted;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Reposted a post'**
  String get activity_title_post_reposted;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Commented on a post'**
  String get activity_title_post_commented;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Liked a post'**
  String get activity_title_social_liked;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Followed someone'**
  String get activity_title_social_followed;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Created meetup'**
  String get activity_title_meetup_created;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Joined meetup'**
  String get activity_title_meetup_joined;

  /// Activity log row for a social activity with no words of its own.
  ///
  /// In en, this message translates to:
  /// **'New activity'**
  String get activity_title_social_active;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Earned reward'**
  String get activity_title_reward_earned;

  /// Activity log row.
  ///
  /// In en, this message translates to:
  /// **'Payment succeeded'**
  String get activity_title_payment_succeeded;

  /// Activity history card.
  ///
  /// In en, this message translates to:
  /// **'You hosted a game'**
  String get activity_card_game_created;

  /// Activity history card.
  ///
  /// In en, this message translates to:
  /// **'You joined a game'**
  String get activity_card_game_joined;

  /// Activity history card.
  ///
  /// In en, this message translates to:
  /// **'You left a game'**
  String get activity_card_game_left;

  /// Activity history card.
  ///
  /// In en, this message translates to:
  /// **'Payment successful'**
  String get activity_card_payment_succeeded;

  /// Activity history card.
  ///
  /// In en, this message translates to:
  /// **'Reward earned'**
  String get activity_card_reward_earned;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'All Activities'**
  String get activities_title;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get activities_section_upcoming;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get activities_section_present;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'All Activities'**
  String get activities_section_past;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Loading activities...'**
  String get activities_loading;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Loading more'**
  String get activities_loading_more;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'No more activities'**
  String get activities_no_more;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Create a game to see your activity here.'**
  String get activities_empty_text;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Find Sports Games'**
  String get activities_find_games;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'No {category} activities'**
  String activities_empty_category(String category);

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Try selecting a different category or period.'**
  String get activities_empty_category_text;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Sign in to view activities'**
  String get activities_signed_out_title;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Track your games, bookings, and more'**
  String get activities_signed_out_text;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get activities_sign_in;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'HOST'**
  String get activities_role_host;

  /// All Activities page (KAN-1138).
  ///
  /// In en, this message translates to:
  /// **'PLAYER'**
  String get activities_role_player;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profile_edit_gender;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Select language'**
  String get profile_edit_select_language;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'{code, select, en{English} ar{Arabic} fr{French} es{Spanish} other{German}}'**
  String profile_edit_language_name(String code);

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to update your avatar'**
  String get profile_edit_avatar_sign_in;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Choose your avatar'**
  String get profile_edit_avatar_title;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Avatar updated successfully'**
  String get profile_edit_avatar_updated;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Change avatar'**
  String get profile_edit_avatar_change;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Pick one of 12 generated avatars or upload your own photo.'**
  String get profile_edit_avatar_intro;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Avatar option'**
  String get profile_edit_avatar_option;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Shuffle avatars'**
  String get profile_edit_avatar_shuffle;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Upload options'**
  String get profile_edit_upload_options;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'From file'**
  String get profile_edit_from_file;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Choose an image file from your device'**
  String get profile_edit_from_file_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'From gallery'**
  String get profile_edit_from_gallery;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Pick a photo from your gallery'**
  String get profile_edit_from_gallery_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get profile_edit_take_photo;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Open the camera and capture a new avatar'**
  String get profile_edit_take_photo_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Choose a name'**
  String get profile_edit_name_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Name must be {count} characters or less'**
  String profile_edit_name_max(int count);

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Your username'**
  String get profile_edit_username_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Username cannot be changed'**
  String get profile_edit_username_locked;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Tell us about yourself'**
  String get profile_edit_bio_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Clear date of birth'**
  String get profile_edit_dob_clear;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Your age'**
  String get profile_edit_age_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Calculated from date of birth'**
  String get profile_edit_age_from_dob;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Select date of birth to auto-fill'**
  String get profile_edit_age_pick_dob;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get profile_edit_city;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Your city'**
  String get profile_edit_city_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get profile_edit_country;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Your country'**
  String get profile_edit_country_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Interests'**
  String get profile_edit_interests;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Select sports you\'re interested in. Adding a sport here also creates a sport profile for it.'**
  String get profile_edit_interests_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String profile_edit_selected(int count);

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} selected'**
  String profile_edit_selected_of(int count, int total);

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Select sports you want to add to your interests in this category.'**
  String get profile_edit_category_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Other Sports'**
  String get profile_edit_other_sports;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Primary sport'**
  String get profile_edit_primary_tag;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Preferred sport'**
  String get profile_edit_preferred_tag;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Primary Sport'**
  String get profile_edit_primary_sport;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Select primary sport'**
  String get profile_edit_primary_sport_hint;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Select at least one interest first.'**
  String get profile_edit_interest_first;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Skill Levels'**
  String get profile_edit_skill_levels;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Set your skill level for each sport in your interests.'**
  String get profile_edit_skill_levels_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get profile_edit_skill_expert;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Weekly Availability'**
  String get profile_edit_availability;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Set your available times for games and activities.'**
  String get profile_edit_availability_sub;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'No availability set. Add times when you\'re free to play.'**
  String get profile_edit_availability_empty;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Remove {day} availability'**
  String profile_edit_availability_remove(String day);

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Add Availability'**
  String get profile_edit_availability_add;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'End time must be after start time'**
  String get profile_edit_availability_order;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get profile_edit_day;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'{day, select, d1{Monday} d2{Tuesday} d3{Wednesday} d4{Thursday} d5{Friday} d6{Saturday} other{Sunday}}'**
  String profile_edit_day_name(String day);

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get profile_edit_start_time;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'End Time'**
  String get profile_edit_end_time;

  /// KAN-1124 Edit profile.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully!'**
  String get profile_edit_saved;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Combat'**
  String get sport_category_combat;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Endurance'**
  String get sport_category_endurance;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Equestrian'**
  String get sport_category_equestrian;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Esport'**
  String get sport_category_esport;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Gym & Fitness'**
  String get sport_category_fitness;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Mind'**
  String get sport_category_mind;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Mind Body'**
  String get sport_category_mind_body;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Mind Sport'**
  String get sport_category_mind_sport;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Motorsport'**
  String get sport_category_motorsport;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get sport_category_outdoor;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Precision Sport'**
  String get sport_category_precision_sport;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Racing'**
  String get sport_category_racing;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Racket sports'**
  String get sport_category_racket;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Ball sports'**
  String get sport_category_team_ball;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Team Equestrian'**
  String get sport_category_team_equestrian;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Team Water'**
  String get sport_category_team_water;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Urban'**
  String get sport_category_urban;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Water Activity'**
  String get sport_category_water_activity;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Water sports'**
  String get sport_category_water_sport;

  /// KAN-1141 Edit profile: the heading of a group of sports, `sports.category`.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get sport_category_western;

  /// KAN-1142 Settings > Appearance: the name of a colour theme, also inside appr_color_use.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get appr_color_main;

  /// KAN-1142 Settings > Appearance: the name of a colour theme, also inside appr_color_use.
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get appr_color_social;

  /// KAN-1142 Settings > Appearance: the name of a colour theme, also inside appr_color_use.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get appr_color_sports;

  /// KAN-1142 Settings > Appearance: the name of a colour theme, also inside appr_color_use.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get appr_color_activity;

  /// KAN-1142 Settings > Appearance: the name of a colour theme, also inside appr_color_use.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get appr_color_profile;

  /// KAN-1142 what a screen reader says for the button in a date field that opens the calendar.
  ///
  /// In en, this message translates to:
  /// **'Open picker'**
  String get date_field_open;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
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
