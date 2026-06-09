import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:file_picker/file_picker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final activated = prefs.getBool('activated') ?? false;
  DateTime? expiry;
  if (prefs.containsKey('license_expiry')) {
    expiry = DateTime.tryParse(prefs.getString('license_expiry') ?? '');
  }
  Widget start;
  if (activated && expiry != null && expiry.isAfter(DateTime.now())) {
    start = const HomeScreen();
  } else if (activated && expiry != null && expiry.isBefore(DateTime.now())) {
    start = const ActivationExpiredScreen();
  } else {
    start = const ActivationScreen();
  }
  runApp(MarrufoSosApp(home: start));
}

class MarrufoSosApp extends StatelessWidget {
  final Widget home;
  const MarrufoSosApp({super.key, required this.home});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Marrufo SOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color(0xFFE74C3C),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE74C3C), brightness: Brightness.dark),
        textTheme: ThemeData.dark().textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
      ),
      home: home,
    );
  }
}

// Pantalla de activación
class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key});

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final TextEditingController _codeCtrl = TextEditingController();
  late SharedPreferences _prefs;

  final Map<String, DateTime> _licenses = {
    'LEXROCA-2025-001': DateTime(2025, 12, 31),
    'LEXROCA-2025-002': DateTime(2025, 12, 31),
    'LEXROCA-2025-003': DateTime(2025, 12, 31),
    'LEXROCA-2025-004': DateTime(2025, 12, 31),
    'LEXROCA-2025-005': DateTime(2025, 12, 31),
    'LEXROCA-ANGEL-VIP': DateTime(2099, 12, 31),
  };

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => _prefs = p);
  }

  Future<void> _activate() async {
    final code = _codeCtrl.text.trim();
    if (!_licenses.containsKey(code)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código inválido'), backgroundColor: Colors.red));
      return;
    }
    final expiry = _licenses[code]!;
    if (expiry.isBefore(DateTime.now())) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ActivationExpiredScreen()));
      return;
    }
    await _prefs.setBool('activated', true);
    await _prefs.setString('license_code', code);
    await _prefs.setString('license_expiry', expiry.toIso8601String());
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('LexRoca', style: TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text('App no activada', style: TextStyle(color: Colors.white70, fontSize: 18)),
              const SizedBox(height: 12),
              TextField(controller: _codeCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Ingrese su código de licencia', hintStyle: TextStyle(color: Colors.white54), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _activate, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C), padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28)), child: const Text('ACTIVAR')),
            ]),
          ),
        ),
      ),
    );
  }
}

