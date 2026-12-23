import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TunMtuPresetItem extends ConsumerWidget {
  const TunMtuPresetItem({super.key});

  String _optionLabel(AppLocalizations l, int? option) => switch (option) {
    1280 => l.mtuPresetIpv6Min,
    1400 => l.mtuPreset4gVn,
    1500 => l.mtuPresetStandard,
    9000 => l.mtuPresetJumbo,
    null => l.mtuPresetCustom,
    final value => '$value',
  };

  Future<void> _pickCustomMtu(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final l = context.appLocalizations;
    final value = await showFloatingDialog<String>(
      context: Navigator.of(context, rootNavigator: true).context,
      child: InputDialog(
        title: 'MTU',
        value: '$current',
        resetValue: '$defaultTunMtu',
        keyboardType: TextInputType.number,
        inputFormatters: [
          LengthLimitingTextInputFormatter(TextInputLimits.number),
        ],
        validator: (raw) {
          final number = int.tryParse(raw?.trim() ?? '');
          if (number == null) {
            return l.numberTip('MTU');
          }
          return number < minTunMtu || number > maxTunMtu
              ? l.numberRangeTip('MTU', '$minTunMtu', '$maxTunMtu')
              : null;
        },
      ),
    );
    if (value == null || !context.mounted) return;
    final parsed = int.tryParse(value.trim());
    if (parsed == null) return;
    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith.tun(mtu: parsed));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final mtu = ref.watch(
      patchClashConfigProvider.select((state) => state.tun.mtu),
    );
    final selected = tunMtuPresetOptions.contains(mtu) ? mtu : null;
    return ListItem<int?>.options(
      title: const Text('MTU'),
      subtitle: selected == null ? Text('$mtu') : null,
      options: const [...tunMtuPresetOptions, null],
      value: selected,
      textBuilder: (option) => _optionLabel(l, option),
      onChanged: (option) {
        if (option == null) {
          unawaited(_pickCustomMtu(context, ref, mtu));
          return;
        }
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith.tun(mtu: option));
      },
    );
  }
}
