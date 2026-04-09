class ChimeRuntimeConfig {
  const ChimeRuntimeConfig({
    required this.useWorkspaceManagedData,
    required this.showDebugOverlay,
    required this.enableDebugDiagnostics,
  });

  static const String _workspaceManagedDataKey = 'CHIME_USE_WORKSPACE_DATA';
  static const String _showDebugOverlayKey = 'CHIME_SHOW_DEBUG_OVERLAY';
  static const String _enableDebugDiagnosticsKey = 'CHIME_ENABLE_DEBUG_DIAGNOSTICS';

  static const ChimeRuntimeConfig current = ChimeRuntimeConfig(
    useWorkspaceManagedData: bool.fromEnvironment(_workspaceManagedDataKey),
    showDebugOverlay: bool.fromEnvironment(_showDebugOverlayKey),
    enableDebugDiagnostics: bool.fromEnvironment(_enableDebugDiagnosticsKey),
  );

  final bool useWorkspaceManagedData;
  final bool showDebugOverlay;
  final bool enableDebugDiagnostics;
}
