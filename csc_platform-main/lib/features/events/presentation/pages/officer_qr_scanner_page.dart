import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/event.dart';
import '../bloc/attendance_bloc.dart';
import '../bloc/attendance_event.dart';
import '../bloc/attendance_state.dart';

/// Page for officers to scan student QR codes and record attendance
class OfficerQrScannerPage extends StatefulWidget {
  final Event event;

  const OfficerQrScannerPage({
    super.key,
    required this.event,
  });

  @override
  State<OfficerQrScannerPage> createState() => _OfficerQrScannerPageState();
}

class _OfficerQrScannerPageState extends State<OfficerQrScannerPage> {
  MobileScannerController? _controller;
  late final AttendanceBloc _attendanceBloc;
  bool _isProcessing = false;
  String? _lastScannedCode;
  DateTime? _lastScanTime;
  bool _hasPermission = false;
  bool _isInitializing = true;
  String? _permissionError;

  @override
  void initState() {
    super.initState();
    _attendanceBloc = sl<AttendanceBloc>();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    setState(() {
      _isInitializing = true;
      _permissionError = null;
    });

    try {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
        autoStart: false, // Don't auto-start, we'll let the widget handle it
      );

      // Listen to controller state for permission errors
      _controller!.addListener(_onControllerUpdate);
      
      // Start the controller to trigger permission request
      await _controller!.start();
      
      if (mounted) {
        setState(() {
          _hasPermission = true;
          _isInitializing = false;
        });
      }
    } on MobileScannerException catch (e) {
      if (mounted) {
        setState(() {
          _hasPermission = false;
          _isInitializing = false;
          _permissionError = _getMobileScannerErrorMessage(e);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasPermission = false;
          _isInitializing = false;
          _permissionError = _getPermissionErrorMessage(e);
        });
      }
    }
  }

  void _onControllerUpdate() {
    // Check for errors in controller state
    final controller = _controller;
    if (controller == null) return;
    
    final value = controller.value;
    if (value.error != null && mounted) {
      setState(() {
        _hasPermission = false;
        _isInitializing = false;
        _permissionError = _getMobileScannerErrorMessage(value.error!);
      });
    }
  }

  String _getMobileScannerErrorMessage(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        if (kIsWeb) {
          return 'Camera access was denied. Please allow camera access in your browser settings and reload the page.';
        }
        return 'Camera permission denied. Please grant camera access in your device settings.';
      case MobileScannerErrorCode.unsupported:
        return 'Camera is not supported on this device.';
      default:
        return error.errorDetails?.message ?? 'Failed to access camera.';
    }
  }

  String _getPermissionErrorMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();
    if (errorString.contains('permission') || errorString.contains('denied')) {
      if (kIsWeb) {
        return 'Camera access was denied. Please allow camera access in your browser settings and reload the page.';
      }
      return 'Camera permission denied. Please grant camera access in your device settings.';
    }
    if (errorString.contains('not found') || errorString.contains('no camera')) {
      return 'No camera found on this device.';
    }
    return 'Failed to access camera: $error';
  }

  Future<void> _requestCameraPermission() async {
    _controller?.removeListener(_onControllerUpdate);
    await _controller?.stop();
    _controller?.dispose();
    _controller = null;
    await _initializeCamera();
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerUpdate);
    _controller?.dispose();
    _attendanceBloc.close();
    super.dispose();
  }

  void _onQRDetected(BarcodeCapture capture) {
    if (_isProcessing || _controller == null) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    // Prevent duplicate scans within 3 seconds
    if (_lastScannedCode == code &&
        _lastScanTime != null &&
        DateTime.now().difference(_lastScanTime!) < const Duration(seconds: 3)) {
      return;
    }

    _lastScannedCode = code;
    _lastScanTime = DateTime.now();

    setState(() {
      _isProcessing = true;
    });

    _processQRCode(code);
  }

  void _processQRCode(String qrData) async {
    try {
      // Parse QR data (JSON format from student QR)
      final Map<String, dynamic> data = jsonDecode(qrData);
      
      final String? scannedEventId = data['eventId'];
      final String? idNumber = data['idNumber'];
      
      if (scannedEventId == null || idNumber == null) {
        _showError('Invalid QR code format');
        return;
      }

      // Verify QR is for this event
      if (scannedEventId != widget.event.id) {
        _showError('QR code is for a different event');
        return;
      }

      // Trigger attendance recording
      _attendanceBloc.add(
        RecordStudentAttendanceRequested(
          eventId: widget.event.id,
          studentIdNumber: idNumber,
          qrData: qrData,
        ),
      );
    } catch (e) {
      _showError('Failed to process QR code: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );

    setState(() {
      _isProcessing = false;
    });

    // Reset after error
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _lastScannedCode = null;
          _lastScanTime = null;
        });
      }
    });
  }

  void _showSuccess(String studentIdNumber, {bool isLate = false, String? lateMessage}) {
    if (!mounted) return;

    final message = isLate
        ? 'Attendance recorded for $studentIdNumber (${lateMessage ?? "Late"})'
        : 'Attendance recorded for $studentIdNumber';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isLate ? Icons.access_time : Icons.check_circle,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isLate ? Colors.orange : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    setState(() {
      _isProcessing = false;
    });

    // Reset after success
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _lastScannedCode = null;
          _lastScanTime = null;
        });
      }
    });
  }

  Widget _buildPermissionDeniedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                kIsWeb ? Icons.videocam_off_rounded : Icons.no_photography_rounded,
                size: 64,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              kIsWeb ? 'Camera Access Required' : 'Camera Permission Required',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              _permissionError ?? (kIsWeb 
                  ? 'To scan student QR codes, please allow camera access when prompted by your browser.'
                  : 'To scan student QR codes, please grant camera permission in your device settings.'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 15,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _requestCameraPermission,
              icon: const Icon(Icons.camera_alt_rounded),
              label: Text(kIsWeb ? 'Allow Camera Access' : 'Grant Permission'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (kIsWeb) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Browser Tip',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'If the permission prompt does not appear, check your browser\'s address bar for a camera icon and click it to manage permissions.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _attendanceBloc,
      child: BlocListener<AttendanceBloc, AttendanceState>(
        listener: (context, state) {
          if (state is AttendanceError) {
            _showError(state.message);
          } else if (state is AttendanceRecorded) {
            final attendance = state.attendance;
            String? lateMessage;
            
            if (attendance.isLate) {
              switch (attendance.lateStatus) {
                case LateCheckInStatus.pendingApproval:
                  lateMessage = 'Late - Pending Approval';
                  break;
                case LateCheckInStatus.autoMarked:
                  lateMessage = 'Late';
                  break;
                case LateCheckInStatus.approved:
                  lateMessage = 'Late - Approved';
                  break;
                case LateCheckInStatus.denied:
                  lateMessage = 'Late - Denied';
                  break;
                case null:
                  lateMessage = 'Late';
              }
            }
            
            _showSuccess(
              state.studentIdNumber ?? 'Student',
              isLate: attendance.isLate,
              lateMessage: lateMessage,
            );
          }
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Scan Student QR'),
            elevation: 0,
          ),
          body: _buildBody(context),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    // Show loading while initializing camera
    if (_isInitializing) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 24),
            Text(
              kIsWeb 
                  ? 'Requesting camera access...\nPlease allow camera permission in your browser.'
                  : 'Initializing camera...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    // Show permission error / no camera
    if (!_hasPermission || _controller == null) {
      return _buildPermissionDeniedView();
    }

    // Show scanner
    return Stack(
      children: [
        // Scanner view
        MobileScanner(
          controller: _controller,
          onDetect: _onQRDetected,
        ),

        // Overlay with scanning frame
        CustomPaint(
          painter: ScannerOverlayPainter(),
          child: Container(),
        ),

              // Top info card
              Positioned(
                top: 20,
                left: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.event.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Scan student QR to record attendance',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Processing indicator
              if (_isProcessing)
                Container(
                  color: Colors.black.withValues(alpha: 0.5),
                  child: const Center(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Processing...'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Bottom controls
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Flash toggle (hide on web as torch is usually not supported)
                      if (!kIsWeb)
                        IconButton(
                          onPressed: () => _controller?.toggleTorch(),
                          icon: ValueListenableBuilder(
                            valueListenable: _controller!,
                            builder: (context, state, child) {
                              return Icon(
                                state.torchState == TorchState.on
                                    ? Icons.flash_on
                                    : Icons.flash_off,
                                color: Colors.white,
                                size: 32,
                              );
                            },
                          ),
                          iconSize: 48,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                      if (!kIsWeb) const SizedBox(width: 24),
                      // Camera switch
                      IconButton(
                        onPressed: () => _controller?.switchCamera(),
                        icon: const Icon(
                          Icons.flip_camera_ios,
                          color: Colors.white,
                          size: 32,
                        ),
                        iconSize: 48,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
  }
}

/// Custom painter for scanner overlay
class ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    final scanArea = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.7,
      height: size.width * 0.7,
    );

    // Draw overlay with cutout
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scanArea, const Radius.circular(20)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);

    // Draw corner brackets
    final bracketPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final bracketLength = 30.0;

    // Top-left
    canvas.drawLine(
      Offset(scanArea.left, scanArea.top + bracketLength),
      Offset(scanArea.left, scanArea.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(scanArea.left, scanArea.top),
      Offset(scanArea.left + bracketLength, scanArea.top),
      bracketPaint,
    );

    // Top-right
    canvas.drawLine(
      Offset(scanArea.right - bracketLength, scanArea.top),
      Offset(scanArea.right, scanArea.top),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(scanArea.right, scanArea.top),
      Offset(scanArea.right, scanArea.top + bracketLength),
      bracketPaint,
    );

    // Bottom-left
    canvas.drawLine(
      Offset(scanArea.left, scanArea.bottom - bracketLength),
      Offset(scanArea.left, scanArea.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(scanArea.left, scanArea.bottom),
      Offset(scanArea.left + bracketLength, scanArea.bottom),
      bracketPaint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(scanArea.right - bracketLength, scanArea.bottom),
      Offset(scanArea.right, scanArea.bottom),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(scanArea.right, scanArea.bottom - bracketLength),
      Offset(scanArea.right, scanArea.bottom),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
