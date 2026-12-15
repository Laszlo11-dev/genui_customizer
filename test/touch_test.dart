import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genui_customizer/genui_customizer.dart';

void main() {
  final textContract = TouchContract(
    catalogId: BasicCatalog.v1_0Id,
    componentType: 'Text',
    properties: [
      const TouchProperty(
        name: 'variant',
        label: 'Text style',
        kind: TouchValueKind.choice,
        choices: ['body', 'caption'],
      ),
    ],
  );

  test('deleting a surface clears its local undo history', () {
    final touch = GenUiTouchController(contracts: [textContract]);
    final processor = MessageProcessor<ComponentImplementation>(
      catalogs: [touch.decorateCatalog(basicCatalog())],
    );
    touch.attachProcessor(processor);
    addTearDown(touch.dispose);
    addTearDown(processor.dispose);
    touch.processAgentMessages([
      {
        'version': '1.0',
        'createSurface': {'surfaceId': 'one', 'catalogId': BasicCatalog.v1_0Id},
      },
      {
        'version': '1.0',
        'updateComponents': {
          'surfaceId': 'one',
          'components': [
            {'id': 'text', 'component': 'Text', 'text': 'Hello'},
          ],
        },
      },
    ]);
    touch.select(
      const TouchSelection(
        surfaceId: 'one',
        componentId: 'text',
        catalogId: BasicCatalog.v1_0Id,
        componentType: 'Text',
        instanceId: 'text',
        dataPath: '',
      ),
    );
    touch.edit('variant', 'caption');
    expect(touch.canUndo, isTrue);

    touch.processAgentMessages({
      'version': '1.0',
      'deleteSurface': {'surfaceId': 'one'},
    });
    expect(touch.canUndo, isFalse);
    expect(touch.selection, isNull);
  });

  testWidgets('same-ID components on two surfaces are edited independently', (
    tester,
  ) async {
    final touch = _attachTouch(
      [textContract],
      roleFor: (selection, _) {
        return selection.surfaceId;
      },
    );
    final first = _root('first');
    final second = _root('second');
    TouchProfile? persisted;
    touch.useConfigurations(
      remote: const TouchProfile.empty(),
      local: const TouchProfile.empty(),
      editRemote: false,
      saveEditedProfile: (profile) async => persisted = profile,
    );
    touch.processAgentMessages([
      _create('first'),
      _update('first', [_text('root', 'First', variant: 'caption')]),
      _create('second'),
      _update('second', [_text('root', 'Second')]),
    ]);

    expect(touch.select(second), isTrue);
    await tester.pumpWidget(
      MaterialApp(
        home: GenUiTouchStudio(controller: touch, surfaceId: 'first'),
      ),
    );
    final firstRow = find.widgetWithText(ListTile, 'root');
    expect(tester.widget<ListTile>(firstRow).selected, isFalse);
    expect(
      find.text('Select a component to edit its appearance.'),
      findsOneWidget,
    );

    touch.edit('variant', 'caption');
    touch.undo();
    expect(touch.component(second)?['variant'], 'body');
    touch.redo();
    expect(touch.component(second)?['variant'], 'caption');
    touch.setRoleDefaultForSelection('variant');
    await touch.save();
    expect(persisted?.roles.values.single, {'variant': 'caption'});
    expect(persisted?.roles.keys.single, endsWith('\u0000second'));
    touch.edit('variant', 'body');
    touch.setRoleDefaultForSelection('variant');
    touch.discardGalleryChanges();
    expect(touch.profile, same(persisted));
    expect(touch.component(first)?['variant'], 'caption');
    expect(touch.component(first)?['text'], 'First');
  });

  test('a reused ID with a different type cannot receive a stale edit', () {
    final columnContract = TouchContract(
      catalogId: BasicCatalog.v1_0Id,
      componentType: 'Column',
      properties: const [],
    );
    final touch = _attachTouch([textContract, columnContract]);
    final first = _root('first');
    final second = _root('second', type: 'Column');
    final staleSecond = _root('second');
    touch.processAgentMessages([
      _create('first'),
      _update('first', [_text('root', 'First')]),
      _create('second'),
      _update('second', [
        {
          'id': 'root',
          'component': 'Column',
          'children': ['child'],
        },
        _text('child', 'Second'),
      ]),
    ]);
    expect(touch.select(first), isTrue);
    expect(touch.select(staleSecond), isFalse);
    expect(touch.selection, isNull);
    expect(touch.component(staleSecond), isNull);
    expect(() => touch.edit('variant', 'caption'), throwsStateError);
    expect(touch.component(first)?['variant'], 'body');
    expect(touch.select(second), isTrue);
    expect(touch.component(second)?['children'], ['child']);

    touch.processAgentMessages(
      _update('second', [_text('root', 'Replacement')]),
    );
    expect(touch.selection, isNull);
    expect(touch.component(staleSecond)?['text'], 'Replacement');
  });

  test(
    'streamed component deltas only invalidate the history they replace',
    () {
      final touch = _attachTouch([textContract]);
      final first = _root('first');
      final second = _root('second');
      touch.processAgentMessages([
        _create('first'),
        _update('first', [
          _text('root', 'First'),
          _text('detail', 'Old detail'),
        ]),
        _create('second'),
        _update('second', [_text('root', 'Second')]),
      ]);

      touch.select(first);
      touch.edit('variant', 'caption');
      touch.select(second);
      touch.edit('variant', 'caption');
      touch.undo();
      touch.processAgentMessages([
        _update('first', [_text('detail', 'New detail')]),
        {
          'version': '1.0',
          'updateDataModel': {
            'surfaceId': 'second',
            'path': '/name',
            'value': 'Streamed data',
          },
        },
      ]);
      expect(touch.component(first)?['variant'], 'caption');
      expect(touch.canRedo, isTrue);
      touch.redo();
      expect(touch.component(second)?['variant'], 'caption');
      touch.undo();

      touch.processAgentMessages(
        _update('second', [_text('root', 'Agent reply')]),
      );
      expect(touch.canRedo, isFalse);
      expect(touch.canUndo, isTrue);
      touch.undo();
      expect(touch.component(first)?['variant'], 'body');
      touch.redo();
      expect(touch.component(first)?['variant'], 'caption');
      expect(touch.component(second)?['text'], 'Agent reply');

      touch.edit('variant', 'caption');
      touch.undo();
      touch.undo();
      touch.select(first);
      touch.processAgentMessages([
        {
          'version': '1.0',
          'deleteSurface': {'surfaceId': 'first'},
        },
        _create('first'),
        _update('first', [_text('root', 'New surface')]),
      ]);
      expect(touch.selection, isNull);
      expect(touch.canUndo, isFalse);
      expect(touch.canRedo, isTrue);
      touch.redo();
      expect(touch.component(second)?['variant'], 'caption');
      expect(touch.component(first)?['variant'], 'body');
      expect(touch.canRedo, isFalse);
    },
  );

  testWidgets('Studio validates Boolean, text, and numeric controls', (
    tester,
  ) async {
    const catalogId = 'https://example.com/appearance.json';
    const componentType = 'Appearance';
    final definition = Catalog.fromJson({
      'catalogId': catalogId,
      'protocolVersion': '1.0',
      'components': {
        componentType: {
          'type': 'object',
          'properties': {
            'visible': {'type': 'boolean'},
            'accent': {
              'type': ['boolean', 'null'],
            },
            'label': {
              'type': ['string', 'null'],
            },
            'scale': {'type': 'number', 'maximum': 10},
          },
          'required': ['visible', 'scale'],
        },
      },
    });
    final catalog = CatalogImplementation(
      id: catalogId,
      protocolVersion: A2uiProtocolVersion.v1_0,
      components: [
        ComponentImplementation(
          name: componentType,
          schema: definition.components[componentType]!.schema,
          builder: (_, _, _, _) => const SizedBox.shrink(),
        ),
      ],
    );
    final contract = TouchContract(
      catalogId: catalogId,
      componentType: componentType,
      properties: const [
        TouchProperty(
          name: 'visible',
          label: 'Visible',
          kind: TouchValueKind.boolean,
        ),
        TouchProperty(
          name: 'accent',
          label: 'Accent',
          kind: TouchValueKind.boolean,
          allowNull: true,
        ),
        TouchProperty(
          name: 'label',
          label: 'Label',
          kind: TouchValueKind.text,
          allowNull: true,
          maximumLength: 3,
        ),
        TouchProperty(
          name: 'scale',
          label: 'Scale',
          kind: TouchValueKind.number,
        ),
      ],
    );
    final touch = _attachTouch(
      [contract],
      catalog: catalog,
      reportErrorsOnly: true,
    );
    touch.processAgentMessages([
      _create('preview', catalogId: catalogId),
      _update('preview', [
        {
          'id': 'root',
          'component': componentType,
          'visible': false,
          'label': 'One',
          'scale': 1,
        },
      ]),
      _create('other', catalogId: catalogId),
      _update('other', [
        {'id': 'root', 'component': componentType, 'visible': true, 'scale': 3},
      ]),
    ]);
    const selected = TouchSelection(
      surfaceId: 'preview',
      componentId: 'root',
      catalogId: catalogId,
      componentType: componentType,
      instanceId: 'root',
      dataPath: '',
    );
    touch.select(selected);
    Object? value(String name) => touch.component(selected)?[name];
    Finder input(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GenUiTouchStudio(controller: touch, surfaceId: 'preview'),
      ),
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    expect(value('visible'), isTrue);
    await tester.tap(find.text('Not set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Off').last);
    await tester.pumpAndSettle();
    expect(value('accent'), isFalse);
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not set').last);
    await tester.pumpAndSettle();
    expect(touch.component(selected), containsPair('accent', null));

    await tester.enterText(input('Label'), 'Long');
    await tester.pump();
    expect(find.text('Use at most 3 characters'), findsOneWidget);
    expect(value('label'), 'One');
    expect(() => touch.edit('label', 'Long'), throwsFormatException);
    await tester.enterText(input('Label'), '');
    await tester.pump();
    expect(value('label'), '');
    await tester.tap(find.byTooltip('Clear Label value'));
    await tester.pump();
    expect(touch.component(selected), containsPair('label', null));
    touch.undo();
    expect(value('label'), '');
    touch.redo();
    expect(value('label'), isNull);
    await tester.pump();

    for (final draft in ['-', '2.', 'NaN', 'Infinity', '1e999']) {
      await tester.enterText(input('Scale'), draft);
      await tester.pump();
      expect(find.text('Enter a finite number'), findsOneWidget);
      expect(value('scale'), 1);
    }
    await tester.enterText(input('Scale'), '11');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Value does not fit the component'), findsOneWidget);
    expect(value('scale'), 1);
    await tester.enterText(input('Scale'), '-0.50');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(value('scale'), -0.5);
    expect(tester.widget<TextField>(input('Scale')).controller?.text, '-0.50');
    expect(find.byTooltip('Clear Scale value'), findsNothing);
    expect(() => touch.edit('scale', null), throwsFormatException);
    expect(() => touch.edit('scale', double.nan), throwsFormatException);
    touch.undo();
    expect(value('scale'), 1);
    touch.undo();
    expect(value('label'), '');
    await tester.pump();

    await tester.enterText(input('Scale'), '2');
    const other = TouchSelection(
      surfaceId: 'other',
      componentId: 'root',
      catalogId: catalogId,
      componentType: componentType,
      instanceId: 'root',
      dataPath: '',
    );
    expect(touch.select(other), isTrue);
    await tester.pump(const Duration(milliseconds: 400));
    expect(value('scale'), 1);
    expect(touch.component(other)?['scale'], 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('runtime edit and Gallery default use the A2UI v1 processor', (
    tester,
  ) async {
    final touch = GenUiTouchController(
      contracts: [textContract],
      roleFor: (_, _) => 'sample-text',
    );
    final catalog = touch.decorateCatalog(basicCatalog());
    final processor = MessageProcessor<ComponentImplementation>(
      catalogs: [catalog],
    );
    touch.attachProcessor(processor);
    addTearDown(touch.dispose);
    addTearDown(processor.dispose);

    touch.setGalleryDefault(textContract, 'variant', 'caption');
    touch.processAgentMessages([
      {
        'version': '1.0',
        'createSurface': {'surfaceId': 'one', 'catalogId': catalog.id},
      },
      {
        'version': '1.0',
        'updateComponents': {
          'surfaceId': 'one',
          'components': [
            {'id': 'root', 'component': 'Text', 'text': 'Hello'},
          ],
        },
      },
    ]);
    final selected = TouchSelection(
      surfaceId: 'one',
      componentId: 'root',
      catalogId: catalog.id,
      componentType: 'Text',
      instanceId: 'root',
      dataPath: '',
    );
    expect(touch.component(selected)?['variant'], 'caption');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: A2uiSurface(surface: processor.model.getSurface('one')!),
        ),
      ),
    );
    expect(find.text('Hello'), findsOneWidget);
    touch.select(selected);
    touch.edit('variant', 'body');
    expect(touch.component(selected)?['variant'], 'body');
    touch.undo();
    expect(touch.component(selected)?['variant'], 'caption');
    touch.redo();
    expect(touch.component(selected)?['variant'], 'body');
    touch.setRoleDefaultForSelection('variant');
    touch.processAgentMessages({
      'version': '1.0',
      'updateComponents': {
        'surfaceId': 'one',
        'components': [
          {'id': 'another', 'component': 'Text', 'text': 'Again'},
        ],
      },
    });
    expect(
      touch.component(
        const TouchSelection(
          surfaceId: 'one',
          componentId: 'another',
          catalogId: BasicCatalog.v1_0Id,
          componentType: 'Text',
          instanceId: 'another',
          dataPath: '',
        ),
      )?['variant'],
      'body',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GenUiTouchStudio(controller: touch, surfaceId: 'one'),
      ),
    );
    expect(find.text('GenUI Touch'), findsOneWidget);
    await tester.tap(find.text('body'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('caption').last);
    await tester.pumpAndSettle();
    expect(touch.component(selected)?['variant'], 'caption');
    touch.undo();
    await tester.pump();
    expect(touch.component(selected)?['variant'], 'body');
    final undoFinder = find.ancestor(
      of: find.byTooltip('Undo'),
      matching: find.byType(IconButton),
    );
    final undoButton = tester.widget<IconButton>(undoFinder);
    expect(
      undoButton.style?.foregroundColor?.resolve({WidgetState.disabled}),
      Colors.white.withValues(alpha: 0.38),
    );
    await tester.tap(find.byKey(const Key('genui-studio-menu')));
    await tester.pumpAndSettle();
    expect(find.text('About'), findsOneWidget);
    expect(find.text('GenUI debug'), findsOneWidget);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Make generated UI your own.'), findsOneWidget);
    expect(find.text('pub.dev package'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('genui-studio-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GenUI debug'));
    await tester.pumpAndSettle();
    expect(find.textContaining('"surfaceId": "one"'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pump();
    expect(find.textContaining('Default appearance'), findsOneWidget);
  });

  test('bound values cannot be edited and profile format is validated', () {
    const color = TouchProperty(
      name: 'backgroundColor',
      label: 'Background color',
      kind: TouchValueKind.color,
    );
    expect(color.accepts('#4F46E5'), isTrue);
    expect(color.accepts('#804F46E5'), isTrue);
    expect(color.accepts('not a color'), isFalse);
    expect(
      () => TouchProfile.fromJson({'formatVersion': 1}),
      throwsFormatException,
    );
    expect(
      TouchProfile.fromJson(TouchProfile().toJson()).toJson()['formatVersion'],
      2,
    );
  });

  test('profile owns its rules and exposes immutable maps', () {
    final nested = <String, Object?>{
      'colors': <Object?>['blue'],
    };
    final values = <String, Object?>{'variant': 'body', 'extra': nested};
    final defaults = <String, Map<String, Object?>>{
      'catalog\u0000Text': values,
    };
    final profile = TouchProfile(defaults: defaults);
    values['variant'] = 'caption';
    (nested['colors']! as List<Object?>).add('red');
    defaults.clear();

    expect(profile.defaults['catalog\u0000Text']?['variant'], 'body');
    final frozen = profile.defaults['catalog\u0000Text']?['extra'] as Map;
    expect(frozen['colors'], ['blue']);
    expect(() => (frozen['colors'] as List).add('red'), throwsUnsupportedError);
    expect(() => profile.defaults.clear(), throwsUnsupportedError);
    expect(
      () => profile.defaults['catalog\u0000Text']!['variant'] = 'caption',
      throwsUnsupportedError,
    );
  });
}

GenUiTouchController _attachTouch(
  List<TouchContract> contracts, {
  CatalogImplementation? catalog,
  TouchRoleResolver? roleFor,
  bool reportErrorsOnly = false,
}) {
  final touch = GenUiTouchController(contracts: contracts, roleFor: roleFor);
  final processor = MessageProcessor<ComponentImplementation>(
    catalogs: [touch.decorateCatalog(catalog ?? basicCatalog())],
    reportErrorsOnly: reportErrorsOnly,
  );
  touch.attachProcessor(processor);
  addTearDown(touch.dispose);
  addTearDown(processor.dispose);
  return touch;
}

TouchSelection _root(String surfaceId, {String type = 'Text'}) =>
    TouchSelection(
      surfaceId: surfaceId,
      componentId: 'root',
      catalogId: BasicCatalog.v1_0Id,
      componentType: type,
      instanceId: 'root',
      dataPath: '',
    );

Map<String, Object?> _create(String surfaceId, {String? catalogId}) => {
  'version': '1.0',
  'createSurface': {
    'surfaceId': surfaceId,
    'catalogId': catalogId ?? BasicCatalog.v1_0Id,
  },
};

Map<String, Object?> _update(
  String surfaceId,
  List<Map<String, Object?>> widgets,
) => {
  'version': '1.0',
  'updateComponents': {'surfaceId': surfaceId, 'components': widgets},
};

Map<String, Object?> _text(String id, String text, {String variant = 'body'}) =>
    {'id': id, 'component': 'Text', 'text': text, 'variant': variant};