class ActivationExpiredScreen extends StatelessWidget {
  const ActivationExpiredScreen({super.key});

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse('https://wa.me/584264623781');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.red,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Licencia vencida', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Contacte a LexRoca para renovar', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 8),
              const Text('+58 426 462 37 81', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _openWhatsApp, style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.red), child: const Text('RENOVAR')),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ActivationScreen())), style: ElevatedButton.styleFrom(backgroundColor: Colors.black54), child: const Text('Ingresar código')),
            ]),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final AudioPlayer _audio = AudioPlayer();
  late SharedPreferences _prefs;
  final TextEditingController _clientNameController = TextEditingController();
  final TextEditingController _lawyerNameController = TextEditingController();
  final TextEditingController _callNumberController = TextEditingController();
  final TextEditingController _waNumberController = TextEditingController();
  String _customAudioPath = '';
  int _currentIndex = 0;
  bool _authenticated = false;
  String _licenseCode = '';
  DateTime? _licenseExpiry;
  bool _licenseActive = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _initPrefs();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.12).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _audio.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    // Asegurar que exista la contraseña (hash MD5) en prefs
    if (!_prefs.containsKey('settings_password')) {
      final defaultHash = md5.convert(utf8.encode('LexRoca2025')).toString();
      await _prefs.setString('settings_password', defaultHash);
    }
    _lawyerNameController.text = _prefs.getString('lawyer_name') ?? 'Dr. Angel Marrufo Ramos';
    _callNumberController.text = _prefs.getString('lawyer_call') ?? '+584264623781';
    _waNumberController.text = _prefs.getString('lawyer_wa') ?? '+584264623781';
    _customAudioPath = _prefs.getString('custom_audio_path') ?? '';
    _licenseCode = _prefs.getString('license_code') ?? '';
    if (_prefs.containsKey('license_expiry')) {
      _licenseExpiry = DateTime.tryParse(_prefs.getString('license_expiry') ?? '');
    }
    _licenseActive = _prefs.getBool('activated') ?? false;
    setState(() {});
  }

  String _md5(String input) => md5.convert(utf8.encode(input)).toString();

  Future<bool> _askForPasswordDialog() async {
    final TextEditingController pwdCtrl = TextEditingController();
    final result = await showDialog<bool>(context: context, barrierDismissible: false, builder: (ctx) {
      return AlertDialog(
        backgroundColor: Colors.black,
        title: const Text('Ingrese contraseña'),
        content: TextField(controller: pwdCtrl, obscureText: true, decoration: const InputDecoration(hintText: 'Contraseña'), style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () {
            final enteredHash = _md5(pwdCtrl.text.trim());
            final stored = _prefs.getString('settings_password') ?? '';
            if (enteredHash == stored) {
              Navigator.of(ctx).pop(true);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contraseña incorrecta'), backgroundColor: Colors.red));
            }
          }, child: const Text('Entrar')),
        ],
      );
    });
    return result == true;
  }

  Future<void> _changePasswordDialog() async {
    final TextEditingController new1 = TextEditingController();
    final TextEditingController new2 = TextEditingController();
    await showDialog<void>(context: context, barrierDismissible: false, builder: (ctx) {
      return AlertDialog(
        backgroundColor: Colors.black,
        title: const Text('Cambiar contraseña'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: new1, obscureText: true, decoration: const InputDecoration(hintText: 'Nueva contraseña'), style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          TextField(controller: new2, obscureText: true, decoration: const InputDecoration(hintText: 'Confirmar contraseña'), style: const TextStyle(color: Colors.white)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
          TextButton(onPressed: () async {
            final a = new1.text.trim();
            final b = new2.text.trim();
            if (a.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La contraseña no puede estar vacía'), backgroundColor: Colors.red));
              return;
            }
            if (a != b) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Las contraseñas no coinciden'), backgroundColor: Colors.red));
              return;
            }
            await _prefs.setString('settings_password', _md5(a));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contraseña actualizada'), backgroundColor: Color(0xFFE74C3C)));
            Navigator.of(ctx).pop();
          }, child: const Text('Guardar')),
        ],
      );
    });
  }

  Future<void> _saveConfig() async {
    await _prefs.setString('lawyer_name', _lawyerNameController.text);
    await _prefs.setString('lawyer_call', _callNumberController.text);
    await _prefs.setString('lawyer_wa', _waNumberController.text);
    await _prefs.setString('custom_audio_path', _customAudioPath);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Configuración guardada'), backgroundColor: Color(0xFFE74C3C)));
  }

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['mp3'], allowMultiple: false);
    if (result != null && result.files.single.path != null) {
      _customAudioPath = result.files.single.path!;
      await _prefs.setString('custom_audio_path', _customAudioPath);
      setState(() {});
    }
  }

  Future<void> _playSosAudio() async {
    try {
      if (_customAudioPath.isNotEmpty && File(_customAudioPath).existsSync()) {
        await _audio.play(DeviceFileSource(_customAudioPath));
      } else {
        await _audio.play(AssetSource('audio/marrufo_sos.mp3'));
      }
    } catch (e) {
      debugPrint('Error playing audio: $e');
    }
  }

  Future<void> _openWhatsApp(String phone, String message) async {
    final uri = Uri.parse('https://wa.me/${phone.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir WhatsApp')));
    }
  }

  Future<void> _openDialer(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir el marcador')));
    }
  }

  Future<void> _onSosPressed() async {
    final clientName = _clientNameController.text.trim().isEmpty ? 'Cliente' : _clientNameController.text.trim();
    final lawyerName = _lawyerNameController.text.trim();
    final wa = _waNumberController.text.trim();
    final callNum = _callNumberController.text.trim();

    await _playSosAudio();
    final message = '🚨 ALERTA SOS - $clientName necesita asistencia legal URGENTE. Por favor contactar inmediatamente.';
    if (wa.isNotEmpty) await _openWhatsApp(wa, message);
    if (callNum.isNotEmpty) await _openDialer(callNum);
  }

  Widget _sosTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Text(_lawyerNameController.text, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(controller: _clientNameController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Nombre del cliente (opcional)', hintStyle: TextStyle(color: Colors.white54), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
          const SizedBox(height: 24),
          ScaleTransition(
            scale: _pulseAnim,
            child: GestureDetector(
              onTap: _onSosPressed,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(color: const Color(0xFFE74C3C), shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 20, spreadRadius: 4)]),
                child: const Center(child: Text('SOS', style: TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold))),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Toque el botón para enviar la alerta', style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _areaCard(String emoji, String title, String subtitle) {
    return GestureDetector(
      onTap: () => _openAreaForm(title),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
        child: Row(children: [Text(emoji, style: const TextStyle(fontSize: 28)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text(subtitle, style: const TextStyle(color: Colors.white70))]))]),
      ),
    );
  }

  void _openAreaForm(String area) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.black, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))), builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 16),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Área: $area', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(controller: nameCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Nombre completo', hintStyle: TextStyle(color: Colors.white54), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Teléfono', hintStyle: TextStyle(color: Colors.white54), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
            const SizedBox(height: 10),
            TextField(controller: descCtrl, maxLines: 6, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Describe brevemente tu caso', hintStyle: TextStyle(color: Colors.white54), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
            const SizedBox(height: 14),
            ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C)), onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              final desc = descCtrl.text.trim();
              final wa = _waNumberController.text.trim();
              final message = '📋 NUEVA CONSULTA - Área: $area\n👤 Cliente: $name\n📞 Teléfono: $phone\n📝 Caso: $desc\n\nApp Marrufo Defensa Legal';
              Navigator.of(ctx).pop();
              if (wa.isNotEmpty) {
                await _openWhatsApp(wa, message);
              }
            }, child: const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('ENVIAR', style: TextStyle(fontSize: 16)))),
            const SizedBox(height: 20),
          ]),
        ),
      );
    });
  }

  Widget _asesoriaTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('¿En qué podemos ayudarle?', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.count(crossAxisCount: 1, childAspectRatio: 3, mainAxisSpacing: 12, children: [
            _areaCard('⚖️', 'Derecho Penal', 'Delitos, detenciones, procesos penales'),
            _areaCard('🏛️', 'Derecho Civil', 'Contratos, familia, sucesiones'),
            _areaCard('💼', 'Derecho Mercantil', 'Empresas, comercio, sociedades'),
            _areaCard('👷', 'Derecho Laboral', 'Despidos, prestaciones, accidentes'),
          ]),
        )
      ]),
    );
  }

  Widget _configTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Configuración', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(controller: _lawyerNameController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Nombre del abogado', labelStyle: TextStyle(color: Colors.white70), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
        const SizedBox(height: 10),
        TextField(controller: _callNumberController, keyboardType: TextInputType.phone, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Número (llamadas)', labelStyle: TextStyle(color: Colors.white70), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
        const SizedBox(height: 10),
        TextField(controller: _waNumberController, keyboardType: TextInputType.phone, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Número WhatsApp', labelStyle: TextStyle(color: Colors.white70), filled: true, fillColor: Colors.black12, border: OutlineInputBorder(borderSide: BorderSide.none))),
        const SizedBox(height: 16),
        const Text('Audio de emergencia', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: Text(_customAudioPath.isEmpty ? 'Usando audio predeterminado' : _customAudioPath.split(Platform.pathSeparator).last, style: const TextStyle(color: Colors.white70))), ElevatedButton(onPressed: _pickAudio, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C)), child: const Text('Subir audio MP3'))]),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _saveConfig, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C), padding: const EdgeInsets.symmetric(vertical: 14)), child: const Text('GUARDAR', style: TextStyle(fontSize: 16))),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _authenticated ? _changePasswordDialog : null, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF555555), padding: const EdgeInsets.symmetric(vertical: 14)), child: const Text('Cambiar contraseña', style: TextStyle(fontSize: 16))),
        const SizedBox(height: 20),
        const Text('MI LICENCIA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(8)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Código: ${_licenseCode.isEmpty ? 'No activada' : _licenseCode}', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text('Vence: ${_licenseExpiry == null ? '---' : _licenseExpiry!.toLocal().toIso8601String().split('T').first}', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text('Estado: ${_licenseActive ? (_licenseExpiry != null && _licenseExpiry!.isAfter(DateTime.now()) ? 'Activa' : 'Vencida') : 'No activada'}', style: const TextStyle(color: Colors.white70)),
        ])),
        const SizedBox(height: 40),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [_sosTab(), _asesoriaTab(), _configTab()];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: tabs[_currentIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: Colors.black,
        selectedItemColor: const Color(0xFFE74C3C),
        unselectedItemColor: Colors.white70,
        onTap: (i) async {
          if (i == 2) {
            if (_authenticated) {
              setState(() => _currentIndex = i);
            } else {
              final ok = await _askForPasswordDialog();
              if (ok) {
                setState(() {
                  _authenticated = true;
                  _currentIndex = i;
                });
              }
            }
          } else {
            setState(() => _currentIndex = i);
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.warning), label: 'SOS'),
          BottomNavigationBarItem(icon: Icon(Icons.support_agent), label: 'Asesoría'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Config.'),
        ],
      ),
    );
  }
}
