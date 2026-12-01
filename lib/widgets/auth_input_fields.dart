import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

final _invalidEmailCharacter =
RegExp(r"[^A-Za-z0-9.!#$%&'*+/=?^_`{|}~@-]");

final _localPattern =
RegExp(r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+$");

final _domainLabel =
RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?$');

final _topLevelDomain = RegExp(r'^[A-Za-z]{2,63}$');

bool _validLocal(String value) =>
    value.isNotEmpty &&
        value.length <= 64 &&
        _localPattern.hasMatch(value) &&
        !value.startsWith('.') &&
        !value.endsWith('.') &&
        !value.contains('..');

String? validateEmail(String? value) {
  final email = value ?? '';

  if (email.isEmpty) {
    return 'Введите электронную почту';
  }

  final parts = email.split('@');

  if (email.length > 254 ||
      _invalidEmailCharacter.hasMatch(email) ||
      parts.length != 2 ||
      !_validLocal(parts.first)) {
    return 'Введите корректную почту, например name@gmail.com';
  }

  final labels = parts.last.split('.');

  if (labels.length < 2 ||
      !labels.every(_domainLabel.hasMatch) ||
      !_topLevelDomain.hasMatch(labels.last)) {
    return 'Введите корректный домен, например @mail.ru';
  }

  return null;
}

class AuthEmailField extends StatelessWidget {
  const AuthEmailField({
    super.key,
    required this.controller,
  });

  final TextEditingController controller;

  static const _domains = [
    'gmail.com',
    'mail.ru',
    'yandex.ru',
    'outlook.com',
    'icloud.com',
    'bk.ru',
    'inbox.ru',
    'list.ru',
    'rambler.ru',
    'yahoo.com',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.email],
          inputFormatters: [
            TextInputFormatter.withFunction(
                  (oldValue, newValue) =>
              _invalidEmailCharacter.hasMatch(newValue.text)
                  ? oldValue
                  : newValue,
            ),
          ],
          validator: validateEmail,
          decoration: const InputDecoration(
            labelText: 'Электронная почта',
            hintText: 'name@gmail.com',
            helperText: 'Например, name@mail.ru',
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) {
            final parts = value.text.split('@');

            if (parts.length > 2 ||
                !_validLocal(parts.first) ||
                validateEmail(value.text) == null) {
              return const SizedBox.shrink();
            }

            final suffix = parts.length == 2
                ? parts.last.toLowerCase()
                : '';

            final matches = _domains
                .where((d) => d.startsWith(suffix))
                .toList();

            if (matches.isEmpty) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final domain in matches)
                    ActionChip(
                      label: Text('@$domain'),
                      onPressed: () {
                        final email = '${parts.first}@$domain';

                        controller.value = TextEditingValue(
                          text: email,
                          selection: TextSelection.collapsed(
                            offset: email.length,
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class BirthDateFormatter extends TextInputFormatter {
  const BirthDateFormatter();

  static String _digits(String text) =>
      text.replaceAll(RegExp(r'[^0-9]'), '');

  static int _digitOffset(String text, int offset) =>
      _digits(
        text.substring(
          0,
          offset.clamp(0, text.length).toInt(),
        ),
      ).length;

  static int _textOffset(String text, int digitCount) {
    if (digitCount <= 0) return 0;

    var count = 0;

    for (var i = 0; i < text.length; i++) {
      if (text[i] != '.') count++;

      if (count == digitCount) {
        var offset = i + 1;

        if (offset < text.length && text[offset] == '.') {
          offset++;
        }

        return offset;
      }
    }

    return text.length;
  }

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    var digits = _digits(newValue.text);

    var base = _digitOffset(
      newValue.text,
      newValue.selection.baseOffset,
    );

    var extent = _digitOffset(
      newValue.text,
      newValue.selection.extentOffset,
    );

    final offset = newValue.selection.extentOffset;

    if (oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        offset >= 0 &&
        offset < oldValue.text.length &&
        oldValue.selection.extentOffset == offset + 1 &&
        oldValue.text.length == newValue.text.length + 1 &&
        oldValue.text[offset] == '.' &&
        digits == _digits(oldValue.text) &&
        base > 0) {
      digits = digits.substring(0, base - 1) +
          digits.substring(base);

      base--;
      extent = base;
    }

    if (digits.length > 8) {
      digits = digits.substring(0, 8);
    }

    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);

      if (i == 1 || i == 3) {
        buffer.write('.');
      }
    }

    final formatted = buffer.toString();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: _textOffset(formatted, base),
        extentOffset: _textOffset(formatted, extent),
      ),
    );
  }
}

DateTime? parseBirthDate(String text) {
  if (!RegExp(r'^\d{2}\.\d{2}\.\d{4}$').hasMatch(text)) {
    return null;
  }

  final parts = text.split('.').map(int.parse).toList();

  final day = parts[0];
  final month = parts[1];
  final year = parts[2];

  if (year < 1 ||
      month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31) {
    return null;
  }

  final date = DateTime(year, month, day);

  if (date.year != year ||
      date.month != month ||
      date.day != day) {
    return null;
  }

  return date;
}

String? validateBirthDate(String? value) {
    final text = value ?? '';

    if (text.isEmpty) return null;

    final date = parseBirthDate(text);

    if (date == null) {
      return 'Введите корректную дату рождения';
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final earliest = DateTime(
      now.year - 120,
      now.month,
      now.day,
    );

    if (date.isAfter(today)) {
      return 'Дата рождения не может быть в будущем';
    }

    if (date.isBefore(earliest)) {
      return 'Укажите действительную дату рождения';
    }

    return null;
  }

String? birthDateForApi(String value) {
  final date = parseBirthDate(value);

  if (date == null) return null;

  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}