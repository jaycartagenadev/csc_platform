import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../bloc/attendance_bloc.dart';
import '../bloc/attendance_event.dart';
import '../bloc/attendance_state.dart';

/// QR Scanner page for event check-in
class QrScannerPage extends StatefulWidget {
  final String eventId;

  const QrScannerPage({super.key, required this.eventId});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  late MobileScannerController _scannerController;
  bool _isProcessing = false;
  bool _hasScanned = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onQRDetected(BarcodeCapture capture) {
    if (_isProcessing || _hasScanned) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? qrData = barcodes.first.rawValue;
    if (qrData == null || qrData.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _hasScanned = true;
    });

    // Pause the scanner
    _scannerController.stop();

    // Process the QR code
    _processQRCode(qrData);
  }

  void _processQRCode(String qrData) {
    // The QR code should contain the event ID
    // Format: "event:<eventId>" or just the eventId
    String eventId = qrData;
    
    if (qrData.startsWith('event:')) {
      eventId = qrData.substring(6); // Remove "event:" prefix
    }

    // Verify the QR code is for the correct event
    if (eventId != widget.eventId) {
      _showInvalidQRDialog();
      return;
    }

    // Trigger check-in via bloc
    context.read<AttendanceBloc>().add(
      CheckInWithQRRequested(
        eventId: widget.eventId,
        qrData: qrData,
      ),
    );
  }

  void _showInvalidQRDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.error_outline,
          color: Colors.red,
          size: 48,
        ),
        title: const Text('Invalid QR Code'),
        content: const Text(
          'This QR code is not valid for this event. Please make sure you are scanning the correct QR code provided by the event organizer.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetScanner();
            },
            child: const Text('Try Again'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  void _resetScanner() {
    setState(() {
      _isProcessing = false;
      _hasScanned = false;
    });
    _scannerController.start();
  }

  void _toggleFlash() async {
    await _scannerController.toggleTorch();
    setState(() {});
  }

  void _switchCamera() async {
    await _scannerController.switchCamera();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AttendanceBloc, AttendanceState>(
      listener: (context, state) {
        if (state is AttendanceCheckInSuccess) {
          _showSuccessDialog(state.attendance.userName);
        } else if (state is AttendanceCheckInError) {
          _showErrorDialog(state.message);
        } else if (state is AttendanceCheckInQueued) {
          _showQueuedDialog(state.message);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text('Scan QR Code'),
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          actions: [
            ValueListenableBuilder(
              valueListenable: _scannerController,
              builder: (context, state, child) {
                return IconButton(
                  icon: Icon(
                    state.torchState == TorchState.on
                        ? Icons.flash_on
                        : Icons.flash_off,
                  ),
                  onPressed: _toggleFlash,
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.cameraswitch),
              onPressed: _switchCamera,
            ),
          ],
        ),
        body: Stack(
          children: [
            // QR Scanner
            MobileScanner(
              controller: _scannerController,
              onDetect: _onQRDetected,
            ),

            // Overlay with scanning frame
            _buildScannerOverlay(),

            // Processing indicator
            if (_isProcessing)
              Container(
                color: Colors.black54,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Processing check-in...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerOverlay() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scanAreaSize = constraints.maxWidth * 0.7;

        return Stack(
          children: [
            // Dark overlay with transparent center
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.6),
                BlendMode.srcOut,
              ),
              child: Stack(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      backgroundBlendMode: BlendMode.dstOut,
                    ),
                  ),
                  Center(
                    child: Container(
                      width: scanAreaSize,
                      height: scanAreaSize,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scanner frame corners
            Center(
              child: SizedBox(
                width: scanAreaSize,
                height: scanAreaSize,
                child: Stack(
                  children: [
                    // Top Left Corner
                    Positioned(
                      top: 0,
                      left: 0,
                      child: _buildCorner(CornerPosition.topLeft),
                    ),
                    // Top Right Corner
                    Positioned(
                      top: 0,
                      right: 0,
                      child: _buildCorner(CornerPosition.topRight),
                    ),
                    // Bottom Left Corner
                    Positioned(
                      bottom: 0,
                      left: 0,
                      child: _buildCorner(CornerPosition.bottomLeft),
                    ),
                    // Bottom Right Corner
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: _buildCorner(CornerPosition.bottomRight),
                    ),
                  ],
                ),
              ),
            ),

            // Instructions text
            Positioned(
              bottom: 120,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  const Icon(
                    Icons.qr_code_scanner,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Align QR code within the frame',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Scanning will happen automatically',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCorner(CornerPosition position) {
    final color = Theme.of(context).colorScheme.primary;
    const size = 40.0;
    const thickness = 4.0;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: CornerPainter(
          position: position,
          color: color,
          thickness: thickness,
        ),
      ),
    );
  }

  void _showSuccessDialog(String userName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: Colors.green,
          size: 64,
        ),
        title: const Text('Check-in Successful!'),
        content: Text(
          'You have been checked in successfully.\n\nWelcome, $userName!',
          textAlign: TextAlign.center,
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to event detail
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.error,
          color: Colors.red,
          size: 64,
        ),
        title: const Text('Check-in Failed'),
        content: Text(
          message,
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetScanner();
            },
            child: const Text('Try Again'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  void _showQueuedDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.cloud_off,
          color: Colors.orange,
          size: 64,
        ),
        title: const Text('Check-in Queued'),
        content: Text(
          'Your check-in has been saved and will be synced when you are back online.\n\n$message',
          textAlign: TextAlign.center,
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Position for corner decoration
enum CornerPosition { topLeft, topRight, bottomLeft, bottomRight }

/// Custom painter for scanner frame corners
class CornerPainter extends CustomPainter {
  final CornerPosition position;
  final Color color;
  final double thickness;

  CornerPainter({
    required this.position,
    required this.color,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();

    switch (position) {
      case CornerPosition.topLeft:
        path.moveTo(0, size.height * 0.5);
        path.lineTo(0, 0);
        path.lineTo(size.width * 0.5, 0);
        break;
      case CornerPosition.topRight:
        path.moveTo(size.width * 0.5, 0);
        path.lineTo(size.width, 0);
        path.lineTo(size.width, size.height * 0.5);
        break;
      case CornerPosition.bottomLeft:
        path.moveTo(0, size.height * 0.5);
        path.lineTo(0, size.height);
        path.lineTo(size.width * 0.5, size.height);
        break;
      case CornerPosition.bottomRight:
        path.moveTo(size.width * 0.5, size.height);
        path.lineTo(size.width, size.height);
        path.lineTo(size.width, size.height * 0.5);
        break;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
