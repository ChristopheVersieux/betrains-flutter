import 'package:flutter/material.dart';

import '../models/station.dart';
import '../services/app_services.dart';
import '../services/station_repository.dart';
import 'web_theme.dart';

/// A station name set very large, edited in place: typing filters the local
/// station list (accent-insensitive, both languages) in a dropdown.
class StationField extends StatefulWidget {
  const StationField({
    super.key,
    required this.label,
    required this.value,
    required this.onSelected,
    this.maxWidth = 520,
    this.alignEnd = false,
  });

  /// Opens the suggestions towards the left (field at the right edge).
  final bool alignEnd;

  /// Upper bound of the field width.
  final double maxWidth;

  /// "De" / "Vers" (accessibility label and hint).
  final String label;
  final StationRef value;
  final ValueChanged<StationRef> onSelected;

  @override
  State<StationField> createState() => _StationFieldState();
}

class _StationFieldState extends State<StationField> {
  late final _controller = TextEditingController(text: widget.value.name);
  final _focus = FocusNode();
  List<Station> _stations = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // The field is as wide as its text, so the route line can fill the rest.
    _controller.addListener(() => setState(() {}));
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _controller.text.length,
        );
      } else {
        // Leaving without choosing: show the current station again.
        _controller.text = widget.value.name;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final services = AppScope.of(context);
      services.stations.load(AppScope.languageOf(context)).then((list) {
        if (mounted) setState(() => _stations = list);
      });
    }
  }

  @override
  void didUpdateWidget(StationField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_focus.hasFocus) {
      _controller.text = widget.value.name;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _name(Station s) =>
      StationRepository.displayName(s, AppScope.languageOf(context));

  void _choose(Station s) {
    final ref = StationRef.fromStation(s, _name(s));
    _controller.text = ref.name;
    widget.onSelected(ref);
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = WebColors.of(context);
    var big = Theme.of(context).textTheme.displayLarge!;
    final shown = _controller.text.isEmpty ? widget.label : _controller.text;
    double measure(TextStyle style) => (TextPainter(
      text: TextSpan(text: shown, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout()).width;
    var textWidth = measure(big);
    // Long names ("Bruxelles-Aéroport-Zaventem") shrink to fit, down to 40px.
    if (textWidth + 16 > widget.maxWidth) {
      final size = (big.fontSize! * (widget.maxWidth - 16) / textWidth).clamp(
        40.0,
        big.fontSize!,
      );
      big = big.copyWith(fontSize: size);
      textWidth = measure(big);
    }
    final width = (textWidth + 16).clamp(140.0, widget.maxWidth);
    return SizedBox(
      width: width,
      child: RawAutocomplete<Station>(
        textEditingController: _controller,
        focusNode: _focus,
        displayStringForOption: _name,
        optionsBuilder: (value) {
          final q = value.text.trim();
          if (q.isEmpty || q == widget.value.name) return const <Station>[];
          return StationSearch.filter(_stations, q, nameOf: _name).take(8);
        },
        onSelected: _choose,
        fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
          controller: controller,
          focusNode: focus,
          style: big.copyWith(color: c.ink),
          cursorColor: c.ink,
          cursorWidth: 3,
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: widget.label,
            hintStyle: big.copyWith(color: c.rail),
            semanticCounterText: widget.label,
          ),
          onSubmitted: (_) => onSubmit(),
        ),
        optionsViewBuilder: (context, onSelected, options) {
          final list = options.toList();
          final align = widget.alignEnd
              ? Alignment.topRight
              : Alignment.topLeft;
          return OverflowBox(
            alignment: align,
            minWidth: 0,
            maxWidth: 440,
            child: Align(
              alignment: align,
              child: Material(
                color: c.platform,
                elevation: 6,
                borderRadius: BorderRadius.circular(6),
                child: ConstrainedBox(
                  constraints: const BoxConstraints.tightFor(width: 440)
                      .copyWith(maxHeight: 360, minHeight: 0),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final s = list[i];
                      final name = _name(s);
                      final highlighted =
                          AutocompleteHighlightedOption.of(context) == i;
                      return InkWell(
                        onTap: () => onSelected(s),
                        child: Container(
                          color: highlighted ? c.signalSoft : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (s.standardName != name)
                                Text(
                                  s.standardName,
                                  style: TextStyle(
                                    color: c.steel,
                                    fontSize: 14,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
