import 'package:flutter/material.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';
import 'package:permission_handler/permission_handler.dart'; // ← ДОБАВИТЬ ЭТО

class ScanQRPage extends StatefulWidget {
  const ScanQRPage({super.key});

  @override
  State<ScanQRPage> createState() => _ScanQRPageState();
}

class _ScanQRPageState extends State<ScanQRPage> {
  // Контроллер для QR-сканера
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  
  // Результат сканирования
  String? scanResult;
  bool isFlashOn = false;

  //запрос разрешения
  Future<void> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (status.isDenied || status.isPermanentlyDenied) {
      // Если нет разрешения - показываем сообщение и закрываем страницу
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Нужно разрешение камеры для сканирования'),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.pop(context); // Возвращаемся назад
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _requestCameraPermission(); // запрашиваем при открытии
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  // Обработка результата сканирования
  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;
    
    controller.scannedDataStream.listen((scanData) {
      setState(() {
        scanResult = scanData.code;
      });
      
      // Вибрация при успешном сканировании
      controller.pauseCamera();
    });
  }

  // Включение/выключение вспышки
  void toggleFlash() {
    setState(() {
      isFlashOn = !isFlashOn;
    });
    controller?.toggleFlash();
  }

  // Переключение камеры (фронтальная/задняя)
  void switchCamera() {
    controller?.flipCamera();
  }

  // Сброс сканирования
  void resetScan() {
    setState(() {
      scanResult = null;
    });
    controller?.resumeCamera();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сканировать QR-код'),
        actions: [
          IconButton(
            icon: Icon(isFlashOn ? Icons.flash_on : Icons.flash_off),
            onPressed: toggleFlash,
          ),
          IconButton(
            icon: const Icon(Icons.camera_front),
            onPressed: switchCamera,
          ),
        ],
      ),
      body: Column(
        children: [
          // Область сканирования
          Expanded(
            flex: 4,
            child: Stack(
              children: [
                // Вид с камеры
                QRView(
                  key: qrKey,
                  onQRViewCreated: _onQRViewCreated,
                  overlay: QrScannerOverlayShape(
                    borderColor: Colors.red,
                    borderRadius: 10,
                    borderLength: 30,
                    borderWidth: 10,
                    cutOutSize: 250,
                  ),
                ),
                
                // Текст-подсказка
                const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(height: 180),
                      Text(
                        'Наведите камеру на QR-код',
                        style: TextStyle(
                          color: Colors.white,
                          backgroundColor: Colors.black54,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Результат сканирования
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              color: Colors.grey[100],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Результат сканирования:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  
                  if (scanResult != null) ...[
                    // Показываем результат
                    Expanded(
                      child: SingleChildScrollView(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey),
                          ),
                          child: Text(scanResult!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    
                    // Кнопки действий
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: resetScan,
                            child: const Text('Сканировать снова'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              // Возвращаем результат на предыдущий экран
                              Navigator.pop(context, scanResult);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            child: const Text('Использовать'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    // Пока не отсканировано
                    const Expanded(
                      child: Center(
                        child: Text('Ожидание сканирования...'),
                      ),
                    ),
                    
                    // Кнопка отмены
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('Отмена'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}