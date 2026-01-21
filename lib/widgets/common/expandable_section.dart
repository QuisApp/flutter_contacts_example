import 'package:flutter/material.dart';

class ExpandableSection extends StatefulWidget {
  final String title;
  final List<Widget> mainFields;
  final List<Widget> additionalFields;
  final bool initiallyExpanded;
  final bool Function(int index)? isFieldVisible;

  const ExpandableSection({
    super.key,
    required this.title,
    required this.mainFields,
    required this.additionalFields,
    this.initiallyExpanded = false,
    this.isFieldVisible,
  });

  @override
  State<ExpandableSection> createState() => _ExpandableSectionState();
}

class _ExpandableSectionState extends State<ExpandableSection>
    with SingleTickerProviderStateMixin {
  late bool _expanded;
  late AnimationController _controller;
  late Animation<double> _animation;
  final Set<int> _revealed = <int>{};

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    if (_expanded) {
      _controller.value = 1.0;
    }
    for (int i = 0; i < widget.additionalFields.length; i++) {
      if (_isVisible(i)) {
        _revealed.add(i);
      }
    }
    if (_expanded) {
      for (int i = 0; i < widget.additionalFields.length; i++) {
        _revealed.add(i);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isVisible(int i) => widget.isFieldVisible?.call(i) ?? false;

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
      if (_expanded) {
        _controller.forward();
        for (int i = 0; i < widget.additionalFields.length; i++) {
          _revealed.add(i);
        }
      } else {
        _controller.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final alwaysVisible = <Widget>[];
    final expandable = <Widget>[];

    for (int i = 0; i < widget.additionalFields.length; i++) {
      if (_revealed.contains(i)) {
        alwaysVisible.add(widget.additionalFields[i]);
      } else {
        expandable.add(widget.additionalFields[i]);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 8),
          child: Text(
            widget.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade400,
            ),
          ),
        ),
        ...widget.mainFields,
        if (alwaysVisible.isNotEmpty) ...alwaysVisible,
        if (expandable.isNotEmpty && !_expanded)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InkWell(
              onTap: _toggle,
              child: Row(
                children: [
                  Text(
                    'More fields',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        if (expandable.isNotEmpty && _expanded)
          SizeTransition(
            sizeFactor: _animation,
            child: Column(children: expandable),
          ),
      ],
    );
  }
}
