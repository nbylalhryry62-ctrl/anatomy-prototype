import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_scene/scene.dart' as fs;

import 'part.dart';
import 'scenes/saved_scene.dart';
import 'scenes/scene_store.dart';
import 'ui/strings.dart';
import 'viewer/scene_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AnatomyApp());
}

const ink = Color(0xFF08171F);
const accent = Color(0xFF73DDCE);

class AnatomyApp extends StatelessWidget {
  const AnatomyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Anatomy | ${S.appTitle}',
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ),
      cardTheme: const CardThemeData(color: Color(0xFF132832)),
      appBarTheme: const AppBarTheme(backgroundColor: ink, elevation: 0),
    ),
    home: const SkeletonPage(),
  );
}

class SkeletonPage extends StatefulWidget {
  const SkeletonPage({super.key});
  @override
  State<SkeletonPage> createState() => _SkeletonPageState();
}

class _SkeletonPageState extends State<SkeletonPage> {
  final controller = SceneController();
  final SceneStore store = SceneStore(SharedPrefsSceneKv());

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  void catalogue() {
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          final filtered = controller.parts
              .where((p) => p.matches(query))
              .toList();
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * .76,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                0,
                18,
                MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                children: [
                  const Text(
                    S.catalogue,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    textDirection: TextDirection.ltr,
                    onChanged: (v) => update(() => query = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: S.searchHint,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final p = filtered[index];
                        return ListTile(
                          title: Text(p.name, textDirection: TextDirection.ltr),
                          subtitle: Text(
                            p.fma,
                            textDirection: TextDirection.ltr,
                          ),
                          leading: Icon(
                            controller.hidden.contains(p.index)
                                ? Icons.visibility_off_outlined
                                : Icons.radio_button_unchecked,
                          ),
                          onTap: () {
                            controller.showPart(p);
                            controller.select(p);
                            Navigator.pop(sheetContext);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void scenes() {
    final nameField = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          Future<void> refresh() async => update(() {});
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * .76,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                0,
                18,
                MediaQuery.viewInsetsOf(context).bottom + 12,
              ),
              child: Column(
                children: [
                  const Text(
                    S.scenesTitle,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nameField,
                          decoration: const InputDecoration(
                            hintText: S.sceneNameHint,
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final saved = await store.add(
                            name: nameField.text,
                            camera: controller.currentPose(),
                            hidden: controller.hidden,
                            selected: controller.selected?.index,
                          );
                          nameField.clear();
                          await refresh();
                          if (context.mounted) {
                            snack('${S.snackSaved} «${saved.name}»');
                          }
                        },
                        child: const Text(S.save),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: FutureBuilder<List<SavedScene>>(
                      future: store.list(),
                      builder: (context, snapshot) {
                        final list = snapshot.data ?? [];
                        if (list.isEmpty) {
                          return const Center(child: Text(S.scenesEmpty));
                        }
                        return ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final s = list[index];
                            final when = DateTime.fromMillisecondsSinceEpoch(
                              s.createdAt,
                            );
                            return ListTile(
                              title: Text(s.name),
                              subtitle: Text(
                                '${when.year}/${when.month}/${when.day} '
                                '${when.hour}:${when.minute.toString().padLeft(2, '0')}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                tooltip: S.deleteScene,
                                onPressed: () async {
                                  await store.delete(s.id);
                                  await refresh();
                                  snack(S.snackDeleted);
                                },
                              ),
                              onTap: () {
                                controller.applySaved(
                                  s.camera,
                                  s.hidden,
                                  s.selected,
                                );
                                Navigator.pop(sheetContext);
                                snack(S.snackApplied);
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void about() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'المصدر وحدود النسخة',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text(
                'نسخة تجريبية لاستكشاف العظام ثلاثية الأبعاد، وليست أداة تشخيص أو مرجعاً طبياً معتمداً. التسميات الإنجليزية ومعرّفات FMA مأخوذة من المصدر ولم تُراجع سريرياً.',
              ),
              SizedBox(height: 14),
              Text(
                '202 جزءاً في هذا النموذج، لا تمثل جميع عظام الجسم. توجد أجزاء غير متوفرة مثل العصعص وعظيمات الأذن والعظام السمسمانية. يوجد جزآن يحملان اسم hyoid bone في المصدر.',
              ),
              SizedBox(height: 14),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  'BodyParts3D, © The Database Center for Life Science licensed under CC Attribution 4.0 International\n\nSource: https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html\nLicense: https://creativecommons.org/licenses/by/4.0/\n\nAdaptations: selected bone meshes, OBJ to GLB conversion, metre units, Y-up coordinates, recalculated normals and unique node IDs.',
                ),
              ),
              SizedBox(height: 18),
              Text(
                'تعمل الأصول محلياً دون تنزيل النموذج، وتُحفظ مشاهدك على جهازك فقط. جودة الأداء ودقة اللمس تحتاجان اختباراً على الهاتف الفعلي.',
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.appTitle,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 23),
          ),
          Text(
            S.appSubtitle,
            style: TextStyle(fontSize: 10, letterSpacing: 2, color: accent),
          ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Anatomy Prototype',
            applicationVersion: '0.2.0',
          ),
          icon: const Icon(Icons.description_outlined),
          tooltip: S.licenses,
        ),
        IconButton(
          onPressed: about,
          icon: const Icon(Icons.info_outline),
          tooltip: S.about,
        ),
      ],
    ),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final selected = controller.selected;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.science_outlined, color: accent, size: 18),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(S.headerLine, style: TextStyle(fontSize: 12)),
                    ),
                    Text(
                      '${controller.nodes.length} ${S.partCountSuffix}',
                      style: const TextStyle(color: accent, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(child: viewer()),
              partCard(selected),
              controls(),
            ],
          );
        },
      ),
    ),
  );

  Widget viewer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const RadialGradient(
          colors: [Color(0xFF1A3540), ink],
          radius: .9,
        ),
        border: Border.all(color: const Color(0xFF24404B)),
      ),
      child: controller.error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 36),
                    const Text(S.loadError),
                    const SizedBox(height: 12),
                    SelectableText(
                      controller.error!,
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
              ),
            )
          : !controller.ready
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(S.loading),
                ],
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      onTapUp: (e) =>
                          controller.pick(e.localPosition, constraints.biggest),
                      child: fs.CameraControls(
                        controller: controller.orbit,
                        child: fs.SceneView(
                          controller.scene,
                          errorBuilder: (context, e, retry) =>
                              Center(child: Text('GPU: $e')),
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 16,
                    right: 16,
                    child: IgnorePointer(
                      child: Text(
                        S.dragHint,
                        style: TextStyle(fontSize: 11, color: Colors.white60),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Column(
                      children: [
                        IconButton.filledTonal(
                          onPressed: () => controller.orbit.dollyBy(1.5),
                          icon: const Icon(Icons.add),
                          tooltip: S.zoomIn,
                        ),
                        const SizedBox(height: 6),
                        IconButton.filledTonal(
                          onPressed: () => controller.orbit.dollyBy(-1.5),
                          icon: const Icon(Icons.remove),
                          tooltip: S.zoomOut,
                        ),
                        const SizedBox(height: 6),
                        IconButton.filledTonal(
                          onPressed: controller.resetCamera,
                          icon: const Icon(Icons.center_focus_strong),
                          tooltip: S.resetCamera,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget partCard(BonePart? selected) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                selected == null ? S.touchPrompt : selected.name,
                textDirection: selected == null
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                selected == null ? S.cataloguePrompt : selected.fma,
                style: const TextStyle(fontSize: 12, color: accent),
              ),
              if (selected != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: controller.frameSelected,
                          icon: const Icon(Icons.center_focus_weak, size: 18),
                          label: const Text(S.framePart),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            if (controller.isolated) {
                              controller.exitIsolate();
                              snack(S.snackUnisolated);
                            } else {
                              controller.isolateSelected();
                              snack(S.snackIsolated);
                            }
                          },
                          icon: Icon(
                            controller.isolated
                                ? Icons.fullscreen_exit
                                : Icons.filter_center_focus,
                            size: 18,
                          ),
                          label: Text(
                            controller.isolated ? S.exitIsolate : S.isolate,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            controller.hideSelected();
                            snack(S.snackHidden);
                          },
                          icon: const Icon(
                            Icons.visibility_off_outlined,
                            size: 18,
                          ),
                          label: const Text(S.hidePart),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget controls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: controller.ready ? catalogue : null,
                  icon: const Icon(Icons.list_alt),
                  label: const Text(S.catalogue),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: controller.ready ? scenes : null,
                  icon: const Icon(Icons.bookmarks_outlined),
                  label: const Text(S.scenes),
                ),
              ),
            ],
          ),
          if (controller.hidden.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: controller.restoreAll,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: Text('${S.showAll} (${controller.hidden.length})'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
