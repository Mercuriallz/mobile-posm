import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class PrinterDevice {
  const PrinterDevice({required this.address, required this.name});
  final String address;
  final String name;
}

class PrinterException implements Exception {
  const PrinterException(this.message);
  final String message;
}

/// Printer struk. Diganti di tes.
abstract interface class ReceiptPrinter {
  /// Perangkat Bluetooth yang sudah dipasangkan di pengaturan HP.
  Future<List<PrinterDevice>> paired();

  Future<void> printBytes(String address, List<int> bytes);
}

class BluetoothReceiptPrinter implements ReceiptPrinter {
  Future<void> _ready() async {
    if (!await PrintBluetoothThermal.isPermissionBluetoothGranted) {
      throw const PrinterException(
        'Izinkan akses "Perangkat di sekitar" lalu coba lagi.',
      );
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const PrinterException('Nyalakan Bluetooth di HP.');
    }
  }

  @override
  Future<List<PrinterDevice>> paired() async {
    await _ready();
    return [
      for (final d in await PrintBluetoothThermal.pairedBluetooths)
        PrinterDevice(address: d.macAdress, name: d.name),
    ];
  }

  @override
  Future<void> printBytes(String address, List<int> bytes) async {
    await _ready();
    if (!await PrintBluetoothThermal.connect(macPrinterAddress: address)) {
      throw const PrinterException(
        'Printer tidak tersambung. Pastikan menyala dan dekat.',
      );
    }
    try {
      if (!await PrintBluetoothThermal.writeBytes(bytes)) {
        throw const PrinterException('Gagal mengirim data ke printer.');
      }
      // Memutus terlalu cepat bisa memotong sisa data yang masih di buffer.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    } finally {
      await PrintBluetoothThermal.disconnect;
    }
  }
}
