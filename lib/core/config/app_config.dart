class AppConfig {
  static const String supabaseUrl = 'https://mmmfzbdszuvggyrolewj.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_Vq2kI6yaPe2yGHTVhGNlbg_TxpA7dtQ';
  static const String supabaseBucket = 'medical-vault';

  static bool get hasSupabaseConfig =>
      supabaseUrl.startsWith('https://') &&
      !supabaseUrl.contains('YOUR_SUPABASE_URL') &&
      supabasePublishableKey.isNotEmpty &&
      supabasePublishableKey != 'YOUR_SUPABASE_PUBLISHABLE_KEY';
}
