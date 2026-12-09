import 'package:flutter/material.dart';
import '../core/login_core.dart';
import '../services/login_service.dart';
//import '../models/login_models.dart';
import '../utils/login_utils.dart';

class LoginMethods {
  static void submitCredentials({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required TextEditingController userController,
    required TextEditingController passwordController,
    required LoginService service,
    required ValueChanged<bool> setLoading,
  }) {
    if (!(formKey.currentState?.validate() ?? false)) return;
    final config = LoginScope.of(context);
    final user = userController.text.trim();
    final password = passwordController.text;

    service.executeAuth(
      context: context,
      config: config,
      method: 'credentials',
      fallbackIdentifier: user,
      fallbackEmail: user.contains('@') ? user : null,
      action: () => service.resolveCredentials(config, user, password),
      setLoading: setLoading,
    );
  }

  static Future<void> openPhonePopup({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required TextEditingController phoneController,
    required String countryCode,
    required ValueChanged<String> onCountryChanged,
    required LoginService service,
    required ValueChanged<bool> setLoading,
  }) async {
    final config = LoginScope.of(context);
    var selectedCode = countryCode;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pop-up nomor HP',
      barrierColor: Colors.black.withValues(alpha: 0.6),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            void submit() {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final fullPhone = LoginUtils.normalizePhone(
                selectedCode,
                phoneController.text,
              );
              Navigator.of(dialogContext).pop();
              LoginUtils.showSnackBar(
                context,
                'Memproses nomor HP: $fullPhone',
                backgroundColor: config.primaryColor,
              );
              if (config.onPhoneLogin != null) {
                service.executeAuth(
                  context: context,
                  config: config,
                  method: 'phone',
                  fallbackIdentifier: fullPhone,
                  fallbackPhone: fullPhone,
                  action: () => config.onPhoneLogin!(fullPhone),
                  setLoading: setLoading,
                );
              }
            }

            return SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(dialogContext).viewInsets.bottom + 20,
                  ),
                  child: Material(
                    color: Colors.white,
                    elevation: 16,
                    borderRadius: BorderRadius.circular(22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Masuk dengan Nomor HP',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: phoneController,
                                autofocus: true,
                                keyboardType: TextInputType.phone,
                                validator: LoginUtils.validatePhone,
                                decoration: InputDecoration(
                                  labelText: 'Nomor HP',
                                  hintText: '81313795676',
                                  prefixIcon: Padding(
                                    padding: const EdgeInsets.only(
                                      left: 12,
                                      right: 8,
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: selectedCode,
                                        items: config.countryCodes
                                            .map(
                                              (c) => DropdownMenuItem(
                                                value: c,
                                                child: Text(c),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (val) {
                                          if (val == null) return;
                                          selectedCode = val;
                                          onCountryChanged(val);
                                          setModalState(() {});
                                        },
                                      ),
                                    ),
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 50,
                                child: ElevatedButton.icon(
                                  onPressed: submit,
                                  icon: const Icon(Icons.send_rounded, size: 19),
                                  label: const Text('Kirim Kode OTP'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: config.primaryColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}