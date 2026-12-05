---
name: genui-customizer-integration
description: Integrate genui_customizer 0.3.x into an A2UI v1.0 Flutter host for runtime visual edits and reusable appearance preferences. Use with a2ui_core 0.10.x and a2ui_flutter 0.6.x.
---

# Integrate GenUI Touch with A2UI Flutter

Read the host's catalog, `MessageProcessor`, message path, authorization, and storage boundary first. The host owns those systems and decides which users may edit and persist appearance.

1. Declare `TouchContract` entries for each editable catalog ID and component type. List only presentation literals with `TouchProperty`; the choices must be valid for the host's catalog schema. Do not allow data bindings, actions, component links, or identifiers.
   Use `TouchValueKind.color` for hex color literals when the host wants the Studio's 16-color chooser instead of text entry. Existing valid colors outside the palette still display as swatches.
2. Create one `GenUiTouchController` for the host processor. Pass the contracts, optional stable `roleFor`, and host-owned `TouchStorage`. Decorate the catalog with `controller.decorateCatalog(baseCatalog)`, construct the `MessageProcessor<ComponentImplementation>` with that catalog, then call `controller.attachProcessor(processor)`.
3. Route every incoming A2UI v1.0 agent message through `controller.processAgentMessages(...)`. Render the host processor's surface with `A2uiSurface`. The controller applies saved defaults to later component messages before the processor sees them.
   For a component from a catalog other than the surface default, put its catalog ID in the v1.0 `@catalogId` field.
4. Connect `controller.onStudioRequested` to `showGenUiTouchStudio(context: ..., controller: ..., surfaceId: ...)` and provide a visible Studio control. Decorated components support triple-click on desktop and long press on touch devices. The host disposes both controller and processor.

For a host that edits only catalog-wide defaults, open `showGenUiTouchStudio` with `galleryOnly: true`; provide `onGalleryChanged` to rebuild the current surface after a default changes or is discarded. Keep catalog decoration if triple-click and long-press should open the editor on the touched component type. Use `showSelectionOutline: false` on the controller to avoid an item-level selection border. Continue routing incoming messages through the controller so later components receive those defaults.

The [package README](https://github.com/Laszlo11-dev/genui_customizer/blob/main/README.md#integrate-with-an-a2ui-host) has a minimal setup snippet. The [Tech Reader](https://github.com/Laszlo11-dev/genui_customizer/blob/main/example/README.md) is the main runnable example with saved appearance profiles. The [chat example](https://github.com/Laszlo11-dev/genui_customizer/tree/main/examples/a2ui_flutter_chat) provides an offline mode that needs no model key. Both samples are included in the published package. The package and both samples require Flutter >=3.47.0 and Dart >=3.13.0.

## Edits and persistence

`controller.select(...)` and `controller.edit(property, value)` change an approved literal on the current surface. `undo()` and `redo()` affect local edits. Bound or computed values are rejected. Incoming agent updates that replace an edited component take precedence over its local undo history.

`setGalleryDefault(...)` stores a default for future components of a catalog type. To reuse a selected value across regenerated components, supply a stable `roleFor` and call `setRoleDefaultForSelection(property)`. `save()` persists the resulting `TouchProfile` through the host's `TouchStorage`; `load()` restores it. A local `edit()` alone does not create a reusable preference. Scope storage to the correct user or tenant and load it before processing new generated surfaces.

`showGenUiTouchStudio` stores window bounds in local shared preferences by default. This is separate from appearance storage. The optional `TouchPropertyComposer` lets a host AI service propose values; the same contract checks apply before an edit.

For an empty constant profile use `const TouchProfile.empty()`. Profiles with rules use `TouchProfile(...)`; its nested JSON values are copied and immutable.

For layered configurations, use `TouchConfigurationStore` for remote records and `TouchLocalConfigurationStore` for user records. The default `SharedPreferencesTouchRemoteStore` and `SharedPreferencesTouchLocalStore` both store data locally using `SharedPreferencesAsync`; their names do not imply a backend or authentication. `useConfigurations` applies remote appearance first, then local appearance, and `saveEditedProfile` saves the selected editing layer. A configuration also contains immutable JSON `data` owned and interpreted by the host; save complete occasion data alongside the profile when needed. Load the selected records before processing generated surfaces, and handle unsaved edits before switching contexts. The single-profile `TouchStorage` path remains available.

## Verify the host

Run analyzer, tests, and a build for the host's target platform. Exercise selection, an approved edit, undo and redo, Gallery defaults on later content, role defaults after new component IDs, and rejection of a bound value. The package's [widget test](https://github.com/Laszlo11-dev/genui_customizer/blob/main/test/touch_test.dart) and the [chat integration test](https://github.com/Laszlo11-dev/genui_customizer/blob/main/examples/a2ui_flutter_chat/test/touch_integration_test.dart) cover the basic paths.
