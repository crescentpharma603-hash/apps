part of 'app_pages.dart';

abstract class Routes {
  static const SPLASH = '/splash';
  static const ONBOARDING = '/onboarding';
  static const LOGIN = '/login';
  static const REGISTER = '/register';
  static const ROLE_SELECTION = '/role_selection';
  static const CLIENT_HOME = '/client_home';
  static const CREATOR_HOME = '/creator_home';
  static const SEARCH_CREATOR = '/search_creator';
  static const CREATOR_PROFILE = '/creator_profile';
  static const AI_RECOMMENDATION = '/ai_recommendation';
  static const CAMPAIGN_CREATE = '/campaign_create';
  static const CAMPAIGN_LIST = '/campaign_list';
  static const PROPOSAL = '/proposal';
  static const CHAT = '/chat';
  static const CHAT_INBOX = '/chat_inbox';
  static const PAYMENT = '/payment';
  static const ANALYTICS = '/analytics';
  static const PROFILE = '/profile';
  static const SETTINGS = '/settings';
  static const GIG_CREATE = '/gig_create';
  static const GIG_DETAILS = '/gig_details';
  static const WALLET = '/wallet';

  // Marketing Management Routes
  static const MARKETING_DASHBOARD = '/marketing_dashboard';
  static const TARGET_TRACKING = '/target_tracking';
  static const ATTENDANCE = '/attendance';
  static const REPORTING = '/reporting';
  static const ALLOWANCE_BILL = '/allowance_bill';
  static const ALLOWANCE_HISTORY = '/allowance_history';
}
