import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

import 'touch.dart';
import 'color_field.dart';

/// Host-supplied live component preview for a Gallery entry.
typedef TouchGalleryPreview = Widget Function(
  BuildContext context,
  TouchContract contract,
  Map<String, Object?> values,
);

/// Runtime editor for an A2UI surface and its reusable component defaults.
///
/// Mount this in the host app and open it from [GenUiTouchController.onStudioRequested].
/// The Gallery is available to users of the running app, not only developers.
class GenUiTouchStudio extends StatefulWidget {
  const GenUiTouchStudio({
    super.key,
    required this.controller,
    required this.surfaceId,
    this.galleryPreview,
    this.galleryOnly = false,
    this.colorPalette,
    this.onGalleryChanged,
    this.onMove,
    this.onMoveEnd,
    this.onClose,
  });

  final GenUiTouchController controller;
  final String surfaceId;
  final TouchGalleryPreview? galleryPreview;
  final bool galleryOnly;

  /// Optional colors offered by color fields. Existing values remain visible.
  final List<TouchColorSwatch>? colorPalette;
  final VoidCallback? onGalleryChanged;
  final GestureDragUpdateCallback? onMove;
  final VoidCallback? onMoveEnd;
  final VoidCallback? onClose;

  @override
  State<GenUiTouchStudio> createState() => _GenUiTouchStudioState();
}

