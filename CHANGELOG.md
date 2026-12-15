## 0.3.3

- Keep Undo and Redo for unrelated components when A2UI messages update or delete a surface. Replacing a component supersedes its local edit history.
- Scope Studio selection and editing by surface and component ID. Reject a selection when the target's type or catalog has changed.
- Validate text lengths and finite numbers before applying Studio edits. Support clearing nullable Boolean, text, and numeric values. Wait for a short typing pause before previewing a number.
- Add regression tests for Studio editing and persistence in the Tech Reader and streamed replies in the Flutter chat example.

## 0.3.2

- Update to `a2ui_core` 0.10.x and `a2ui_flutter` 0.6.x; update the included chat example to `a2ui_agent` 0.6.x.
- Apply saved Touch appearance to v1.0 components that name a catalog with `@catalogId`, including surfaces that use more than one catalog. Continue accepting the earlier bare `catalogId` form.
- Emit canonical `@catalogId` on the Tech Reader's custom components.

## 0.3.1

- Add a current Touch Studio screenshot to the README and pub.dev screenshot gallery.
- Reduce the README video preview to 320 pixels and arrange linked screenshots in a compact, two-column gallery with 280-pixel thumbnails.
- Update the reader's one-minute tour to show appearance changes sooner, open the Studio reliably, and keep the demo controls compact on wide screens.
- Replace the narrated demo video and its README and player preview with the new portrait recording.

## 0.3.0

### Breaking API changes

- Replace `const TouchProfile()` with `const TouchProfile.empty()` for constant empty profiles; profiles with rules now use the non-const `TouchProfile(...)` constructor.
- Declare Flutter 3.47 as the minimum matching the Dart 3.13 SDK constraint. Repository development and CI use Flutter 3.47.9.

### A2UI Tech Reader

- Replace the main `example/` host with an RSS/Atom reader. Flutter owns the shell and source controls; A2UI renders news pages, sections, stories, grids, and loading, empty, and error states.
- Add Everyday, Christmas, Winter Games, and Easter editions, plus optional prompt-driven Ask AI presentation. AI changes appearance and UI headings while article content and original links remain feed-owned.
- Add remote occasion configurations and local user preferences. Save complete occasion data and apply local appearance after remote appearance; all demo records are stored on the current installation.
- Add Tenant editor, Joe, Fred, and Emily demo roles, Gallery-only type editing, whole-page colors, reset controls, and Emily's custom pink palette.
- Add a bundled Demo feed and a five-scene, one-minute guided tour with narration text, animated selection cues, temporary edits, and restoration on close.
- Add feed download limits, relative-link resolution, category-based political filtering, and preservation of the last loaded articles after a refresh error.
- Add Gemini 503 retry and timeout fallback handling, with saved Ask AI layouts available without a generation key.

### Touch and chat fixes

- Keep button actions working when their labels are decorated for Touch selection. Preserve triple-click selection of the innermost decorated component and long-press editing.
- Ignore blank chat prompts and sends after session disposal; cover actions, repeated prompts, stream failures, cancellation, and retry with regression tests.
- Document clean regeneration of Windows build files after an example directory is moved or copied.

### Persistence and Studio reliability

- Add `TouchConfiguration`, separate remote/local store interfaces, default local stores, and `useConfigurations` with a callback for saving the selected layer.
- Keep asynchronous profile loads from replacing newer edits or configuration selections.
- Clear local undo history when its surface is deleted, and retain undo/redo entries if replay fails.
- Copy configuration data into immutable JSON values at construction.
- Refresh an open Studio when its surface or controller changes, and keep widget builds free of state writes.
- Use `SharedPreferencesAsync` for configuration storage and migrate existing package keys from the legacy store.
- Keep profile rules immutable, including nested JSON values, so callers cannot change saved state through shared maps.
- Keep asynchronous saves tied to the profile and configuration selected when saving began.

### Publication preparation

- Add current reader screenshots to the README and pub.dev gallery, plus a narrated 60-second demo hosted alongside the live reader on GitHub Pages.
- Align reader, package, chat, and integration documentation with the current app structure and storage boundaries.
- Include both the main RSS reader in `example/` and the chat sample in `examples/a2ui_flutter_chat/` in the published package. Exclude internal handover/design notes from the archive.
- Remove the earlier 0.1.x screenshots from package metadata and the current README; they do not represent the A2UI reader.
- Check the package and both samples in CI, and validate the reader before building the Pages deployment.

## 0.2.1

- Release the A2UI v1.0 rewrite as a stable package. This is a breaking change from the 0.1.x `genui` API.
- Enable Flutter lint rules for the package and fix the issues reported by pub.dev static analysis.
- Keep the existing PolyForm Perimeter license.

## 0.2.0-dev.1

- Rebuild GenUI Touch for A2UI v1.0 with `a2ui_core` 0.7.x and `a2ui_flutter` 0.3.x.
- Add runtime component selection, approved literal property editing, undo and redo, and a floating Surface and Gallery Studio.
- Add host-managed appearance profiles and an adapted A2UI chat example with an offline demo.
- Remove the previous `genui` API; this prerelease is not source compatible with 0.1.x.

## 0.1.1

- Persist the Studio window position and size by default, with configurable storage.
- Restore widget selection when reopening the Studio.
- Update integration guidance and add regression coverage for Studio persistence.
- Exclude local product demo working files from the published package.

## 0.1.0

- Embed a runtime property editor in Flutter GenUI catalogs.
- Edit approved properties locally or through an optional AI composer.
- Save, restore, and apply appearance preferences to newly generated content.
- Include a Restaurant Finder example based on the official A2UI sample.
