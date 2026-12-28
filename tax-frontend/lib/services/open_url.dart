import 'package:url_launcher/url_launcher.dart';

/// Opens a link in the browser, or in a new tab on the web.
Future<void> openUrl(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
}