class _GenUiTouchStudioState extends State<GenUiTouchStudio> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int tab = 0;
  TouchContract? galleryContract;
  TouchSelection? _lastSelection;
  double splitFraction = 0.42;

  @override
  void initState() {
    super.initState();
    _lastSelection = widget.controller.selection;
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(GenUiTouchStudio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _lastSelection = widget.controller.selection;
      galleryContract = null;
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    final selection = widget.controller.selection;
    if (!identical(selection, _lastSelection)) {
      if (widget.galleryOnly && selection == null) {
        final previous = _lastSelection;
        if (previous != null) {
          galleryContract ??= widget.controller.contractFor(previous);
        }
      }
      _lastSelection = selection;
      if (widget.galleryOnly && selection == null) return;
      setState(() {
        galleryContract = null;
      });
    }
  }

  void _closeDrawer() {
    if (_scaffoldKey.currentState?.isDrawerOpen == true) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final collapseTree = constraints.maxWidth < 700;
        final toolbarIconStyle = IconButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.38),
        );
        return AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) => Scaffold(
            key: _scaffoldKey,
            backgroundColor: Colors.white,
            drawer: collapseTree
                ? Drawer(
                    backgroundColor: Colors.white,
                    width: min(360, constraints.maxWidth - 48),
                    child: SafeArea(
                      child: Column(
                        children: [
                          ListTile(
                            title: Text(
                              widget.galleryOnly || tab == 1
                                  ? 'Component types'
                                  : 'Components',
                            ),
                            trailing: IconButton(
                              tooltip: 'Close component list',
                              onPressed: _closeDrawer,
                              icon: const Icon(Icons.close),
                            ),
                          ),
                          Expanded(
                            child: widget.galleryOnly || tab == 1
                                ? _galleryList(showHeading: false)
                                : _componentList(showHeading: false),
                          ),
                        ],
                      ),
                    ),
                  )
                : null,
            appBar: AppBar(
              toolbarHeight: 48,
              backgroundColor: const Color(0xFF151D2B),
              foregroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              iconTheme: const IconThemeData(color: Colors.white),
              actionsIconTheme: const IconThemeData(color: Colors.white),
              titleTextStyle: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
              titleSpacing: compact ? 0 : null,
              leading: widget.onClose == null
                  ? null
                  : IconButton(
                      key: const Key('genui-studio-close'),
                      tooltip: 'Close editor',
                      style: toolbarIconStyle,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close),
                    ),
              title: MouseRegion(
                cursor: widget.onMove == null
                    ? MouseCursor.defer
                    : SystemMouseCursors.move,
                child: GestureDetector(
                  key: const Key('genui-studio-drag'),
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: widget.onMove,
                  onPanEnd: widget.onMoveEnd == null
                      ? null
                      : (_) => widget.onMoveEnd!(),
                  child: SizedBox(
                    height: 48,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: compact
                          ? const Text(
                              'GenUI Touch',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 20,
                                  color: const Color(0xFF9DABFF),
                                ),
                                const SizedBox(width: 12),
                                const Text('GenUI Touch'),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              actions: [
                if (collapseTree)
                  IconButton(
                    key: const Key('genui-studio-open-components'),
                    tooltip: widget.galleryOnly || tab == 1
                        ? 'Open component types'
                        : 'Open components',
                    style: toolbarIconStyle,
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                    icon: const Icon(Icons.menu),
                  ),
                if (!compact && !widget.galleryOnly) ...[
                  IconButton(
                    tooltip: 'Undo',
                    style: toolbarIconStyle,
                    onPressed: widget.controller.canUndo
                        ? widget.controller.undo
                        : null,
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: 'Redo',
                    style: toolbarIconStyle,
                    onPressed: widget.controller.canRedo
                        ? widget.controller.redo
                        : null,
                    icon: const Icon(Icons.redo),
                  ),
                ],
                if (!compact) ...[
                  IconButton(
                    tooltip: 'Save profile',
                    style: toolbarIconStyle,
                    onPressed:
                        !widget.controller.canPersist ||
                            !widget.controller.hasUnsavedProfileChanges
                        ? null
                        : () => _saveProfile(context),
                    icon: const Icon(Icons.save_outlined),
                  ),
                ],
                PopupMenuButton<String>(
                  key: const Key('genui-studio-menu'),
                  tooltip: 'GenUI Touch menu',
                  onSelected: (action) {
                    switch (action) {
                      case 'about':
                        showAboutDialog(
                          context: context,
                          applicationName: 'GenUI Touch',
                          children: [
                            const Text('Make generated UI your own.'),
                            const SizedBox(height: 12),
                            Link(
                              uri: Uri.https(
                                'pub.dev',
                                '/packages/genui_customizer',
                              ),
                              target: LinkTarget.blank,
                              builder: (context, followLink) => Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: followLink,
                                  icon: const Icon(Icons.open_in_new),
                                  label: const Text('pub.dev package'),
                                ),
                              ),
                            ),
                          ],
                        );
                      case 'debug':
                        _showDebug(context);
                      case 'undo':
                        widget.controller.undo();
                      case 'redo':
                        widget.controller.redo();
                      case 'save':
                        _saveProfile(context);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'debug',
                      child: Text('GenUI debug'),
                    ),
                    const PopupMenuItem(value: 'about', child: Text('About')),
                    if (compact) ...[
                      const PopupMenuDivider(),
                      if (!widget.galleryOnly) ...[
                        PopupMenuItem(
                          value: 'undo',
                          enabled: widget.controller.canUndo,
                          child: const Text('Undo'),
                        ),
                        PopupMenuItem(
                          value: 'redo',
                          enabled: widget.controller.canRedo,
                          child: const Text('Redo'),
                        ),
                      ],
                      PopupMenuItem(
                        value: 'save',
                        enabled:
                            widget.controller.canPersist &&
                            widget.controller.hasUnsavedProfileChanges,
                        child: const Text('Save profile'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            body: widget.galleryOnly
                ? _gallery(context)
                : DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        TabBar(
                          tabs: const [
                            Tab(text: 'Surface'),
                            Tab(text: 'Gallery'),
                          ],
                          onTap: (value) => setState(() => tab = value),
                        ),
                        Expanded(
                          child: tab == 0
                              ? _surface(context)
                              : _gallery(context),
                        ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Future<void> _saveProfile(BuildContext context) async {
    try {
      await widget.controller.save();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Appearance saved')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  void _showDebug(BuildContext context) {
    final surface = widget.controller.processor.model.getSurface(
      widget.surfaceId,
    );
    final data = {
      'surfaceId': widget.surfaceId,
      'components': [
        if (surface != null)
          for (final component in surface.componentsModel.all)
            component.toJson(),
      ],
      'selectedComponent': widget.controller.selection?.componentId,
      'profile': widget.controller.profile.toJson(),
      'revision': widget.controller.revision,
      'error': widget.controller.error,
    };
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('GenUI debug'),
        content: SizedBox(
          width: 760,
          height: 520,
          child: SingleChildScrollView(
            child: SelectableText(
              const JsonEncoder.withIndent('  ').convert(data),
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _surface(BuildContext context) {
    final surface = widget.controller.processor.model.getSurface(
      widget.surfaceId,
    );
    if (surface == null) {
      return const Center(child: Text('Surface unavailable'));
    }
    final selected = widget.controller.selection;
    final contract = selected?.surfaceId == widget.surfaceId
        ? widget.controller.contractFor(selected!)
        : null;
    final selectedValues = selected == null
        ? const <String, Object?>{}
        : widget.controller.component(selected) ?? const <String, Object?>{};
    final role = selected == null
        ? null
        : widget.controller.roleFor?.call(selected, selectedValues);
    final editor = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.controller.configurationLabel case final label?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(label, style: Theme.of(context).textTheme.labelLarge),
          ),
        if (contract != null && selected != null) ...[
          Text(
            '${selected.componentType} · ${selected.componentId}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (role != null && role.isNotEmpty)
            Text(
              'The bookmark beside a value reuses it for "$role" when this surface is regenerated. Press Save profile to keep it after restart.',
            ),
          _propertyList(
            contract,
            selectedValues,
            (name, value) {
              if (identical(widget.controller.selection, selected)) {
                widget.controller.edit(name, value);
              }
            },
            selection: selected,
            saveRole: role != null && role.isNotEmpty
                ? widget.controller.setRoleDefaultForSelection
                : null,
            roleLabel: role,
          ),
        ] else
          const Text('Select a component to edit its appearance.'),
      ],
    );
    return _split(_componentList(), editor);
  }

  Widget _componentList({bool showHeading = true}) {
    final surface = widget.controller.processor.model.getSurface(
      widget.surfaceId,
    );
    if (surface == null) return const SizedBox.shrink();
    final selected = widget.controller.selection;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (showHeading)
          const Text('Components', style: TextStyle(fontSize: 18)),
        for (final component in surface.componentsModel.all)
          if (_contractFor(surface, component) case final matching?)
            ListTile(
              title: Text(component.type),
              subtitle: Text(component.id),
              selected:
                  selected?.surfaceId == surface.id &&
                  selected?.componentId == component.id,
              onTap: () {
                widget.controller.select(
                  TouchSelection(
                    surfaceId: surface.id,
                    componentId: component.id,
                    catalogId: matching.catalogId,
                    componentType: component.type,
                    instanceId: component.id,
                    dataPath: '',
                  ),
                );
                _closeDrawer();
              },
            ),
      ],
    );
  }

  TouchContract? _contractFor(
    SurfaceModel<ComponentImplementation> surface,
    ComponentModel component,
  ) {
    final catalogId = component.catalog ?? surface.defaultCatalog?.id;
    if (catalogId == null) return null;
    for (final contract in widget.controller.contracts) {
      if (contract.catalogId == catalogId &&
          contract.componentType == component.type) {
        return contract;
      }
    }
    return null;
  }

  Widget _gallery(BuildContext context) {
    final contracts = widget.controller.contracts.toList();
    final selected = widget.controller.selection;
    final selectedContract = selected == null
        ? null
        : widget.controller.contractFor(selected);
    final current =
        galleryContract ??
        selectedContract ??
        (contracts.isEmpty ? null : contracts.first);
    if (current == null) {
      return const Center(child: Text('No editable components'));
    }
    final key = '${current.catalogId}\u0000${current.componentType}';
    final defaults =
        widget.controller.profile.defaults[key] ?? const <String, Object?>{};
    final displayValues = <String, Object?>{};
    if (widget.galleryOnly) {
      final surface = widget.controller.processor.model.getSurface(
        widget.surfaceId,
      );
      if (surface != null) {
        for (final component in surface.componentsModel.all) {
          if (component.type == current.componentType &&
              (component.catalog ?? surface.defaultCatalog?.id) ==
                  current.catalogId) {
            displayValues.addAll(component.toJson().cast<String, Object?>());
            break;
          }
        }
      }
    }
    displayValues.addAll(defaults);
    final editor = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.galleryPreview case final preview?)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: preview(context, current, defaults),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          widget.galleryOnly
              ? 'Appearance for all ${current.componentType} components'
              : 'Default appearance for new ${current.componentType} components',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (widget.galleryOnly) ...[
          const SizedBox(height: 8),
          const Text(
            'Changing a value updates every current and future component of this type. Save to keep it after restart.',
          ),
        ],
        _propertyList(
          current,
          displayValues,
          (name, value) {
            widget.controller.setGalleryDefault(current, name, value);
            widget.onGalleryChanged?.call();
          },
          overridden: defaults.keys.toSet(),
          reset: (name) {
            widget.controller.removeGalleryDefault(current, name);
            widget.onGalleryChanged?.call();
          },
        ),
        if (defaults.isNotEmpty)
          TextButton.icon(
            onPressed: () {
              widget.controller.clearGalleryDefaults(current);
              widget.onGalleryChanged?.call();
            },
            icon: const Icon(Icons.restart_alt),
            label: Text('Restore original ${current.componentType} appearance'),
          ),
        TextButton(
          onPressed: widget.controller.hasUnsavedProfileChanges
              ? () {
                  widget.controller.discardGalleryChanges();
                  widget.onGalleryChanged?.call();
                }
              : null,
          child: const Text('Discard unsaved defaults'),
        ),
      ],
    );
    return _split(_galleryList(), editor);
  }

  Widget _galleryList({bool showHeading = true}) {
    final contracts = widget.controller.contracts.toList();
    final selected = widget.controller.selection;
    final current =
        galleryContract ??
        (selected == null ? null : widget.controller.contractFor(selected)) ??
        (contracts.isEmpty ? null : contracts.first);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (showHeading)
          Text(
            widget.galleryOnly ? 'Component types' : 'Editable components',
            style: const TextStyle(fontSize: 18),
          ),
        for (final contract in contracts)
          ListTile(
            title: Text(contract.componentType),
            subtitle: Text(
              contract.catalogId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            selected: identical(contract, current),
            onTap: () {
              setState(() => galleryContract = contract);
              _closeDrawer();
            },
          ),
      ],
    );
  }

  Widget _split(Widget left, Widget right) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 700) {
        return right;
      }
      final available = constraints.maxWidth - 12;
      return Row(
        children: [
          SizedBox(width: available * splitFraction, child: left),
          MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            child: GestureDetector(
              key: const Key('genui-studio-splitter'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (details) => setState(() {
                splitFraction = (splitFraction + details.delta.dx / available)
                    .clamp(0.25, 0.7);
              }),
              child: SizedBox(
                width: 12,
                height: double.infinity,
                child: Center(
                  child: VerticalDivider(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: right),
        ],
      );
    },
  );

  Widget _propertyList(
    TouchContract contract,
    Map<String, Object?> values,
    void Function(String, Object?) change, {
    TouchSelection? selection,
    void Function(String)? saveRole,
    String? roleLabel,
    Set<String> overridden = const {},
    void Function(String)? reset,
  }) => Column(
    key: ValueKey((
      widget.controller,
      contract,
      selection?.surfaceId,
      selection?.componentId,
    )),
    children: [
      for (final property in contract.properties.values)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: saveRole == null && reset == null
              ? _field(property, values[property.name], change)
              : Row(
                  children: [
                    Expanded(
                      child: _field(
                        property,
                        values[property.name],
                        change,
                        onReset:
                            reset != null && overridden.contains(property.name)
                            ? () => reset(property.name)
                            : null,
                      ),
                    ),
                    if (saveRole != null)
                      IconButton(
                        tooltip:
                            'Reuse ${property.label} for "$roleLabel" on new surfaces',
                        onPressed: property.accepts(values[property.name])
                            ? () => saveRole(property.name)
                            : null,
                        icon: const Icon(Icons.bookmark_add_outlined),
                      ),
                    if (reset != null && overridden.contains(property.name))
                      IconButton(
                        tooltip: 'Restore original ${property.label}',
                        onPressed: () => reset(property.name),
                        icon: const Icon(Icons.restart_alt),
                      ),
                  ],
                ),
        ),
    ],
  );

  Widget _field(
    TouchProperty property,
    Object? value,
    void Function(String, Object?) change, {
    VoidCallback? onReset,
  }) {
    if (value is Map &&
        (value.containsKey('@path') || value.containsKey('@call'))) {
      return ListTile(
        title: Text(property.label),
        subtitle: const Text('Bound value'),
      );
    }
    switch (property.kind) {
      case TouchValueKind.choice:
        return DropdownButtonFormField<String>(
          key: ValueKey('${property.name}:$value'),
          initialValue: value is String && property.choices.contains(value)
              ? value
              : null,
          decoration: InputDecoration(labelText: property.label),
          items: [
            for (final choice in property.choices)
              DropdownMenuItem(value: choice, child: Text(choice)),
          ],
          onChanged: (next) => change(property.name, next),
        );
      case TouchValueKind.boolean:
        if (property.allowNull) {
          final current = switch (value) {
            true => _OptionalBoolean.enabled,
            false => _OptionalBoolean.disabled,
            _ => _OptionalBoolean.unset,
          };
          return DropdownButtonFormField<_OptionalBoolean>(
            key: ValueKey((property.name, current)),
            initialValue: current,
            decoration: InputDecoration(labelText: property.label),
            items: [
              for (final option in _OptionalBoolean.values)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: (option) {
              if (option != null) change(property.name, option.value);
            },
          );
        }
        return SwitchListTile(
          title: Text(property.label),
          value: value == true,
          onChanged: (next) => change(property.name, next),
        );
      case TouchValueKind.color:
        return TouchColorField(
          name: property.name,
          label: property.label,
          value: value is String ? value : null,
          palette: widget.colorPalette,
          onChanged: (next) => change(property.name, next),
          onReset: onReset,
        );
      case TouchValueKind.text:
      case TouchValueKind.number:
        return _LiveValueField(
          key: ValueKey(property.name),
          property: property,
          value: value,
          change: change,
        );
    }
  }
}

enum _OptionalBoolean {
  unset('Not set', null),
  enabled('On', true),
  disabled('Off', false);

  const _OptionalBoolean(this.label, this.value);
  final String label;
  final bool? value;
}

class _LiveValueField extends StatefulWidget {
  const _LiveValueField({
    super.key,
    required this.property,
    required this.value,
    required this.change,
  });

  final TouchProperty property;
  final Object? value;
  final void Function(String, Object?) change;

  @override
  State<_LiveValueField> createState() => _LiveValueFieldState();
}

class _LiveValueFieldState extends State<_LiveValueField> {
  static const _numberPreviewDelay = Duration(milliseconds: 350);

  late final TextEditingController _controller;
  final _focus = FocusNode();
  Timer? _numberPreview;
  String? _errorText;

  bool get _isNumber => widget.property.kind == TouchValueKind.number;

  Object? _parse(String text) {
    if (!_isNumber) return text;
    return text.trimRight().endsWith('.') ? null : num.tryParse(text);
  }

  bool _commit(Object? value) {
    try {
      widget.change(widget.property.name, value);
    } on A2uiValidationError {
      _showError('Value does not fit the component');
      return false;
    }
    _showError(null);
    return true;
  }

  void _showError(String? message) {
    if (_errorText != message) setState(() => _errorText = message);
  }

  void _cancelNumberPreview() {
    _numberPreview?.cancel();
    _numberPreview = null;
  }

  void _applyNumberPreview() {
    if (_numberPreview == null) return;
    _cancelNumberPreview();
    final value = _parse(_controller.text);
    if (value != null && widget.property.accepts(value)) _commit(value);
  }

  void _onFocusChanged() {
    if (!_focus.hasFocus) _applyNumberPreview();
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value?.toString());
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(_LiveValueField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    final draft = _parse(_controller.text);
    if (draft != null && draft == widget.value) return;
    _cancelNumberPreview();
    final next = widget.value?.toString() ?? '';
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    _errorText = null;
  }

  @override
  void dispose() {
    _cancelNumberPreview();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: _controller,
    focusNode: _focus,
    decoration: InputDecoration(
      labelText: widget.property.label,
      hintText: widget.property.allowNull && widget.value == null
          ? 'Not set'
          : null,
      errorText: _errorText,
      suffixIcon: widget.property.allowNull
          ? IconButton(
              tooltip: 'Clear ${widget.property.label} value',
              icon: const Icon(Icons.clear),
              onPressed: () {
                _cancelNumberPreview();
                if (_commit(null)) _controller.clear();
              },
            )
          : null,
    ),
    keyboardType: _isNumber
        ? const TextInputType.numberWithOptions(signed: true, decimal: true)
        : TextInputType.text,
    onFieldSubmitted: _isNumber ? (_) => _applyNumberPreview() : null,
    onChanged: (text) {
      _cancelNumberPreview();
      final value = _parse(text);
      if (value == null || !widget.property.accepts(value)) {
        _showError(
          _isNumber
              ? 'Enter a finite number'
              : 'Use at most ${widget.property.maximumLength} characters',
        );
        return;
      }
      if (_isNumber) {
        _showError(null);
        _numberPreview = Timer(_numberPreviewDelay, _applyNumberPreview);
      } else {
        _commit(value);
      }
    },
  );
}
