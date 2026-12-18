import 'package:win32/win32.dart' show GetSystemMetrics, SM_CXSMICON;

/// Returns the Windows system small-icon metric in physical pixels.
int systemTrayIconMetric() => GetSystemMetrics(SM_CXSMICON);
