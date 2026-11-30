import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_scene/scene.dart' as fs;
import 'package:vector_math/vector_math.dart' as vm;
import 'part.dart';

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
    title: 'Anatomy | أطلس العظام',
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
  final fs.Scene scene = fs.Scene();
  final camera = fs.CameraComponent(activateOnMount: true);
  late fs.OrbitCameraController orbit;
  fs.Node? cameraNode;
  final Map<int, fs.Node> nodes = {};
  List<BonePart> parts = [];
  final Set<int> hidden = {};
  BonePart? selected;
  String? error;
  bool ready = false;
  final Map<fs.MeshPrimitive, fs.Material> originals = {};
  late fs.PhysicallyBasedMaterial highlight;
  @override
  void initState() {
    super.initState();
    load();
  }

  void resetCamera() {
    if (cameraNode != null) scene.remove(cameraNode!);
    orbit = fs.OrbitCameraController(
      target: vm.Vector3(0, .78, .10),
      distance: 2.8,
      azimuth: 0,
      polar: 0,
      minDistance: .25,
      maxDistance: 5,
    );
    cameraNode = fs.Node()
      ..addComponent(camera)
      ..addComponent(orbit);
    scene.add(cameraNode!);
  }

  Future<void> load() async {
    try {
      await fs.Scene.initializeStaticResources();
      final raw =
          jsonDecode(await rootBundle.loadString('assets/data/parts.json'))
              as List;
      parts = raw
          .map((e) => BonePart.fromJson(e as Map<String, dynamic>))
          .toList();
      final model = await fs.Node.fromGlbAsset('assets/models/skeleton.glb');
      for (var i = 0; i < raw.length; i++) {
        final node = model.getChildByName(raw[i]['file'] as String);
        if (node == null || node.mesh == null) {
          throw StateError('Missing mesh ${parts[i].fma}');
        }
        nodes[parts[i].index] = node;
        final boneMaterial = fs.PhysicallyBasedMaterial()
          ..baseColorFactor = vm.Vector4(.68, .61, .48, 1)
          ..roughnessFactor = .72
          ..metallicFactor = 0;
        for (final primitive in node.mesh!.primitives) {
          primitive.material = boneMaterial;
        }
      }
      highlight = fs.PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(.22, .90, .73, 1)
        ..roughnessFactor = .55
        ..metallicFactor = 0;
      scene.add(model);
      resetCamera();
      if (mounted) setState(() => ready = true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  void select(BonePart? part) {
    for (final entry in originals.entries) {
      entry.key.material = entry.value;
    }
    originals.clear();
    if (part != null) {
      for (final primitive in nodes[part.index]!.mesh!.primitives) {
        originals[primitive] = primitive.material;
        primitive.material = highlight;
      }
    }
    setState(() => selected = part);
  }

  void pick(Offset point, Size size) {
    final hit = scene.raycast(camera.toCamera().screenPointToRay(point, size));
    if (hit == null) {
      select(null);
      return;
    }
    final entries = nodes.entries.where((e) => identical(e.value, hit.node));
    if (entries.isNotEmpty) {
      select(parts.firstWhere((p) => p.index == entries.first.key));
    }
  }

  void restore() {
    for (final node in nodes.values) {
      node.visible = true;
    }
    setState(hidden.clear);
  }

  void catalogue() {
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          final filtered = parts.where((p) => p.matches(query)).toList();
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
                    'دليل الأجزاء',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    textDirection: TextDirection.ltr,
                    onChanged: (v) => update(() => query = v),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search name / FMA',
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
                            hidden.contains(p.index)
                                ? Icons.visibility_off_outlined
                                : Icons.radio_button_unchecked,
                          ),
                          onTap: () {
                            nodes[p.index]!.visible = true;
                            hidden.remove(p.index);
                            select(p);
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
                'تعمل الأصول محلياً دون تنزيل النموذج. جودة الأداء ودقة اللمس تحتاجان اختباراً على الهاتف الفعلي.',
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
            'أطلس العظام',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 23),
          ),
          Text(
            'ANATOMY  /  PROTOTYPE 01',
            style: TextStyle(fontSize: 10, letterSpacing: 2, color: accent),
          ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Anatomy Prototype',
            applicationVersion: '0.1.0',
          ),
          icon: const Icon(Icons.description_outlined),
          tooltip: 'تراخيص المكتبات',
        ),
        IconButton(
          onPressed: about,
          icon: const Icon(Icons.info_outline),
          tooltip: 'المصدر وحدود الدقة',
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.science_outlined, color: accent, size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'الهيكل العظمي  ·  نموذج تعليمي تجريبي',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                Text(
                  '${nodes.length} جزء',
                  style: const TextStyle(color: accent, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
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
              child: error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline, size: 36),
                            const Text('تعذّر تحميل العرض ثلاثي الأبعاد'),
                            const SizedBox(height: 12),
                            SelectableText(
                              error!,
                              textDirection: TextDirection.ltr,
                            ),
                          ],
                        ),
                      ),
                    )
                  : !ready
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('تجهيز النموذج المحلي…'),
                        ],
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) => Stack(
                        children: [
                          Positioned.fill(
                            child: GestureDetector(
                              onTapUp: (e) =>
                                  pick(e.localPosition, constraints.biggest),
                              child: fs.CameraControls(
                                controller: orbit,
                                child: fs.SceneView(
                                  scene,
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
                                'اسحب للتدوير\nباعد للتكبير',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white60,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 12,
                            left: 12,
                            child: Column(
                              children: [
                                IconButton.filledTonal(
                                  onPressed: () => orbit.dollyBy(1.5),
                                  icon: const Icon(Icons.add),
                                  tooltip: 'تكبير',
                                ),
                                const SizedBox(height: 6),
                                IconButton.filledTonal(
                                  onPressed: () => orbit.dollyBy(-1.5),
                                  icon: const Icon(Icons.remove),
                                  tooltip: 'تصغير',
                                ),
                                const SizedBox(height: 6),
                                IconButton.filledTonal(
                                  onPressed: () => setState(resetCamera),
                                  icon: const Icon(Icons.center_focus_strong),
                                  tooltip: 'إعادة الكاميرا',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      selected == null
                          ? 'المس عظماً لاستكشافه'
                          : selected!.name,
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
                      selected == null
                          ? 'أو اختر جزءاً من الدليل أدناه'
                          : selected!.fma,
                      style: const TextStyle(fontSize: 12, color: accent),
                    ),
                    if (selected != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            final p = selected!;
                            nodes[p.index]!.visible = false;
                            hidden.add(p.index);
                            select(null);
                          },
                          icon: const Icon(
                            Icons.visibility_off_outlined,
                            size: 18,
                          ),
                          label: const Text('إخفاء الجزء'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: ready ? catalogue : null,
                    icon: const Icon(Icons.list_alt),
                    label: const Text('دليل الأجزاء'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: hidden.isEmpty ? null : restore,
                  child: Text('إظهار الكل (${hidden.length})'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
